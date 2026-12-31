import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';

class WebChatWorkspace extends StatefulWidget {
  const WebChatWorkspace({
    super.key,
    required this.webToken,
    required this.currentUserId,
    this.initialSearchQuery,
    this.initialChatId,
    this.initialChat,
  });

  final String webToken;
  final String currentUserId;
  final String? initialSearchQuery;
  final String? initialChatId;
  final Map<String, dynamic>? initialChat;

  @override
  State<WebChatWorkspace> createState() => _WebChatWorkspaceState();
}

class _WebChatWorkspaceState extends State<WebChatWorkspace> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  bool _loadingChats = true;
  bool _loadingMessages = false;
  String? _chatError;
  List<Map<String, dynamic>> _chats = [];
  Map<String, dynamic>? _selectedChat;
  List<Map<String, dynamic>> _messages = [];
  bool _showMembersPanel = false;
  bool _loadingMembers = false;
  List<Map<String, dynamic>> _groupMembers = [];

  StreamSubscription<Map<String, dynamic>>? _msgSub;
  StreamSubscription<void>? _listSub;
  StreamSubscription<Map<String, dynamic>>? _locSub;

  @override
  void initState() {
    super.initState();
    if (widget.initialSearchQuery != null && widget.initialSearchQuery!.isNotEmpty) {
      _searchCtrl.text = widget.initialSearchQuery!;
    }
    _loadChatList();
    if (widget.initialChat != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _selectChat(widget.initialChat!);
      });
    }
    _msgSub = WebSocketSyncService.instance.onIncomingMessage.listen(_onIncomingMsg);
    _listSub = WebSocketSyncService.instance.onChatListUpdated.listen((_) {
      _loadChatList(silent: true);
    });
    _locSub = WebSocketSyncService.instance.onLocationUpdate.listen((evt) {
      if (!mounted || !_showMembersPanel || _groupMembers.isEmpty) return;
      final uid = (evt['userId'] ?? evt['id'] ?? '').toString();
      if (uid.isEmpty) return;
      setState(() {
        for (final m in _groupMembers) {
          if ((m['userId'] ?? m['id'] ?? '').toString() == uid) {
            m['isOnline'] = evt['isOnline'] ?? true;
            if (evt.containsKey('locationSharing')) {
              m['locationSharing'] = evt['locationSharing'];
            }
          }
        }
      });
    });
  }

  Future<void> _loadGroupMembers(String groupId) async {
    if (mounted) setState(() => _loadingMembers = true);
    try {
      final res = await _dio().get('all-group-members', queryParameters: {'groupId': groupId});
      final raw = res.data;
      List<dynamic> list = [];
      if (raw is Map) {
        if (raw['data'] is List) {
          list = raw['data'] as List;
        } else if (raw['members'] is List) {
          list = raw['members'] as List;
        } else if (raw['data'] is Map && raw['data']['members'] is List) {
          list = raw['data']['members'] as List;
        }
      } else if (raw is List) {
        list = raw;
      }
      if (mounted) {
        setState(() {
          _groupMembers = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          _loadingMembers = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadChatList({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loadingChats = true;
        _chatError = null;
      });
    }
    try {
      final res = await _dio().get(
        'chat-list',
        queryParameters: {
          'page': 1,
          'limit': 50,
          if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
        },
      );
      final raw = res.data;
      List<dynamic> items = [];
      if (raw is Map) {
        if (raw['data'] is List) {
          items = raw['data'] as List;
        } else if (raw['chats'] is List) {
          items = raw['chats'] as List;
        } else if (raw['data'] is Map && raw['data']['chats'] is List) {
          items = raw['data']['chats'] as List;
        }
      }
      if (mounted) {
        final loaded = items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        setState(() {
          _chats = loaded;
          _loadingChats = false;
        });
        if (_selectedChat == null &&
            widget.initialChatId != null &&
            widget.initialChatId!.isNotEmpty) {
          final match = loaded.where((c) => _extractChatId(c) == widget.initialChatId).toList();
          if (match.isNotEmpty) {
            _selectChat(match.first);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingChats = false;
          if (!silent) _chatError = e.toString();
        });
      }
    }
  }

  Future<void> _selectChat(Map<String, dynamic> chat) async {
    setState(() {
      _selectedChat = chat;
      _messages = [];
      _loadingMessages = true;
    });

    final isGroup = _isGroupChat(chat);
    final chatId = _extractChatId(chat);

    if (isGroup) {
      WebSocketSyncService.instance.joinGroupRoom(chatId);
    } else {
      WebSocketSyncService.instance.joinPrivateRoom(chatId);
    }

    try {
      final endpoint = isGroup
          ? 'group/$chatId/messages'
          : 'private-chat/$chatId/messages';
      final res = await _dio().get(endpoint, queryParameters: {'limit': 50});
      final raw = res.data;
      List<dynamic> msgs = [];
      if (raw is Map) {
        if (raw['messages'] is List) {
          msgs = raw['messages'] as List;
        } else if (raw['data'] is List) {
          msgs = raw['data'] as List;
        } else if (raw['data'] is Map && raw['data']['messages'] is List) {
          msgs = raw['data']['messages'] as List;
        }
      }
      if (mounted) {
        setState(() {
          _messages = msgs.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _loadingMessages = false;
        });
        _scrollToBottom();
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMessages = false);
    }
  }

  void _onIncomingMsg(Map<String, dynamic> msg) {
    if (_selectedChat == null) {
      _loadChatList(silent: true);
      return;
    }
    final selectedId = _extractChatId(_selectedChat!);
    final incomingGroupId = msg['groupId']?.toString() ?? msg['group_id']?.toString();
    final incomingChatId = msg['chatId']?.toString() ?? msg['privateChatId']?.toString();
    if (incomingGroupId == selectedId || incomingChatId == selectedId) {
      final incomingSender = (msg['senderId'] ?? msg['userId'] ?? '').toString();
      final incomingText = (msg['message'] ?? msg['text'] ?? msg['content'] ?? '').toString();
      final isDuplicateEcho = _messages.isNotEmpty &&
          _messages.last['_optimistic'] == true &&
          (_messages.last['senderId']?.toString() == incomingSender) &&
          (_messages.last['message']?.toString() == incomingText);

      if (mounted) {
        setState(() {
          if (isDuplicateEcho) {
            _messages[_messages.length - 1] = msg;
          } else {
            _messages.add(msg);
          }
        });
        _scrollToBottom();
      }
    }
    _loadChatList(silent: true);
  }

  void _sendCurrentMessage() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _selectedChat == null) return;

    final isGroup = _isGroupChat(_selectedChat!);
    final chatId = _extractChatId(_selectedChat!);
    if (isGroup) {
      WebSocketSyncService.instance.sendGroupMessage(groupId: chatId, message: text);
    } else {
      final peerId = _selectedChat!['otherUserId']?.toString() ??
          _selectedChat!['userId']?.toString() ??
          _selectedChat!['receiverId']?.toString() ??
          '';
      WebSocketSyncService.instance.sendPrivateMessage(
        chatId: chatId,
        receiverId: peerId,
        message: text,
      );
    }
    setState(() {
      _messages.add({
        'senderId': widget.currentUserId,
        'message': text,
        'messageType': 'text',
        '_optimistic': true,
      });
    });
    _scrollToBottom();
    _msgCtrl.clear();
  }

  Future<void> _sendImageAttachment() async {
    if (_selectedChat == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    try {
      final bytes = await file.readAsBytes();
      final formData = FormData.fromMap({
        'chatImage': MultipartFile.fromBytes(bytes, filename: file.name),
      });
      final res = await _dio().post('uploadChatImage', data: formData);
      final imageUrl = (res.data is Map ? res.data['imageUrl'] : null)?.toString();
      if (imageUrl != null && imageUrl.isNotEmpty) {
        final fullUrl = imageUrl.startsWith('http')
            ? imageUrl
            : '${ConstRes.aImageBaseUrl}$imageUrl';
        final isGroup = _isGroupChat(_selectedChat!);
        final chatId = _extractChatId(_selectedChat!);
        if (isGroup) {
          WebSocketSyncService.instance.sendGroupMessage(groupId: chatId, message: fullUrl);
        } else {
          final peerId = _selectedChat!['otherUserId']?.toString() ??
              _selectedChat!['userId']?.toString() ??
              _selectedChat!['receiverId']?.toString() ??
              '';
          WebSocketSyncService.instance.sendPrivateMessage(
            chatId: chatId,
            receiverId: peerId,
            message: fullUrl,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to upload image')),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool _isGroupChat(Map<String, dynamic> chat) {
    final type = (chat['chatType'] ?? chat['type'] ?? '').toString().toLowerCase();
    return type == 'group' || chat['groupId'] != null;
  }

  String _extractChatId(Map<String, dynamic> chat) {
    return (chat['chatId'] ?? chat['groupId'] ?? chat['id'] ?? '').toString();
  }

  String _extractTitle(Map<String, dynamic> chat) {
    return (chat['name'] ?? chat['groupName'] ?? chat['title'] ?? 'Chat').toString();
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _listSub?.cancel();
    _locSub?.cancel();
    _searchCtrl.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Left Chat List Pane
        Container(
          width: 340,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _loadChatList(),
                  decoration: InputDecoration(
                    hintText: 'Search chats or groups...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    filled: true,
                    fillColor: const Color(0xFFF3F4F6),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _loadingChats
                    ? const Center(child: CircularProgressIndicator())
                    : _chatError != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_chatError!, style: const TextStyle(color: Colors.red, fontSize: 12), textAlign: TextAlign.center),
                                  const SizedBox(height: 8),
                                  ElevatedButton(onPressed: _loadChatList, child: const Text('Retry')),
                                ],
                              ),
                            ),
                          )
                        : _chats.isEmpty
                            ? const Center(child: Text('No chats found'))
                        : ListView.separated(
                            itemCount: _chats.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final chat = _chats[i];
                              final isSelected = _selectedChat != null &&
                                  _extractChatId(_selectedChat!) == _extractChatId(chat);
                              final isGroup = _isGroupChat(chat);
                              final unread = int.tryParse(
                                    (chat['unreadCount'] ?? 0).toString(),
                                  ) ??
                                  0;
                              final lastMsg =
                                  (chat['lastMessage'] ?? chat['message'] ?? '').toString();

                              return ListTile(
                                selected: isSelected,
                                selectedTileColor: const Color(0xFFF3EEFD),
                                onTap: () => _selectChat(chat),
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFF7B61FF).withValues(alpha: 0.14),
                                  child: Icon(
                                    isGroup ? Icons.groups_rounded : Icons.person_rounded,
                                    color: const Color(0xFF7B61FF),
                                  ),
                                ),
                                title: Text(
                                  _extractTitle(chat),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  lastMsg,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: unread > 0
                                    ? CircleAvatar(
                                        radius: 11,
                                        backgroundColor: const Color(0xFF7B61FF),
                                        child: Text(
                                          '$unread',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                          ),
                                        ),
                                      )
                                    : null,
                              );
                            },
                          ),
              ),
            ],
          ),
        ),

        // Right Active Chat Pane
        Expanded(
          child: _selectedChat == null
              ? const Center(
                  child: Text(
                    'Select a chat to start messaging on FG-Tracker Web',
                    style: TextStyle(fontSize: 15, color: Colors.black54),
                  ),
                )
              : Column(
                  children: [
                    // Chat Header
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: const Color(0xFF7B61FF).withValues(alpha: 0.14),
                            child: Icon(
                              _isGroupChat(_selectedChat!)
                                  ? Icons.groups_rounded
                                  : Icons.person_rounded,
                              color: const Color(0xFF7B61FF),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _extractTitle(_selectedChat!),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _isGroupChat(_selectedChat!)
                                      ? 'Group · Tap Members to view online & private status'
                                      : 'Private Chat',
                                  style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                                ),
                              ],
                            ),
                          ),
                          if (_isGroupChat(_selectedChat!))
                            OutlinedButton.icon(
                              onPressed: () {
                                final next = !_showMembersPanel;
                                setState(() => _showMembersPanel = next);
                                if (next) {
                                  _loadGroupMembers(_extractChatId(_selectedChat!));
                                }
                              },
                              icon: const Icon(Icons.groups_outlined, size: 17),
                              label: Text(_showMembersPanel ? 'Hide Members' : 'Members'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF5B4CE6),
                                side: const BorderSide(color: Color(0xFF5B4CE6)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Messages List (SelectionArea enables browser copy-paste)
                    Expanded(
                      child: _loadingMessages
                          ? const Center(child: CircularProgressIndicator())
                          : SelectionArea(
                              child: ListView.builder(
                                controller: _scrollCtrl,
                                padding: const EdgeInsets.all(20),
                                itemCount: _messages.length,
                                itemBuilder: (_, i) {
                                  final m = _messages[i];
                                  final senderId =
                                      (m['senderId'] ?? m['userId'] ?? '').toString();
                                  final isMe = senderId == widget.currentUserId;
                                  final body =
                                      (m['message'] ?? m['text'] ?? m['content'] ?? '')
                                          .toString();
                                  final senderName =
                                      (m['senderName'] ?? m['name'] ?? '').toString();

                                  return Align(
                                    alignment: isMe
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                      constraints: const BoxConstraints(maxWidth: 520),
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isMe
                                            ? const Color(0xFF7B61FF)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.04),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (!isMe && senderName.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 4),
                                              child: Text(
                                                senderName,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF7B61FF),
                                                ),
                                              ),
                                            ),
                                          Text(
                                            body.isNotEmpty ? body : '[Attachment]',
                                            style: TextStyle(
                                              color: isMe ? Colors.white : Colors.black87,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),

                    // Composer (Enter to send, Shift+Enter for newline)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Attach Image',
                            onPressed: _sendImageAttachment,
                            icon: const Icon(Icons.image_rounded, color: Color(0xFF7B61FF)),
                          ),
                          Expanded(
                            child: CallbackShortcuts(
                              bindings: {
                                const SingleActivator(LogicalKeyboardKey.enter):
                                    _sendCurrentMessage,
                              },
                              child: TextField(
                                controller: _msgCtrl,
                                minLines: 1,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  hintText: 'Type a message (Enter to send)...',
                                  filled: true,
                                  fillColor: const Color(0xFFF3F4F6),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.filled(
                            onPressed: _sendCurrentMessage,
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFF7B61FF),
                            ),
                            icon: const Icon(Icons.send_rounded, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        if (_selectedChat != null && _showMembersPanel && _isGroupChat(_selectedChat!))
          _buildGroupMembersPanel(),
      ],
    );
  }

  Widget _buildGroupMembersPanel() {
    return Container(
      width: 300,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Group Members',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF131129)),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh Members',
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  onPressed: () => _loadGroupMembers(_extractChatId(_selectedChat!)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loadingMembers
                ? const Center(child: CircularProgressIndicator())
                : _groupMembers.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No members found for this group', style: TextStyle(color: Colors.black54, fontSize: 13)),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _groupMembers.length,
                        separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade100),
                        itemBuilder: (_, i) {
                          final m = _groupMembers[i];
                          final name = (m['name'] ?? m['userName'] ?? m['fullName'] ?? 'Member').toString();
                          final role = (m['role'] ?? (m['isAdmin'] == true ? 'Admin' : 'Member')).toString();
                          final isAdmin = role.toLowerCase().contains('admin');
                          final isOnline = m['isOnline'] == true || m['online'] == true || m['status'] == 'online';
                          final isPrivate = m['locationSharing'] == false || m['isPrivateMode'] == true;
                          final rawImg = (m['profileImage'] ?? m['avatar'] ?? m['image'] ?? '').toString().trim();
                          final imgUrl = rawImg.isEmpty
                              ? ''
                              : (rawImg.startsWith('http') ? rawImg : '${ConstRes.aImageBaseUrl}${rawImg.replaceFirst(RegExp(r'^/+'), '')}');

                          return ListTile(
                            leading: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  radius: 19,
                                  backgroundColor: const Color(0xFFEDE9FE),
                                  backgroundImage: imgUrl.isNotEmpty ? NetworkImage(imgUrl) : null,
                                  child: imgUrl.isEmpty
                                      ? Text(
                                          name.isNotEmpty ? name[0].toUpperCase() : 'M',
                                          style: const TextStyle(color: Color(0xFF5B4CE6), fontWeight: FontWeight.w700),
                                        )
                                      : null,
                                ),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: isOnline ? const Color(0xFF10B981) : Colors.grey.shade400,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isAdmin ? const Color(0xFFEDE9FE) : const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isAdmin ? 'Admin' : 'Member',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: isAdmin ? const Color(0xFF5B4CE6) : const Color(0xFF4B5563),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Row(
                              children: [
                                Text(
                                  isOnline ? 'Online' : 'Offline',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isOnline ? const Color(0xFF047857) : Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isPrivate ? '· Private Mode (Location Hidden)' : '· Live Location',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isPrivate ? const Color(0xFFB91C1C) : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

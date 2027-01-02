import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';
import 'package:fgtracker/app/config/web_l10n.dart';

class WebChatWorkspace extends StatefulWidget {
  const WebChatWorkspace({
    super.key,
    required this.webToken,
    required this.currentUserId,
    this.currentUserName = 'FG Tracker',
    this.initialSearchQuery,
    this.initialChatId,
    this.initialChat,
    this.emptyRightWidget,
  });

  final String webToken;
  final String currentUserId;
  final String currentUserName;
  final String? initialSearchQuery;
  final String? initialChatId;
  final Map<String, dynamic>? initialChat;
  final Widget? emptyRightWidget;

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
  int _leftFilter = 0; // 0=All, 1=Groups, 2=Chats, 3=Online
  List<Map<String, dynamic>> _chats = [];
  List<Map<String, dynamic>> _allMembers = [];
  Map<String, dynamic>? _selectedChat;
  List<Map<String, dynamic>> _messages = [];
  Map<String, dynamic>? _replyToMessage;
  bool _showGroupInfoPanel = false;
  bool _loadingMembers = false;
  List<Map<String, dynamic>> _groupMembers = [];
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _playingAudioId;
  bool _isAudioPlaying = false;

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
    _loadAllMembers();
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
      if (!mounted) return;
      final uid = (evt['userId'] ?? evt['id'] ?? '').toString();
      if (uid.isEmpty) return;
      setState(() {
        for (final m in _allMembers) {
          if ((m['userId'] ?? m['id'] ?? '').toString() == uid) {
            m['isOnline'] = evt['isOnline'] ?? true;
            if (evt.containsKey('locationSharing')) m['locationSharing'] = evt['locationSharing'];
          }
        }
        for (final m in _groupMembers) {
          if ((m['userId'] ?? m['id'] ?? '').toString() == uid) {
            m['isOnline'] = evt['isOnline'] ?? true;
            if (evt.containsKey('locationSharing')) m['locationSharing'] = evt['locationSharing'];
          }
        }
      });
    });
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadAllMembers() async {
    try {
      final results = await Future.wait([
        _dio().get('all-group-members').catchError((_) => Response(requestOptions: RequestOptions(path: 'all-group-members'), data: const [])),
        _dio().get('getContactsLocations').catchError((_) => Response(requestOptions: RequestOptions(path: 'getContactsLocations'), data: const [])),
        _dio().get('chat-list', queryParameters: {'page': 1, 'limit': 100}).catchError((_) => Response(requestOptions: RequestOptions(path: 'chat-list'), data: const [])),
      ]);

      final byId = <String, Map<String, dynamic>>{};
      void addItems(dynamic raw) {
        final list = raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['chats'] is List
                ? raw['chats'] as List
                : (raw is List ? raw : const []));
        for (final item in list) {
          if (item is Map) {
            final m = Map<String, dynamic>.from(item);
            final isGrp = (m['chatType'] ?? m['type'] ?? '').toString().toLowerCase() == 'group' || m['groupId'] != null;
            if (isGrp) continue;
            final uid = (m['userId'] ?? m['UserId'] ?? m['otherUserId'] ?? m['id'] ?? '').toString().trim();
            if (uid.isEmpty || uid == widget.currentUserId) continue;
            byId[uid] = {
              ...?byId[uid],
              ...m,
              'userId': uid,
              'name': (m['name'] ?? m['userName'] ?? m['fullName'] ?? m['otherUserName'] ?? byId[uid]?['name'] ?? 'Member').toString(),
            };
          }
        }
      }

      for (final r in results) {
        addItems(r.data);
      }

      if (mounted) {
        setState(() => _allMembers = byId.values.toList());
      }
    } catch (_) {}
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
        if (_selectedChat == null && widget.initialChatId != null && widget.initialChatId!.isNotEmpty) {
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
      _replyToMessage = null;
      _loadingMessages = true;
      if (!_isGroupChat(chat)) _showGroupInfoPanel = false;
    });

    final isGroup = _isGroupChat(chat);
    final chatId = _extractChatId(chat);

    if (isGroup) {
      WebSocketSyncService.instance.joinGroupRoom(chatId);
      if (_showGroupInfoPanel) _loadGroupMembers(chatId);
    } else {
      WebSocketSyncService.instance.joinPrivateRoom(chatId);
    }

    try {
      final endpoint = isGroup ? 'group/$chatId/messages' : 'private-chat/$chatId/messages';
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
        'createdAt': DateTime.now().toIso8601String(),
        if (_replyToMessage != null)
          'replyMessage': (_replyToMessage!['message'] ?? _replyToMessage!['text'] ?? '').toString(),
        '_optimistic': true,
      });
      _replyToMessage = null;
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
        final fullUrl = imageUrl.startsWith('http') ? imageUrl : '${ConstRes.aImageBaseUrl}$imageUrl';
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

  Future<void> _openCreateGroupDialog() async {
    await _loadAllMembers();
    if (!mounted) return;

    int step = 0; // 0 = select members, 1 = group info
    final searchCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final selectedIds = <String>{};
    Uint8List? pickedPhotoBytes;
    String? pickedPhotoName;
    bool creating = false;
    String? errorMsg;

    final createdGroup = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final query = searchCtrl.text.trim().toLowerCase();
          final filtered = _allMembers.where((m) {
            final name = (m['name'] ?? m['userName'] ?? '').toString().toLowerCase();
            final phone = (m['phone'] ?? m['mobile'] ?? '').toString().toLowerCase();
            return query.isEmpty || name.contains(query) || phone.contains(query);
          }).toList();

          final selectedMembers = _allMembers
              .where((m) => selectedIds.contains((m['userId'] ?? m['id'] ?? '').toString()))
              .toList();

          return AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
            title: Row(
              children: [
                if (step == 1)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: creating ? null : () => setDlg(() => step = 0),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step == 0 ? 'Add group members' : 'New group',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        step == 0 ? '${selectedIds.length} of 50 selected' : 'Add group name and photo',
                        style: const TextStyle(fontSize: 12.5, color: Colors.black54, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: creating ? null : () => Navigator.pop(ctx),
                ),
              ],
            ),
            content: SizedBox(
              width: 480,
              height: 480,
              child: step == 0
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (selectedMembers.isNotEmpty) ...[
                          SizedBox(
                            height: 62,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: selectedMembers.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (_, i) {
                                final m = selectedMembers[i];
                                final uid = (m['userId'] ?? m['id'] ?? '').toString();
                                final name = (m['name'] ?? 'Member').toString();
                                return Chip(
                                  avatar: CircleAvatar(
                                    backgroundColor: const Color(0xFF5B4CE6),
                                    child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Colors.white, fontSize: 11)),
                                  ),
                                  label: Text(name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  onDeleted: () => setDlg(() => selectedIds.remove(uid)),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        TextField(
                          controller: searchCtrl,
                          onChanged: (_) => setDlg(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search name or phone...',
                            prefixIcon: const Icon(Icons.search_rounded, size: 20),
                            filled: true,
                            fillColor: const Color(0xFFF3F4F6),
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: filtered.isEmpty
                              ? const Center(child: Text('No members found', style: TextStyle(color: Colors.black54)))
                              : ListView.separated(
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade100),
                                  itemBuilder: (_, i) {
                                    final m = filtered[i];
                                    final uid = (m['userId'] ?? m['id'] ?? '').toString();
                                    final name = (m['name'] ?? m['userName'] ?? 'Member').toString();
                                    final isOn = m['isOnline'] == true || m['online'] == true || m['status'] == 'online';
                                    final rawImg = (m['profileImage'] ?? m['avatar'] ?? m['image'] ?? '').toString().trim();
                                    final imgUrl = _resolveUrl(rawImg);
                                    final checked = selectedIds.contains(uid);

                                    return ListTile(
                                      onTap: uid.isEmpty
                                          ? null
                                          : () => setDlg(() {
                                                if (checked) {
                                                  selectedIds.remove(uid);
                                                } else if (selectedIds.length < 50) {
                                                  selectedIds.add(uid);
                                                }
                                              }),
                                      leading: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          CircleAvatar(
                                            radius: 24,
                                            backgroundColor: const Color(0xFFEDE9FE),
                                            backgroundImage: imgUrl.isNotEmpty ? NetworkImage(imgUrl) : null,
                                            child: imgUrl.isEmpty
                                                ? Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Color(0xFF5B4CE6), fontWeight: FontWeight.w700, fontSize: 16))
                                                : null,
                                          ),
                                          Positioned(
                                            right: -1,
                                            bottom: -1,
                                            child: Container(
                                              width: 12,
                                              height: 12,
                                              decoration: BoxDecoration(
                                                color: isOn ? const Color(0xFF10B981) : Colors.grey.shade400,
                                                shape: BoxShape.circle,
                                                border: Border.all(color: Colors.white, width: 2),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      title: Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                      subtitle: Text(isOn ? 'Online' : 'Offline', style: TextStyle(fontSize: 12, color: isOn ? const Color(0xFF047857) : Colors.grey.shade600)),
                                      trailing: Icon(
                                        checked ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                        color: checked ? const Color(0xFF5B4CE6) : Colors.grey.shade400,
                                        size: 24,
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Center(
                          child: InkWell(
                            onTap: () async {
                              final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                              if (f != null) {
                                final b = await f.readAsBytes();
                                setDlg(() {
                                  pickedPhotoBytes = b;
                                  pickedPhotoName = f.name;
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(44),
                            child: CircleAvatar(
                              radius: 44,
                              backgroundColor: const Color(0xFFEDE9FE),
                              backgroundImage: pickedPhotoBytes != null ? MemoryImage(pickedPhotoBytes!) : null,
                              child: pickedPhotoBytes == null
                                  ? const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.camera_alt_outlined, color: Color(0xFF5B4CE6), size: 28),
                                        SizedBox(height: 4),
                                        Text('Photo', style: TextStyle(fontSize: 11, color: Color(0xFF5B4CE6), fontWeight: FontWeight.w600)),
                                      ],
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(labelText: 'Group Name *', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: descCtrl,
                          decoration: const InputDecoration(labelText: 'Group Description (Optional)', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 14),
                        Text('Members: ${selectedMembers.length}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: selectedMembers
                              .take(8)
                              .map((m) => Chip(label: Text((m['name'] ?? 'Member').toString(), style: const TextStyle(fontSize: 12))))
                              .toList(),
                        ),
                        if (errorMsg != null) ...[
                          const SizedBox(height: 10),
                          Text(errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                        ],
                      ],
                    ),
            ),
            actions: [
              if (step == 0)
                ElevatedButton.icon(
                  onPressed: selectedIds.isEmpty ? null : () => setDlg(() => step = 1),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Next'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B4CE6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: creating
                      ? null
                      : () async {
                          final gName = nameCtrl.text.trim();
                          if (gName.isEmpty) {
                            setDlg(() => errorMsg = 'Please enter a group name');
                            return;
                          }
                          setDlg(() {
                            creating = true;
                            errorMsg = null;
                          });
                          try {
                            Response res;
                            if (pickedPhotoBytes != null && pickedPhotoName != null) {
                              final fd = FormData.fromMap({
                                'groupName': gName,
                                'groupDesc': descCtrl.text.trim(),
                                'groupProfile': MultipartFile.fromBytes(pickedPhotoBytes!, filename: pickedPhotoName),
                              });
                              res = await _dio().post('createGroup', data: fd);
                            } else {
                              res = await _dio().post('createGroup', data: {
                                'groupName': gName,
                                'groupDesc': descCtrl.text.trim(),
                              });
                            }
                            final raw = res.data;
                            final dataMap = (raw is Map && raw['data'] is Map)
                                ? Map<String, dynamic>.from(raw['data'] as Map)
                                : <String, dynamic>{};
                            final gid = (dataMap['groupId'] ?? dataMap['id'] ?? '').toString().trim();
                            if (gid.isNotEmpty && selectedIds.isNotEmpty) {
                              final list = selectedIds.toList();
                              await _dio().post('addGroupMember', data: {
                                'groupId': gid,
                                if (list.length == 1) 'userId': list.first else 'userIds': list,
                              });
                            }
                            final created = {
                              ...dataMap,
                              if (gid.isNotEmpty) 'groupId': gid,
                              'groupName': gName,
                              'chatType': 'group',
                            };
                            if (ctx.mounted) Navigator.pop(ctx, created);
                          } catch (e) {
                            setDlg(() {
                              creating = false;
                              errorMsg = 'Failed to create group: $e';
                            });
                          }
                        },
                  icon: const Icon(Icons.check_rounded),
                  label: Text(creating ? 'Creating...' : 'Create Group'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B4CE6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  ),
                ),
            ],
          );
        },
      ),
    );

    if (createdGroup != null) {
      await _loadChatList();
      _selectChat(createdGroup);
    }
  }

  Future<void> _addMemberToGroup(String groupId) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Member to Group'),
        content: SizedBox(
          width: 360,
          height: 320,
          child: _allMembers.isEmpty
              ? const Center(child: Text('No members available'))
              : ListView.builder(
                  itemCount: _allMembers.length,
                  itemBuilder: (_, i) {
                    final m = _allMembers[i];
                    final uid = (m['userId'] ?? m['id'] ?? '').toString();
                    final name = (m['name'] ?? m['userName'] ?? 'Member').toString();
                    return ListTile(
                      leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'M')),
                      title: Text(name),
                      onTap: () => Navigator.pop(ctx, uid),
                    );
                  },
                ),
        ),
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      try {
        await _dio().post('addGroupMember', data: {'groupId': groupId, 'userId': picked});
        await _loadGroupMembers(groupId);
      } catch (_) {}
    }
  }

  Future<void> _removeMemberFromGroup(String groupId, String userId) async {
    try {
      await _dio().post('remove-group-member', data: {'groupId': groupId, 'userId': userId});
      await _loadGroupMembers(groupId);
    } catch (_) {}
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
    return (chat['name'] ?? chat['groupName'] ?? chat['otherUserName'] ?? chat['title'] ?? 'Chat').toString();
  }

  String _formatMsgTime(dynamic raw) {
    if (raw == null) return '';
    final str = raw.toString();
    final dt = DateTime.tryParse(str);
    if (dt == null) return str.length > 8 ? '' : str;
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ap';
  }

  bool _isImageMessage(String body) {
    final low = body.toLowerCase();
    return (low.startsWith('http://') || low.startsWith('https://')) &&
        (low.contains('.png') || low.contains('.jpg') || low.contains('.jpeg') || low.contains('.webp') || low.contains('upload'));
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _listSub?.cancel();
    _locSub?.cancel();
    _audioPlayer.dispose();
    _searchCtrl.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _resolveUrl(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return '';
    if (clean.startsWith('http://') || clean.startsWith('https://')) return clean;
    return '${ConstRes.aImageBaseUrl}${clean.replaceFirst(RegExp(r'^/+'), '')}';
  }

  Future<void> _toggleAudioPlay(String msgId, String url) async {
    final resolved = _resolveUrl(url);
    if (resolved.isEmpty) return;
    try {
      if (_playingAudioId == msgId && _isAudioPlaying) {
        await _audioPlayer.pause();
        if (mounted) setState(() => _isAudioPlaying = false);
      } else {
        if (_playingAudioId != msgId) {
          await _audioPlayer.setUrl(resolved);
        }
        if (mounted) {
          setState(() {
            _playingAudioId = msgId;
            _isAudioPlaying = true;
          });
        }
        await _audioPlayer.play();
        _audioPlayer.playerStateStream.listen((state) {
          if (state.processingState == ProcessingState.completed && mounted) {
            setState(() => _isAudioPlaying = false);
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isAudioPlaying = false);
    }
  }

  String? _extractFirstUrl(String text) {
    final match = RegExp(r'https?://[^\s]+', caseSensitive: false).firstMatch(text);
    return match?.group(0);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 820;
    final showLeftPane = !isMobile || _selectedChat == null;
    final showRightPane = !isMobile || _selectedChat != null;

    return Row(
      children: [
        if (showLeftPane)
          Container(
            width: isMobile ? MediaQuery.of(context).size.width : 360,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Column(
              children: [
                // WhatsApp Web Left Header: Profile + New Chat + Create Group
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
                  color: const Color(0xFFF6F7FB),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFF5B4CE6),
                        child: Text(
                          widget.currentUserName.isNotEmpty ? widget.currentUserName[0].toUpperCase() : 'F',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.currentUserName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                      IconButton(
                        tooltip: WebL10n.tr(context, 'create_group'),
                        icon: const Icon(Icons.group_add_outlined, size: 20, color: Color(0xFF5B4CE6)),
                        onPressed: _openCreateGroupDialog,
                      ),
                      IconButton(
                        tooltip: 'Refresh Chats',
                        icon: const Icon(Icons.refresh_rounded, size: 20, color: Color(0xFF4B5563)),
                        onPressed: () {
                          _loadChatList();
                          _loadAllMembers();
                        },
                      ),
                    ],
                  ),
                ),

                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _loadChatList(),
                    decoration: InputDecoration(
                      hintText: WebL10n.tr(context, 'search_chats_groups'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      filled: true,
                      fillColor: const Color(0xFFF3F4F6),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // Filter Tabs: All | Groups | Chats | Online
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Row(
                    children: [
                      _filterPill(WebL10n.tr(context, 'view_all'), 0),
                      const SizedBox(width: 6),
                      _filterPill(WebL10n.tr(context, 'groups'), 1),
                      const SizedBox(width: 6),
                      _filterPill(WebL10n.tr(context, 'chats'), 2),
                      const SizedBox(width: 6),
                      _filterPill(WebL10n.tr(context, 'online'), 3),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Left List
                Expanded(child: _buildLeftList()),
              ],
            ),
          ),

        // Right Active Chat / Home Pane
        if (showRightPane)
          Expanded(
            child: _selectedChat == null
                ? (widget.emptyRightWidget ??
                    Center(
                      child: Text(
                        WebL10n.tr(context, 'select_chat_prompt'),
                        style: const TextStyle(fontSize: 15, color: Colors.black54),
                      ),
                    ))
                : _buildRightChatPane(isMobile),
          ),

        // Group Info Side Panel (WhatsApp Web style)
        if (_selectedChat != null && _showGroupInfoPanel && _isGroupChat(_selectedChat!))
          _buildGroupMembersPanel(),
      ],
    );
  }

  Widget _filterPill(String label, int idx) {
    final active = _leftFilter == idx;
    return InkWell(
      onTap: () => setState(() => _leftFilter = idx),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFEDE9FE) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: active ? const Color(0xFF5B4CE6) : const Color(0xFF4B5563),
          ),
        ),
      ),
    );
  }

  Widget _buildLeftList() {
    final query = _searchCtrl.text.trim().toLowerCase();

    if (_leftFilter == 3) {
      final online = _allMembers.where((m) {
        final name = (m['name'] ?? m['userName'] ?? '').toString().toLowerCase();
        return query.isEmpty || name.contains(query);
      }).toList()
        ..sort((a, b) {
          final aOn = a['isOnline'] == true || a['online'] == true || a['status'] == 'online';
          final bOn = b['isOnline'] == true || b['online'] == true || b['status'] == 'online';
          if (aOn == bOn) return 0;
          return aOn ? -1 : 1;
        });

      if (online.isEmpty) {
        return const Center(child: Text('No members found', style: TextStyle(color: Colors.black54)));
      }

      return ListView.separated(
        itemCount: online.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final m = online[i];
          final name = (m['name'] ?? m['userName'] ?? 'Member').toString();
          final isOn = m['isOnline'] == true || m['online'] == true || m['status'] == 'online';
          final isPrivate = m['locationSharing'] == false || m['isPrivateMode'] == true;
          return ListTile(
            leading: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFEDE9FE),
                  child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Color(0xFF5B4CE6))),
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: CircleAvatar(radius: 5, backgroundColor: isOn ? const Color(0xFF10B981) : Colors.grey.shade400),
                ),
              ],
            ),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text(
              '${isOn ? 'Online' : 'Offline'} · ${isPrivate ? 'Private Mode' : 'Live'}',
              style: TextStyle(fontSize: 12, color: isOn ? const Color(0xFF047857) : Colors.grey.shade600),
            ),
            onTap: () {
              final uid = (m['userId'] ?? m['id'] ?? '').toString();
              final match = _chats.where((c) => !_isGroupChat(c) && (c['otherUserId']?.toString() == uid || c['id']?.toString() == uid)).toList();
              if (match.isNotEmpty) {
                _selectChat(match.first);
              }
            },
          );
        },
      );
    }

    if (_loadingChats) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_chatError != null) {
      return Center(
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
      );
    }

    final filtered = _chats.where((c) {
      final isGrp = _isGroupChat(c);
      if (_leftFilter == 1 && !isGrp) return false;
      if (_leftFilter == 2 && isGrp) return false;
      if (query.isNotEmpty && !_extractTitle(c).toLowerCase().contains(query)) return false;
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return const Center(child: Text('No chats found', style: TextStyle(color: Colors.black54)));
    }

    return ListView.separated(
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final c = filtered[i];
        final isSelected = _selectedChat != null && _extractChatId(_selectedChat!) == _extractChatId(c);
        final title = _extractTitle(c);
        final lastMsg = (c['lastMessage'] ?? c['message'] ?? '').toString();
        final unread = int.tryParse((c['unreadCount'] ?? '0').toString()) ?? 0;
        final time = _formatMsgTime(c['updatedAt'] ?? c['time']);

        return ListTile(
          selected: isSelected,
          selectedTileColor: const Color(0xFFEDE9FE).withValues(alpha: 0.45),
          onTap: () => _selectChat(c),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFF5B4CE6).withValues(alpha: 0.14),
            child: Icon(
              _isGroupChat(c) ? Icons.groups_rounded : Icons.person_rounded,
              color: const Color(0xFF5B4CE6),
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
              if (time.isNotEmpty)
                Text(time, style: const TextStyle(fontSize: 11, color: Colors.black45)),
            ],
          ),
          subtitle: Text(lastMsg, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
          trailing: unread > 0
              ? CircleAvatar(
                  radius: 10,
                  backgroundColor: const Color(0xFF5B4CE6),
                  child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 10.5)),
                )
              : null,
        );
      },
    );
  }

  Widget _buildRightChatPane(bool isMobile) {
    final isGroup = _isGroupChat(_selectedChat!);
    return Column(
      children: [
        // Chat Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Row(
            children: [
              if (isMobile)
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => setState(() => _selectedChat = null),
                ),
              CircleAvatar(
                backgroundColor: const Color(0xFF5B4CE6).withValues(alpha: 0.14),
                child: Icon(
                  isGroup ? Icons.groups_rounded : Icons.person_rounded,
                  color: const Color(0xFF5B4CE6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: isGroup
                      ? () {
                          final next = !_showGroupInfoPanel;
                          setState(() => _showGroupInfoPanel = next);
                          if (next) _loadGroupMembers(_extractChatId(_selectedChat!));
                        }
                      : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_extractTitle(_selectedChat!), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                      Text(
                        isGroup ? 'Group · Click for Group Info & Members' : 'Online · End-to-end synced',
                        style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ),
              if (isGroup)
                OutlinedButton.icon(
                  onPressed: () {
                    final next = !_showGroupInfoPanel;
                    setState(() => _showGroupInfoPanel = next);
                    if (next) _loadGroupMembers(_extractChatId(_selectedChat!));
                  },
                  icon: const Icon(Icons.info_outline_rounded, size: 17),
                  label: Text(_showGroupInfoPanel ? 'Close Info' : 'Group Info'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF5B4CE6),
                    side: const BorderSide(color: Color(0xFF5B4CE6)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                ),
            ],
          ),
        ),

        // Messages List (FG Tracker theme bubbles, WhatsApp-style rich cards)
        Expanded(
          child: Container(
            color: const Color(0xFFF4F5FA),
            child: _loadingMessages
                ? const Center(child: CircularProgressIndicator())
                : SelectionArea(
                    child: ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(20),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) => _buildWhatsAppMessageBubble(_messages[i], i),
                    ),
                  ),
          ),
        ),

        // Reply Bar
        if (_replyToMessage != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFEDE9FE),
            child: Row(
              children: [
                const Icon(Icons.reply_rounded, size: 16, color: Color(0xFF5B4CE6)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (_replyToMessage!['message'] ?? _replyToMessage!['text'] ?? '').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF131129)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 16),
                  onPressed: () => setState(() => _replyToMessage = null),
                ),
              ],
            ),
          ),

        // Message Input Bar
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Attach image',
                onPressed: _sendImageAttachment,
                icon: const Icon(Icons.image_rounded, color: Color(0xFF5B4CE6)),
              ),
              Expanded(
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.enter): _sendCurrentMessage,
                  },
                  child: TextField(
                    controller: _msgCtrl,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: WebL10n.tr(context, 'type_message'),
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
                style: IconButton.styleFrom(backgroundColor: const Color(0xFF5B4CE6)),
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWhatsAppMessageBubble(Map<String, dynamic> m, int idx) {
    final senderId = (m['senderId'] ?? m['userId'] ?? '').toString();
    final isMe = senderId == widget.currentUserId;
    final msgId = (m['id'] ?? m['messageId'] ?? 'msg_$idx').toString();
    final type = (m['messageType'] ?? m['type'] ?? '').toString().toLowerCase().trim();
    final body = (m['message'] ?? m['text'] ?? m['content'] ?? '').toString();
    final senderName = (m['senderName'] ?? m['name'] ?? '').toString();
    final replyText = (m['replyMessage'] ?? (m['replyTo'] is Map ? m['replyTo']['message'] : null) ?? '').toString();
    final timeStr = _formatMsgTime(m['createdAt'] ?? m['time']);
    final isDeleted = m['isDeleted'] == true || m['isDeletedForEveryone'] == true || m['deleted'] == true;
    final isRead = m['isRead'] == true || m['read'] == true || m['status'] == 'read';
    final isOptimistic = m['_optimistic'] == true;

    final bubbleColor = isMe ? const Color(0xFF5B4CE6) : Colors.white;
    final primaryTextColor = isMe ? Colors.white : const Color(0xFF131129);
    final secondaryTextColor = isMe ? Colors.white70 : Colors.black54;

    // 1. Deleted Message
    if (isDeleted) {
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: bubbleColor, borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.block_rounded, size: 16, color: Colors.black45),
              const SizedBox(width: 6),
              Text(
                WebL10n.tr(context, 'message_deleted'),
                style: const TextStyle(fontSize: 13.5, fontStyle: FontStyle.italic, color: Colors.black54),
              ),
              if (timeStr.isNotEmpty) ...[
                const SizedBox(width: 10),
                Text(timeStr, style: const TextStyle(fontSize: 10.5, color: Colors.black45)),
              ],
            ],
          ),
        ),
      );
    }

    // 2. Call / Missed Call Message
    final callMeta = m['callLogMeta'] is Map ? m['callLogMeta'] as Map : null;
    final isCall = type == 'call' ||
        type == 'call_log' ||
        callMeta != null ||
        (body.toLowerCase().contains('missed') && body.toLowerCase().contains('call'));
    if (isCall) {
      final callStatus = (callMeta?['callStatus'] ?? m['callStatus'] ?? '').toString().toLowerCase();
      final isMissed = body.toLowerCase().contains('missed') ||
          callStatus == 'missed' ||
          callStatus == 'rejected' ||
          callStatus == 'busy';
      final isVideo = (callMeta?['callType'] ?? m['callType'] ?? '').toString().toLowerCase() == 'video' ||
          body.toLowerCase().contains('video');
      final duration = (callMeta?['duration'] ?? m['duration'] ?? '').toString();
      final callColor = isMissed ? const Color(0xFFE53935) : const Color(0xFF5B4CE6);
      final callIcon = isVideo
          ? (isMissed ? Icons.missed_video_call_rounded : Icons.videocam_rounded)
          : (isMissed ? Icons.phone_missed_rounded : (isMe ? Icons.call_made_rounded : Icons.phone_callback_rounded));
      final callLabel = isMissed
          ? WebL10n.tr(context, 'missed_call')
          : (isVideo ? WebL10n.tr(context, 'video_call') : WebL10n.tr(context, 'voice_call'));

      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(12),
            border: isMissed ? Border.all(color: const Color(0xFFFFCDD2)) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: callColor.withValues(alpha: 0.14),
                child: Icon(callIcon, color: callColor, size: 21),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      callLabel,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: isMissed ? callColor : const Color(0xFF131129)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [if (duration.isNotEmpty) duration, if (timeStr.isNotEmpty) timeStr].join(' · '),
                      style: TextStyle(fontSize: 11.5, color: isMissed ? callColor.withValues(alpha: 0.8) : Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget contentWidget;

    // 3. Voice / Audio Message
    if (type == 'audio' || type == 'voice') {
      final audioUrl = (m['audioUrl'] ?? m['mediaUrl'] ?? body).toString();
      final duration = (m['duration'] ?? m['audioDuration'] ?? '0:15').toString();
      final playingThis = _playingAudioId == msgId && _isAudioPlaying;

      contentWidget = SizedBox(
        width: 270,
        child: Row(
          children: [
            IconButton(
              onPressed: () => _toggleAudioPlay(msgId, audioUrl),
              icon: Icon(playingThis ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30, color: const Color(0xFF54656F)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(18, (b) {
                      final h = [8.0, 14.0, 20.0, 12.0, 18.0, 10.0][b % 6];
                      return Container(
                        width: 3,
                        height: h,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: playingThis ? const Color(0xFF34B7F1) : Colors.black38,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text(duration, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFFEDE9FE),
                  child: Text(
                    (senderName.isNotEmpty ? senderName[0] : 'U').toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6)),
                  ),
                ),
                const Positioned(
                  right: -2,
                  bottom: -2,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.mic_rounded, size: 11, color: Color(0xFF34B7F1)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    // 4. Document Message
    else if (type == 'document') {
      final docUrl = _resolveUrl((m['documentUrl'] ?? m['mediaUrl'] ?? body).toString());
      final fileName = (m['fileName'] ?? m['name'] ?? 'Document').toString();
      final fileSize = (m['fileSize'] ?? '').toString();
      contentWidget = InkWell(
        onTap: () {
          if (docUrl.isNotEmpty) launchUrl(Uri.parse(docUrl), webOnlyWindowName: '_blank');
        },
        child: Container(
          width: 260,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              const Icon(Icons.insert_drive_file_rounded, color: Color(0xFFE53935), size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    if (fileSize.isNotEmpty) Text(fileSize, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
              ),
              const Icon(Icons.download_rounded, color: Colors.black54),
            ],
          ),
        ),
      );
    }
    // 5. Location Message
    else if (type == 'location' || type == 'live_location') {
      final lat = (m['latitude'] ?? m['lat'] ?? '19.0760').toString();
      final lng = (m['longitude'] ?? m['lng'] ?? '72.8777').toString();
      final locName = (m['locationName'] ?? m['address'] ?? 'Shared Location').toString();
      contentWidget = InkWell(
        onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng'), webOnlyWindowName: '_blank'),
        child: Container(
          width: 250,
          decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const CircleAvatar(backgroundColor: Color(0xFFEF4444), child: Icon(Icons.location_on_rounded, color: Colors.white)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(locName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Text('$lat, $lng · Tap to open map', style: const TextStyle(fontSize: 11, color: Color(0xFF0369A1))),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    // 6. Video Message
    else if (type == 'video' || type == 'media') {
      final vidUrl = _resolveUrl((m['videoUrl'] ?? m['mediaUrl'] ?? body).toString());
      final caption = (m['caption'] ?? '').toString();
      contentWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              if (vidUrl.isNotEmpty) launchUrl(Uri.parse(vidUrl), webOnlyWindowName: '_blank');
            },
            child: Container(
              width: 240,
              height: 150,
              decoration: BoxDecoration(color: const Color(0xFF131129), borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: const CircleAvatar(radius: 24, backgroundColor: Colors.black54, child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32)),
            ),
          ),
          if (caption.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(caption, style: const TextStyle(fontSize: 13.5))),
        ],
      );
    }
    // 7. Image Message
    else if (type == 'image' || type == 'image_text' || _isImageMessage(body)) {
      final imgUrl = _resolveUrl((m['imageUrl'] ?? m['mediaUrl'] ?? body).toString());
      final caption = (m['caption'] ?? '').toString();
      contentWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(imgUrl, width: 250, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Text(body)),
          ),
          if (caption.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(caption, style: const TextStyle(fontSize: 13.5))),
        ],
      );
    }
    // 8. Link Preview + Normal Text
    else {
      final url = _extractFirstUrl(body);
      if (url != null) {
        final uri = Uri.tryParse(url);
        final host = uri?.host ?? url;
        contentWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => launchUrl(Uri.parse(url), webOnlyWindowName: '_blank'),
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    const CircleAvatar(radius: 18, backgroundColor: Color(0xFFDBEAFE), child: Icon(Icons.public_rounded, color: Color(0xFF1D4ED8), size: 19)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((m['linkTitle'] ?? host).toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          Text(url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFF1D4ED8))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(body, style: TextStyle(fontSize: 14, color: primaryTextColor)),
          ],
        );
      } else {
        contentWidget = Text(body, style: TextStyle(fontSize: 14, color: primaryTextColor));
      }
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: const Color(0xFF131129).withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe && senderName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(senderName, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6))),
              ),
            if (replyText.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isMe ? Colors.white.withValues(alpha: 0.16) : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(8),
                  border: Border(left: BorderSide(color: isMe ? Colors.white70 : const Color(0xFF5B4CE6), width: 3.5)),
                ),
                child: Text(replyText, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: secondaryTextColor)),
              ),
            contentWidget,
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (timeStr.isNotEmpty) Text(timeStr, style: TextStyle(fontSize: 10.5, color: secondaryTextColor)),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    isOptimistic ? Icons.check_rounded : Icons.done_all_rounded,
                    size: 15,
                    color: isRead ? const Color(0xFF93C5FD) : Colors.white70,
                  ),
                ],
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => setState(() => _replyToMessage = m),
                  child: Icon(Icons.reply_rounded, size: 14, color: secondaryTextColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupMembersPanel() {
    final groupId = _extractChatId(_selectedChat!);
    return Container(
      width: 310,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Group Info & Members', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  tooltip: 'Add Member',
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 19, color: Color(0xFF5B4CE6)),
                  onPressed: () => _addMemberToGroup(groupId),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded, size: 19),
                  onPressed: () => setState(() => _showGroupInfoPanel = false),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loadingMembers
                ? const Center(child: CircularProgressIndicator())
                : _groupMembers.isEmpty
                    ? const Center(child: Text('No members found', style: TextStyle(color: Colors.black54)))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _groupMembers.length,
                        separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade100),
                        itemBuilder: (_, i) {
                          final m = _groupMembers[i];
                          final uid = (m['userId'] ?? m['id'] ?? '').toString();
                          final name = (m['name'] ?? m['userName'] ?? 'Member').toString();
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
                                  radius: 18,
                                  backgroundColor: const Color(0xFFEDE9FE),
                                  backgroundImage: imgUrl.isNotEmpty ? NetworkImage(imgUrl) : null,
                                  child: imgUrl.isEmpty
                                      ? Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Color(0xFF5B4CE6), fontWeight: FontWeight.w700))
                                      : null,
                                ),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: CircleAvatar(radius: 5, backgroundColor: isOnline ? const Color(0xFF10B981) : Colors.grey.shade400),
                                ),
                              ],
                            ),
                            title: Row(
                              children: [
                                Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isAdmin ? const Color(0xFFEDE9FE) : const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(isAdmin ? 'Admin' : 'Member', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: isAdmin ? const Color(0xFF5B4CE6) : Colors.black54)),
                                ),
                              ],
                            ),
                            subtitle: Text('${isOnline ? 'Online' : 'Offline'} · ${isPrivate ? 'Private' : 'Live'}', style: const TextStyle(fontSize: 11.5)),
                            trailing: !isAdmin && uid.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Remove member',
                                    icon: const Icon(Icons.remove_circle_outline_rounded, size: 17, color: Colors.redAccent),
                                    onPressed: () => _removeMemberFromGroup(groupId, uid),
                                  )
                                : null,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

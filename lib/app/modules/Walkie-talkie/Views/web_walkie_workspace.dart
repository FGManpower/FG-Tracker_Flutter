import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';

class WebWalkieWorkspace extends StatefulWidget {
  const WebWalkieWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebWalkieWorkspace> createState() => _WebWalkieWorkspaceState();
}

class _WebWalkieWorkspaceState extends State<WebWalkieWorkspace> {
  bool _loading = true;
  List<Map<String, dynamic>> _channels = [];
  Map<String, dynamic>? _selectedChannel;
  String? _activeSpeakerName;
  bool _isTransmitting = false;
  String? _statusMessage;
  StreamSubscription<Map<String, dynamic>>? _walkieSub;

  @override
  void initState() {
    super.initState();
    WebSocketSyncService.instance.connectWalkie();
    _loadChannels();
    _walkieSub = WebSocketSyncService.instance.onWalkieEvent.listen(_onWalkieEvent);
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadChannels() async {
    setState(() => _loading = true);
    try {
      final res = await _dio().get('walkie/channels');
      final raw = res.data;
      List<dynamic> list = [];
      if (raw is List) {
        list = raw;
      } else if (raw is Map) {
        if (raw['channels'] is List) {
          list = raw['channels'] as List;
        } else if (raw['data'] is List) {
          list = raw['data'] as List;
        }
      }
      if (mounted) {
        setState(() {
          _channels = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onWalkieEvent(Map<String, dynamic> event) {
    final evt = (event['_event'] ?? '').toString();
    if (!mounted) return;

    if (evt == 'ptt_granted') {
      setState(() {
        _isTransmitting = true;
        _statusMessage = 'Transmitting live...';
      });
    } else if (evt == 'ptt_denied' || evt == 'walkie_access_denied') {
      setState(() {
        _isTransmitting = false;
        _statusMessage = (event['reason'] ?? event['message'] ?? 'PTT denied').toString();
      });
    } else if (evt == 'walkie_speaker_active') {
      setState(() {
        _activeSpeakerName = (event['speakerName'] ?? event['name'] ?? 'Someone').toString();
      });
    } else if (evt == 'walkie_speaker_stopped') {
      setState(() {
        _activeSpeakerName = null;
        _isTransmitting = false;
      });
    } else if (evt == 'walkie_device_handoff') {
      setState(() {
        _isTransmitting = false;
        _activeSpeakerName = null;
        _selectedChannel = null;
        _statusMessage = (event['message'] ?? 'Walkie-Talkie moved to another device.').toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_statusMessage!)),
      );
    }
  }

  void _selectChannel(Map<String, dynamic> ch) {
    final prevId = (_selectedChannel?['groupId'] ?? _selectedChannel?['id'] ?? '').toString();
    if (prevId.isNotEmpty) {
      WebSocketSyncService.instance.leaveWalkieSession(prevId);
    }
    final nextId = (ch['groupId'] ?? ch['id'] ?? '').toString();
    setState(() {
      _selectedChannel = ch;
      _activeSpeakerName = null;
      _isTransmitting = false;
      _statusMessage = 'Connected to channel';
    });
    if (nextId.isNotEmpty) {
      WebSocketSyncService.instance.joinWalkieSession(nextId);
    }
  }

  void _startTalk() {
    final gid = (_selectedChannel?['groupId'] ?? _selectedChannel?['id'] ?? '').toString();
    if (gid.isEmpty) return;
    WebSocketSyncService.instance.requestWalkiePtt(gid);
  }

  void _stopTalk() {
    final gid = (_selectedChannel?['groupId'] ?? _selectedChannel?['id'] ?? '').toString();
    if (gid.isEmpty) return;
    WebSocketSyncService.instance.releaseWalkiePtt(gid);
    setState(() {
      _isTransmitting = false;
      _statusMessage = 'Ready (Hold Spacebar or Button to Talk)';
    });
  }

  @override
  void dispose() {
    final gid = (_selectedChannel?['groupId'] ?? _selectedChannel?['id'] ?? '').toString();
    if (gid.isNotEmpty) {
      WebSocketSyncService.instance.leaveWalkieSession(gid);
    }
    WebSocketSyncService.instance.disconnectWalkie();
    _walkieSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 340,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Walkie-Talkie Channels',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh channels',
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: _loadChannels,
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: const Text(
                  'Note: Only one active Walkie session is allowed per account. Joining on Web shares your account trial/subscription pool with Mobile.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF9A3412)),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _channels.isEmpty
                        ? const Center(child: Text('No Walkie channels available'))
                        : ListView.separated(
                            itemCount: _channels.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final ch = _channels[i];
                              final gid = (ch['groupId'] ?? ch['id'] ?? '').toString();
                              final selectedId = (_selectedChannel?['groupId'] ?? _selectedChannel?['id'] ?? '').toString();
                              return ListTile(
                                selected: gid == selectedId,
                                selectedTileColor: const Color(0xFFF3EEFD),
                                onTap: () => _selectChannel(ch),
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFF3EEFD),
                                  child: Icon(Icons.radio_rounded, color: Color(0xFF7B61FF)),
                                ),
                                title: Text((ch['groupName'] ?? ch['name'] ?? 'Channel').toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text('${ch['memberCount'] ?? 0} members'),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _selectedChannel == null
              ? const Center(child: Text('Select a Walkie channel to join'))
              : Focus(
                  autofocus: true,
                  onKeyEvent: (_, event) {
                    if (event.logicalKey == LogicalKeyboardKey.space) {
                      if (event is KeyDownEvent && !_isTransmitting) {
                        _startTalk();
                        return KeyEventResult.handled;
                      } else if (event is KeyUpEvent) {
                        _stopTalk();
                        return KeyEventResult.handled;
                      }
                    }
                    return KeyEventResult.ignored;
                  },
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          (_selectedChannel!['groupName'] ?? _selectedChannel!['name'] ?? 'Channel').toString(),
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _activeSpeakerName != null
                              ? 'Speaker: $_activeSpeakerName'
                              : (_statusMessage ?? 'Hold Spacebar or Button to Talk'),
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 28),
                        GestureDetector(
                          onTapDown: (_) => _startTalk(),
                          onTapUp: (_) => _stopTalk(),
                          onTapCancel: _stopTalk,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isTransmitting ? Colors.red : const Color(0xFF7B61FF),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isTransmitting ? Colors.red : const Color(0xFF7B61FF)).withValues(alpha: 0.35),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                _isTransmitting ? 'TALKING' : 'HOLD PTT',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

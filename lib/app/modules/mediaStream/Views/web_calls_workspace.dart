import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';

class WebCallsWorkspace extends StatefulWidget {
  const WebCallsWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebCallsWorkspace> createState() => _WebCallsWorkspaceState();
}

class _WebCallsWorkspaceState extends State<WebCallsWorkspace> {
  bool _loading = true;
  List<Map<String, dynamic>> _history = [];
  Map<String, dynamic>? _incomingCall;
  String? _activeCallId;
  bool _isMicMuted = false;
  bool _isCameraOn = false;
  bool _isScreenSharing = false;

  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  MediaStream? _localStream;
  MediaStream? _screenStream;
  StreamSubscription<Map<String, dynamic>>? _callSub;

  @override
  void initState() {
    super.initState();
    _localRenderer.initialize();
    _loadHistory();
    _callSub = WebSocketSyncService.instance.onCallEvent.listen(_onCallEvent);
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    try {
      final res = await _dio().get('history');
      final raw = res.data;
      List<dynamic> list = [];
      if (raw is List) {
        list = raw;
      } else if (raw is Map) {
        if (raw['data'] is List) {
          list = raw['data'] as List;
        } else if (raw['calls'] is List) {
          list = raw['calls'] as List;
        }
      }
      if (mounted) {
        setState(() {
          _history = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onCallEvent(Map<String, dynamic> event) {
    final evt = (event['_event'] ?? '').toString();
    if (!mounted) return;

    if (evt == 'newCall' || evt == 'group_call_started') {
      setState(() => _incomingCall = event);
    } else if (evt == 'callEnded' ||
        evt == 'callCancelled' ||
        evt == 'callRejected' ||
        evt == 'group_call_ended' ||
        evt == 'groupCallEnded') {
      setState(() {
        _incomingCall = null;
        _activeCallId = null;
      });
      _stopLocalMedia();
      _loadHistory();
    }
  }

  Future<void> _startPreviewMedia({required bool video}) async {
    try {
      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': video,
      });
      _localStream?.dispose();
      _localStream = stream;
      _localRenderer.srcObject = stream;
      if (mounted) {
        setState(() {
          _isCameraOn = video;
          _isMicMuted = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Browser mic/camera permission required: $e')),
        );
      }
    }
  }

  Future<void> _toggleScreenShare() async {
    if (_isScreenSharing) {
      await _screenStream?.dispose();
      _screenStream = null;
      _localRenderer.srcObject = _localStream;
      if (_activeCallId != null) {
        WebSocketSyncService.instance.emitScreenShareStop(callId: _activeCallId!);
      }
      if (mounted) setState(() => _isScreenSharing = false);
      return;
    }

    try {
      final displayStream = await navigator.mediaDevices.getDisplayMedia({
        'video': true,
        'audio': true,
      });
      _screenStream = displayStream;
      _localRenderer.srcObject = displayStream;
      if (_activeCallId != null) {
        WebSocketSyncService.instance.emitScreenShareStart(callId: _activeCallId!);
      }
      if (mounted) setState(() => _isScreenSharing = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Screen share cancelled or blocked: $e')),
        );
      }
    }
  }

  Future<void> _stopLocalMedia() async {
    await _screenStream?.dispose();
    await _localStream?.dispose();
    _screenStream = null;
    _localStream = null;
    _localRenderer.srcObject = null;
    if (mounted) {
      setState(() {
        _isCameraOn = false;
        _isScreenSharing = false;
      });
    }
  }

  Future<void> _joinCallLinkDialog() async {
    final ctrl = TextEditingController();
    final token = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Join Group Call Link'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'Paste call link token...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Join'),
          ),
        ],
      ),
    );
    if (token == null || token.isEmpty) return;
    await _startPreviewMedia(video: true);
    WebSocketSyncService.instance.joinGroupCallLink(token, (ack) {
      if (!mounted) return;
      if (ack is Map && ack['success'] == true) {
        setState(() => _activeCallId = ack['callId']?.toString());
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text((ack is Map ? ack['message'] : 'Unable to join').toString())),
        );
      }
    });
  }

  @override
  void dispose() {
    _callSub?.cancel();
    _stopLocalMedia();
    _localRenderer.dispose();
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
                        'Calls & Screen Share',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Join Call Link',
                      icon: const Icon(Icons.link_rounded, color: Color(0xFF7B61FF)),
                      onPressed: _joinCallLinkDialog,
                    ),
                    IconButton(
                      tooltip: 'Refresh history',
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: _loadHistory,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _history.isEmpty
                        ? const Center(child: Text('No call history yet'))
                        : ListView.separated(
                            itemCount: _history.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final c = _history[i];
                              final name = (c['name'] ?? c['callerName'] ?? c['receiverName'] ?? 'Call').toString();
                              final status = (c['status'] ?? c['callStatus'] ?? '').toString();
                              final isVideo = c['isVideo'] == true || c['is_video'] == 1;
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFFF3EEFD),
                                  child: Icon(
                                    isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                                    color: const Color(0xFF7B61FF),
                                  ),
                                ),
                                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(status.isNotEmpty ? status : 'Completed'),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            color: const Color(0xFF141221),
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                if (_incomingCall != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF26213B),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF7B61FF)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.ring_volume_rounded, color: Colors.greenAccent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Incoming call from ${(_incomingCall!['callerName'] ?? _incomingCall!['name'] ?? 'User').toString()}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final cid = (_incomingCall!['callId'] ?? '').toString();
                            final callerId = (_incomingCall!['callerId'] ?? '').toString();
                            WebSocketSyncService.instance.emitCallReject(callId: cid, callerId: callerId);
                            setState(() => _incomingCall = null);
                          },
                          child: const Text('Decline', style: TextStyle(color: Colors.redAccent)),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            final cid = (_incomingCall!['callId'] ?? '').toString();
                            setState(() {
                              _activeCallId = cid;
                              _incomingCall = null;
                            });
                            await _startPreviewMedia(video: true);
                          },
                          child: const Text('Accept'),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      color: const Color(0xFF1E1A2E),
                      child: (_isCameraOn || _isScreenSharing)
                          ? RTCVideoView(_localRenderer, mirror: !_isScreenSharing)
                          : const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.video_call_rounded, size: 64, color: Colors.white54),
                                  SizedBox(height: 12),
                                  Text(
                                    'Test Web Camera or Desktop Screen Share below',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _startPreviewMedia(video: !_isCameraOn),
                      icon: Icon(_isCameraOn ? Icons.videocam_off_rounded : Icons.videocam_rounded),
                      label: Text(_isCameraOn ? 'Stop Camera' : 'Start Camera'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _toggleScreenShare,
                      icon: Icon(_isScreenSharing ? Icons.stop_screen_share_rounded : Icons.screen_share_rounded),
                      label: Text(_isScreenSharing ? 'Stop Screen Share' : 'Share Screen'),
                    ),
                    if (_localStream != null)
                      ElevatedButton.icon(
                        onPressed: () {
                          final nextMute = !_isMicMuted;
                          for (final track in _localStream!.getAudioTracks()) {
                            track.enabled = !nextMute;
                          }
                          setState(() => _isMicMuted = nextMute);
                        },
                        icon: Icon(_isMicMuted ? Icons.mic_off_rounded : Icons.mic_rounded),
                        label: Text(_isMicMuted ? 'Unmute' : 'Mute'),
                      ),
                    if (_activeCallId != null)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () {
                          WebSocketSyncService.instance.emitCallEnd(callId: _activeCallId!);
                          setState(() => _activeCallId = null);
                          _stopLocalMedia();
                        },
                        icon: const Icon(Icons.call_end_rounded, color: Colors.white),
                        label: const Text('End Call', style: TextStyle(color: Colors.white)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

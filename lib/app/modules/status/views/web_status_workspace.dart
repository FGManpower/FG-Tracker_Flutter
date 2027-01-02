import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';
import 'package:fgtracker/app/config/web_theme.dart';

class WebStatusWorkspace extends StatefulWidget {
  const WebStatusWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebStatusWorkspace> createState() => _WebStatusWorkspaceState();
}

class _WebStatusWorkspaceState extends State<WebStatusWorkspace>
    with SingleTickerProviderStateMixin {
  static const List<String> _paletteHex = <String>[
    '#7B61FF',
    '#E11D48',
    '#059669',
    '#D97706',
    '#2563EB',
    '#1E1A2E',
  ];

  bool _loading = true;
  bool _posting = false;
  bool _sendingReply = false;
  bool _paused = false;
  String? _loadError;

  List<Map<String, dynamic>> _myStatuses = [];
  List<Map<String, dynamic>> _feedGroups = [];

  List<Map<String, dynamic>> _activeStoryList = [];
  int _activeStoryIndex = 0;
  bool _isViewingMine = false;
  String _activeOwnerName = '';
  String _activeOwnerAvatar = '';

  VideoPlayerController? _videoCtrl;
  bool _videoInitializing = false;
  final TextEditingController _replyCtrl = TextEditingController();
  final FocusNode _replyFocus = FocusNode();
  late final AnimationController _progressCtrl;
  StreamSubscription<Map<String, dynamic>>? _statusSocketSub;

  @override
  void initState() {
    super.initState();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          _onStoryTimerComplete();
        }
      });
    _replyFocus.addListener(() {
      if (_replyFocus.hasFocus) {
        _pauseStory();
      } else if (_activeStoryList.isNotEmpty && !_paused) {
        _resumeStory();
      }
    });
    _loadStatuses();
    _statusSocketSub = WebSocketSyncService.instance.onStatusEvent.listen((_) {
      if (mounted && !_loading) {
        _loadStatuses(silent: true);
      }
    });
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  String _resolveMediaUrl(String? raw) {
    final path = (raw ?? '').trim();
    if (path.isEmpty ||
        path.toLowerCase() == 'null' ||
        path.toLowerCase() == 'unknown') {
      return '';
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final base = ConstRes.aImageBaseUrl.endsWith('/')
        ? ConstRes.aImageBaseUrl
        : '${ConstRes.aImageBaseUrl}/';
    final clean = path.startsWith('/') ? path.substring(1) : path;
    return '$base$clean';
  }

  String _pickName(Map<String, dynamic> userMap, Map<String, dynamic> item) {
    for (final candidate in [
      userMap['name'],
      userMap['Name'],
      userMap['userName'],
      userMap['user_name'],
      userMap['fullName'],
      item['userName'],
      item['user_name'],
      item['Name'],
      item['name'],
      userMap['mobileNo'],
      userMap['phone'],
      item['mobileNo'],
      item['phone'],
    ]) {
      final s = (candidate ?? '').toString().trim();
      if (s.isNotEmpty &&
          s.toLowerCase() != 'null' &&
          s.toLowerCase() != 'unknown') {
        return s;
      }
    }
    return 'User';
  }

  String _pickAvatar(Map<String, dynamic> userMap, Map<String, dynamic> item) {
    for (final candidate in [
      userMap['profilePic'],
      userMap['profile_pic'],
      userMap['profileImage'],
      userMap['profile_image'],
      userMap['avatar'],
      userMap['image'],
      item['profilePic'],
      item['profile_pic'],
      item['profileImage'],
      item['profile_image'],
      item['avatar'],
    ]) {
      final url = _resolveMediaUrl(candidate?.toString());
      if (url.isNotEmpty) return url;
    }
    return '';
  }

  String _formatTime(dynamic raw) {
    if (raw == null) return '';
    final str = raw.toString().trim();
    if (str.isEmpty) return '';
    final dt = DateTime.tryParse(str)?.toLocal();
    if (dt == null) return str;
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24 && dt.day == DateTime.now().day) {
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return 'Today, $h:$m $ampm';
    }
    if (diff.inHours < 48) {
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final m = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return 'Yesterday, $h:$m $ampm';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Color _parseHexColor(String? raw, {Color fallback = const Color(0xFF1E1A2E)}) {
    final s = (raw ?? '').trim().replaceAll('#', '');
    if (s.length == 6) {
      final v = int.tryParse('FF$s', radix: 16);
      if (v != null) return Color(v);
    } else if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      if (v != null) return Color(v);
    }
    return fallback;
  }

  bool _isVideoStatus(Map<String, dynamic> status) {
    final type = (status['type'] ?? '').toString().toLowerCase();
    if (type == 'video') return true;
    final url = (status['mediaUrl'] ?? status['url'] ?? '').toString().toLowerCase();
    return url.endsWith('.mp4') ||
        url.endsWith('.webm') ||
        url.endsWith('.mov') ||
        url.endsWith('.m4v');
  }

  Map<String, dynamic>? get _currentStatus {
    if (_activeStoryList.isEmpty ||
        _activeStoryIndex < 0 ||
        _activeStoryIndex >= _activeStoryList.length) {
      return null;
    }
    return _activeStoryList[_activeStoryIndex];
  }

  List<Map<String, dynamic>> _parseList(dynamic raw, List<String> keys) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      for (final k in keys) {
        if (raw[k] is List) {
          return (raw[k] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      if (raw['data'] is Map) {
        final nested = raw['data'] as Map;
        for (final k in keys) {
          if (nested[k] is List) {
            return (nested[k] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
      }
    }
    return [];
  }

  List<Map<String, dynamic>> _normalizeFeedGroups(dynamic feedRaw) {
    final rawList = _parseList(feedRaw, ['feed', 'statuses', 'data', 'users']);
    final normalized = <Map<String, dynamic>>[];

    for (final item in rawList) {
      if (item['statuses'] is List) {
        final userMap = item['user'] is Map
            ? Map<String, dynamic>.from(item['user'] as Map)
            : <String, dynamic>{};
        final statuses = (item['statuses'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (statuses.isEmpty) continue;
        normalized.add({
          'user': userMap,
          'userId': (userMap['id'] ?? userMap['userId'] ?? item['userId'] ?? '').toString(),
          'name': _pickName(userMap, item),
          'profilePic': _pickAvatar(userMap, item),
          'isAllViewed': item['isAllViewed'] == true ||
              statuses.every((s) => s['isViewed'] == true),
          'latestTimestamp':
              (item['latestTimestamp'] ?? statuses.last['createdAt'] ?? '').toString(),
          'statuses': statuses,
        });
      } else {
        final userMap = item['user'] is Map
            ? Map<String, dynamic>.from(item['user'] as Map)
            : <String, dynamic>{};
        normalized.add({
          'user': userMap,
          'userId': (item['userId'] ?? userMap['id'] ?? '').toString(),
          'name': _pickName(userMap, item),
          'profilePic': _pickAvatar(userMap, item),
          'isAllViewed': item['isViewed'] == true,
          'latestTimestamp': (item['createdAt'] ?? '').toString(),
          'statuses': [item],
        });
      }
    }
    return normalized;
  }

  Future<void> _loadStatuses({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final results = await Future.wait([
        _dio().get('status/my-status'),
        _dio().get('status/feed'),
      ]);

      final myStatuses = _parseList(results[0].data, ['statuses', 'data', 'items']);
      final feedGroups = _normalizeFeedGroups(results[1].data);

      if (!mounted) return;
      setState(() {
        _myStatuses = myStatuses;
        _feedGroups = feedGroups;
        _loading = false;
        _loadError = null;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final msg = (data is Map && data['message'] != null)
          ? data['message'].toString()
          : (e.message ?? 'Could not load status updates');
      setState(() {
        _loading = false;
        _loadError = msg;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Could not load status updates: $e';
      });
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFB91C1C) : const Color(0xFF131129),
      ),
    );
  }

  Future<void> _createTextStatus() async {
    final textCtrl = TextEditingController();
    String selectedColor = _paletteHex.first;
    String? dialogError;
    bool submitting = false;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('New Text Status'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _parseHexColor(selectedColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: textCtrl,
                    maxLines: 3,
                    maxLength: 500,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: const InputDecoration(
                      hintText: 'Share a 24-hour update...',
                      hintStyle: TextStyle(color: Colors.white60),
                      border: InputBorder.none,
                      counterStyle: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Background Color',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _paletteHex.map((hex) {
                    final active = hex == selectedColor;
                    return GestureDetector(
                      onTap: () => setDlgState(() => selectedColor = hex),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _parseHexColor(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active ? Colors.black : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    dialogError!,
                    style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final text = textCtrl.text.trim();
                      if (text.isEmpty) {
                        setDlgState(() => dialogError = 'Please enter status text.');
                        return;
                      }
                      setDlgState(() {
                        submitting = true;
                        dialogError = null;
                      });
                      try {
                        await _dio().post('status/create', data: {
                          'type': 'text',
                          'content': text,
                          'backgroundColor': selectedColor,
                          'fontStyle': 'default',
                          'durationSeconds': 15,
                          'privacyType': 'contacts',
                        });
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on DioException catch (e) {
                        final data = e.response?.data;
                        final msg = (data is Map && data['message'] != null)
                            ? data['message'].toString()
                            : (e.message ?? 'Failed to post status');
                        if (ctx.mounted) {
                          setDlgState(() {
                            submitting = false;
                            dialogError = msg;
                          });
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setDlgState(() {
                            submitting = false;
                            dialogError = 'Failed to post status: $e';
                          });
                        }
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Post'),
            ),
          ],
        ),
      ),
    );
    textCtrl.dispose();
    if (created == true) {
      _showSnack('Status posted');
      await _loadStatuses();
    }
  }

  Future<void> _uploadMediaStatus({required bool isVideo}) async {
    if (_posting) return;
    try {
      final picker = ImagePicker();
      final file = isVideo
          ? await picker.pickVideo(source: ImageSource.gallery)
          : await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;

      setState(() => _posting = true);
      final bytes = await file.readAsBytes();
      final formData = FormData.fromMap({
        'type': isVideo ? 'video' : 'image',
        'content': '',
        'backgroundColor': '#000000',
        'fontStyle': 'default',
        'durationSeconds': isVideo ? 30 : 15,
        'privacyType': 'contacts',
        'media': MultipartFile.fromBytes(
          bytes,
          filename: file.name.isNotEmpty
              ? file.name
              : (isVideo ? 'status.mp4' : 'status.jpg'),
        ),
      });

      await _dio().post('status/create', data: formData);
      if (!mounted) return;
      setState(() => _posting = false);
      _showSnack(isVideo ? 'Video status posted' : 'Image status posted');
      await _loadStatuses();
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _posting = false);
      final data = e.response?.data;
      final msg = (data is Map && data['message'] != null)
          ? data['message'].toString()
          : (e.message ?? 'Failed to upload status');
      _showSnack(msg, isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _posting = false);
      _showSnack('Failed to upload status: $e', isError: true);
    }
  }

  Future<void> _disposeVideo() async {
    final old = _videoCtrl;
    _videoCtrl = null;
    if (old != null) {
      try {
        await old.pause();
        await old.dispose();
      } catch (_) {}
    }
  }

  void _startStoryProgress({int seconds = 15}) {
    _progressCtrl.stop();
    _progressCtrl.duration = Duration(seconds: seconds.clamp(5, 60));
    _paused = false;
    _progressCtrl.forward(from: 0);
  }

  void _pauseStory() {
    if (!_paused) {
      setState(() => _paused = true);
    }
    _progressCtrl.stop();
    _videoCtrl?.pause();
  }

  void _resumeStory() {
    if (_paused) {
      setState(() => _paused = false);
    }
    _progressCtrl.forward();
    _videoCtrl?.play();
  }

  void _onStoryTimerComplete() {
    if (_activeStoryIndex < _activeStoryList.length - 1) {
      _stepStory(1);
    } else {
      // End of current contact's stories -> advance to next contact if viewing feed
      if (!_isViewingMine && _feedGroups.isNotEmpty) {
        final curOwner = _activeOwnerName;
        final curIdx = _feedGroups.indexWhere((g) => g['name'] == curOwner);
        if (curIdx >= 0 && curIdx + 1 < _feedGroups.length) {
          _openFeedGroup(_feedGroups[curIdx + 1]);
          return;
        }
      }
      setState(() => _paused = true);
    }
  }

  Future<void> _initStoryMediaAndTimer() async {
    await _disposeVideo();
    final cur = _currentStatus;
    if (cur == null) return;

    if (_isVideoStatus(cur)) {
      final url = _resolveMediaUrl((cur['mediaUrl'] ?? cur['url'] ?? '').toString());
      if (url.isEmpty) {
        _startStoryProgress(seconds: 15);
        return;
      }
      if (mounted) setState(() => _videoInitializing = true);
      try {
        final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
        await ctrl.initialize();
        await ctrl.setLooping(false);
        await ctrl.play();
        if (!mounted) {
          await ctrl.dispose();
          return;
        }
        final durSec = ctrl.value.duration.inSeconds;
        setState(() {
          _videoCtrl = ctrl;
          _videoInitializing = false;
        });
        _startStoryProgress(seconds: durSec > 0 ? durSec : 30);
      } catch (_) {
        if (mounted) setState(() => _videoInitializing = false);
        _startStoryProgress(seconds: 15);
      }
    } else {
      final rawDur = cur['durationSeconds'];
      final sec = rawDur is num ? rawDur.toInt() : int.tryParse('$rawDur') ?? 15;
      _startStoryProgress(seconds: sec);
    }
  }

  Future<void> _markCurrentViewed() async {
    final cur = _currentStatus;
    if (cur == null || _isViewingMine) return;
    final id = (cur['id'] ?? cur['statusId'] ?? '').toString();
    if (id.isEmpty) return;
    try {
      await _dio().post('status/$id/view');
      if (mounted) {
        setState(() {
          cur['isViewed'] = true;
          for (final g in _feedGroups) {
            final list = g['statuses'] as List?;
            if (list != null && list.every((s) => s['isViewed'] == true)) {
              g['isAllViewed'] = true;
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _openMyStatuses(int initialIndex) async {
    if (_myStatuses.isEmpty) return;
    setState(() {
      _isViewingMine = true;
      _activeOwnerName = 'My Status';
      _activeOwnerAvatar = '';
      _activeStoryList = _myStatuses;
      _activeStoryIndex = initialIndex.clamp(0, _myStatuses.length - 1);
    });
    await _initStoryMediaAndTimer();
  }

  Future<void> _openFeedGroup(Map<String, dynamic> group) async {
    final statuses = (group['statuses'] as List?)
            ?.whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList() ??
        [];
    if (statuses.isEmpty) return;
    final firstUnviewed = statuses.indexWhere((s) => s['isViewed'] != true);
    setState(() {
      _isViewingMine = false;
      _activeOwnerName = (group['name'] ?? 'User').toString();
      _activeOwnerAvatar = (group['profilePic'] ?? '').toString();
      _activeStoryList = statuses;
      _activeStoryIndex = firstUnviewed >= 0 ? firstUnviewed : 0;
    });
    await _markCurrentViewed();
    await _initStoryMediaAndTimer();
  }

  Future<void> _stepStory(int delta) async {
    final next = _activeStoryIndex + delta;
    if (next < 0 || next >= _activeStoryList.length) return;
    setState(() => _activeStoryIndex = next);
    await _markCurrentViewed();
    await _initStoryMediaAndTimer();
  }

  Future<void> _deleteCurrentStatus() async {
    final cur = _currentStatus;
    if (cur == null || !_isViewingMine) return;
    final id = (cur['id'] ?? cur['statusId'] ?? '').toString();
    if (id.isEmpty) return;

    _pauseStory();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Status?'),
        content: const Text('This status update will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFB91C1C)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) {
      _resumeStory();
      return;
    }

    try {
      await _dio().delete('status/$id');
      _progressCtrl.stop();
      await _disposeVideo();
      if (!mounted) return;
      setState(() {
        _activeStoryList = [];
        _activeStoryIndex = 0;
      });
      _showSnack('Status deleted');
      await _loadStatuses();
    } on DioException catch (e) {
      final data = e.response?.data;
      final msg = (data is Map && data['message'] != null)
          ? data['message'].toString()
          : (e.message ?? 'Failed to delete status');
      _showSnack(msg, isError: true);
    } catch (e) {
      _showSnack('Failed to delete status: $e', isError: true);
    }
  }

  void _showViewersSheet(Map<String, dynamic> status) {
    _pauseStory();
    final rawViewers = status['viewers'];
    final viewers = rawViewers is List
        ? rawViewers.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];
    final count = status['viewsCount'] ?? status['viewCount'] ?? viewers.length;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Viewed by $count',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (viewers.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No viewer details available yet.',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: viewers.length,
                    itemBuilder: (_, i) {
                      final v = viewers[i];
                      final name = (v['userName'] ?? v['name'] ?? 'Viewer').toString();
                      final time = _formatTime(v['viewedAt'] ?? v['createdAt']);
                      return ListTile(
                        dense: true,
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFEDE9FE),
                          child: Icon(Icons.person, color: Color(0xFF5B4CE6), size: 18),
                        ),
                        title: Text(name),
                        subtitle: time.isNotEmpty ? Text(time) : null,
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {
      if (mounted && _activeStoryList.isNotEmpty) {
        _resumeStory();
      }
    });
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    final cur = _currentStatus;
    if (text.isEmpty || cur == null || _isViewingMine || _sendingReply) return;
    final id = (cur['id'] ?? cur['statusId'] ?? '').toString();
    if (id.isEmpty) return;

    setState(() => _sendingReply = true);
    try {
      await _dio().post('status/$id/reply', data: {'comment': text});
      _replyCtrl.clear();
      _replyFocus.unfocus();
      if (!mounted) return;
      setState(() => _sendingReply = false);
      _showSnack('Reply sent');
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _sendingReply = false);
      final data = e.response?.data;
      final msg = (data is Map && data['message'] != null)
          ? data['message'].toString()
          : (e.message ?? 'Failed to send reply');
      _showSnack(msg, isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingReply = false);
      _showSnack('Failed to send reply: $e', isError: true);
    }
  }

  @override
  void dispose() {
    _statusSocketSub?.cancel();
    _progressCtrl.dispose();
    _replyFocus.dispose();
    _disposeVideo();
    _replyCtrl.dispose();
    super.dispose();
  }

  Widget _avatarCircle(String url, String name, {double radius = 21}) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFEDE9FE),
      child: url.isNotEmpty
          ? ClipOval(
              child: Image.network(
                url,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  initial,
                  style: const TextStyle(
                    color: Color(0xFF5B4CE6),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
          : Text(
              initial,
              style: const TextStyle(
                color: Color(0xFF5B4CE6),
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }

  Widget _buildListPanel({required bool isMobile}) {
    return Container(
      width: isMobile ? double.infinity : 350,
      decoration: BoxDecoration(
        color: WebTheme.card(context),
        border: isMobile
            ? null
            : Border(right: BorderSide(color: WebTheme.border(context))),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Status',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  icon: const Icon(Icons.refresh_rounded, color: Color(0xFF6B7280)),
                  onPressed: _loading ? null : () => _loadStatuses(),
                ),
                IconButton(
                  tooltip: 'New text status',
                  icon: const Icon(Icons.edit_rounded, color: Color(0xFF5B4CE6)),
                  onPressed: _posting ? null : _createTextStatus,
                ),
                IconButton(
                  tooltip: 'Upload photo status',
                  icon: const Icon(Icons.add_photo_alternate_rounded,
                      color: Color(0xFF5B4CE6)),
                  onPressed: _posting
                      ? null
                      : () => _uploadMediaStatus(isVideo: false),
                ),
                IconButton(
                  tooltip: 'Upload video status',
                  icon: const Icon(Icons.video_call_rounded,
                      color: Color(0xFF5B4CE6)),
                  onPressed:
                      _posting ? null : () => _uploadMediaStatus(isVideo: true),
                ),
              ],
            ),
          ),
          if (_posting) const LinearProgressIndicator(minHeight: 2),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _loadError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off_rounded,
                                  size: 40, color: Color(0xFFB91C1C)),
                              const SizedBox(height: 10),
                              Text(
                                _loadError!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Color(0xFFB91C1C)),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: () => _loadStatuses(),
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadStatuses,
                        child: ListView(
                          children: [
                            const Padding(
                              padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
                              child: Text(
                                'MY STATUS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                            if (_myStatuses.isEmpty)
                              ListTile(
                                onTap: _createTextStatus,
                                leading: const CircleAvatar(
                                  radius: 21,
                                  backgroundColor: Color(0xFFEDE9FE),
                                  child: Icon(Icons.add_rounded, color: Color(0xFF5B4CE6)),
                                ),
                                title: const Text('My Status', style: TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: const Text('Tap to add text, photo, or video status'),
                              )
                            else
                              ListTile(
                                onTap: () => _openMyStatuses(0),
                                selected: _isViewingMine && _activeStoryList.isNotEmpty,
                                selectedTileColor: WebTheme.elevated(context),
                                leading: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF5B4CE6),
                                      width: 2,
                                    ),
                                  ),
                                  child: const CircleAvatar(
                                    radius: 19,
                                    backgroundColor: Color(0xFF5B4CE6),
                                    child: Icon(Icons.person, color: Colors.white),
                                  ),
                                ),
                                title: const Text('My Status', style: TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(
                                  '${_myStatuses.length} ${_myStatuses.length == 1 ? 'update' : 'updates'} · ${_formatTime(_myStatuses.last['createdAt'])}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  tooltip: 'Add status',
                                  icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF5B4CE6)),
                                  onPressed: _createTextStatus,
                                ),
                              ),
                            const Padding(
                              padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
                              child: Text(
                                'RECENT UPDATES',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                            if (_feedGroups.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'No recent status updates from your contacts',
                                  style: TextStyle(color: Colors.black54),
                                ),
                              )
                            else
                              ..._feedGroups.map((g) {
                                final name = (g['name'] ?? 'User').toString();
                                final allViewed = g['isAllViewed'] == true;
                                final avatarUrl = (g['profilePic'] ?? '').toString();
                                final timeStr = _formatTime(g['latestTimestamp']);
                                final isSelected = !_isViewingMine &&
                                    _activeStoryList.isNotEmpty &&
                                    _activeOwnerName == name;
                                return ListTile(
                                  onTap: () => _openFeedGroup(g),
                                  selected: isSelected,
                                  selectedTileColor: WebTheme.elevated(context),
                                  leading: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: allViewed
                                            ? Colors.grey.shade400
                                            : const Color(0xFF25D366),
                                        width: 2.2,
                                      ),
                                    ),
                                    child: _avatarCircle(avatarUrl, name, radius: 19),
                                  ),
                                  title: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    timeStr.isNotEmpty
                                        ? timeStr
                                        : '${(g['statuses'] as List).length} updates',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewerPanel({required bool isMobile}) {
    final cur = _currentStatus;
    if (cur == null) {
      return Container(
        color: WebTheme.scaffold(context),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.motion_photos_on_outlined, size: 54, color: WebTheme.textSecondary(context)),
              const SizedBox(height: 12),
              Text(
                'Click a contact to view their status updates',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: WebTheme.textPrimary(context)),
              ),
              SizedBox(height: 4),
              Text(
                'Status updates disappear after 24 hours',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF9CA3AF)),
              ),
            ],
          ),
        ),
      );
    }

    final mediaUrl = _resolveMediaUrl((cur['mediaUrl'] ?? cur['url'] ?? '').toString());
    final caption = (cur['content'] ?? cur['caption'] ?? '').toString().trim();
    final isVideo = _isVideoStatus(cur);
    final bgColor = _parseHexColor(cur['backgroundColor']?.toString());
    final views = cur['viewsCount'] ?? cur['viewCount'] ?? 0;
    final createdTime = _formatTime(cur['createdAt']);

    return Container(
      color: const Color(0xFF0F172A),
      child: Column(
        children: [
          // WhatsApp-style top segmented progress bars
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: AnimatedBuilder(
              animation: _progressCtrl,
              builder: (_, __) => Row(
                children: List.generate(_activeStoryList.length, (i) {
                  double val;
                  if (i < _activeStoryIndex) {
                    val = 1.0;
                  } else if (i == _activeStoryIndex) {
                    val = _progressCtrl.value;
                  } else {
                    val = 0.0;
                  }
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: val,
                          minHeight: 3.2,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          // Viewer header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                if (isMobile)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: () async {
                      _progressCtrl.stop();
                      await _disposeVideo();
                      if (mounted) {
                        setState(() {
                          _activeStoryList = [];
                          _activeStoryIndex = 0;
                        });
                      }
                    },
                  ),
                _avatarCircle(_activeOwnerAvatar, _activeOwnerName, radius: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _activeOwnerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        createdTime.isNotEmpty
                            ? createdTime
                            : '${_activeStoryIndex + 1} of ${_activeStoryList.length}',
                        style: const TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _paused ? 'Play' : 'Pause',
                  icon: Icon(
                    _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    color: Colors.white,
                  ),
                  onPressed: _paused ? _resumeStory : _pauseStory,
                ),
                if (_activeStoryList.length > 1) ...[
                  IconButton(
                    tooltip: 'Previous',
                    icon: const Icon(Icons.chevron_left_rounded, color: Colors.white),
                    onPressed: _activeStoryIndex > 0 ? () => _stepStory(-1) : null,
                  ),
                  IconButton(
                    tooltip: 'Next',
                    icon: const Icon(Icons.chevron_right_rounded, color: Colors.white),
                    onPressed: _activeStoryIndex < _activeStoryList.length - 1
                        ? () => _stepStory(1)
                        : null,
                  ),
                ],
                if (_isViewingMine) ...[
                  TextButton.icon(
                    onPressed: () => _showViewersSheet(cur),
                    icon: const Icon(Icons.visibility_outlined, size: 18, color: Colors.white),
                    label: Text('$views', style: const TextStyle(color: Colors.white)),
                  ),
                  IconButton(
                    tooltip: 'Delete status',
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                    onPressed: _deleteCurrentStatus,
                  ),
                ],
              ],
            ),
          ),
          // Story canvas with left/right tap navigation
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPressStart: (_) => _pauseStory(),
              onLongPressEnd: (_) => _resumeStory(),
              onTapUp: (details) {
                final w = MediaQuery.of(context).size.width;
                if (details.globalPosition.dx < w * 0.42 && _activeStoryIndex > 0) {
                  _stepStory(-1);
                } else if (_activeStoryIndex < _activeStoryList.length - 1) {
                  _stepStory(1);
                }
              },
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 460, maxHeight: 540),
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: mediaUrl.isNotEmpty ? const Color(0xFF131129) : bgColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (mediaUrl.isNotEmpty)
                          Expanded(
                            child: isVideo
                                ? (_videoInitializing
                                    ? const Center(
                                        child: CircularProgressIndicator(color: Colors.white),
                                      )
                                    : (_videoCtrl != null && _videoCtrl!.value.isInitialized
                                        ? GestureDetector(
                                            onTap: () {
                                              if (_videoCtrl!.value.isPlaying) {
                                                _pauseStory();
                                              } else {
                                                _resumeStory();
                                              }
                                            },
                                            child: AspectRatio(
                                              aspectRatio: _videoCtrl!.value.aspectRatio,
                                              child: VideoPlayer(_videoCtrl!),
                                            ),
                                          )
                                        : const Center(
                                            child: Text(
                                              'Unable to play video on this browser',
                                              style: TextStyle(color: Colors.white70),
                                            ),
                                          )))
                                : Image.network(
                                    mediaUrl,
                                    fit: BoxFit.contain,
                                    loadingBuilder: (_, child, progress) =>
                                        progress == null
                                            ? child
                                            : const Center(
                                                child: CircularProgressIndicator(
                                                    color: Colors.white),
                                              ),
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.broken_image,
                                      color: Colors.white54,
                                      size: 48,
                                    ),
                                  ),
                          ),
                        if (caption.isNotEmpty) ...[
                          if (mediaUrl.isNotEmpty) const SizedBox(height: 12),
                          Text(
                            caption,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: mediaUrl.isNotEmpty ? 15 : 22,
                              fontWeight:
                                  mediaUrl.isNotEmpty ? FontWeight.w500 : FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Reply bar for contact statuses
          if (!_isViewingMine)
            Container(
              padding: const EdgeInsets.all(12),
              color: const Color(0xFF1E293B),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyCtrl,
                      focusNode: _replyFocus,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Reply to status...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: const Color(0xFF0F172A),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _sendReply(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _sendingReply ? null : _sendReply,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B4CE6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    child: _sendingReply
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Reply'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    if (isMobile) {
      return _currentStatus == null
          ? _buildListPanel(isMobile: true)
          : _buildViewerPanel(isMobile: true);
    }
    return Row(
      children: [
        _buildListPanel(isMobile: false),
        Expanded(child: _buildViewerPanel(isMobile: false)),
      ],
    );
  }
}

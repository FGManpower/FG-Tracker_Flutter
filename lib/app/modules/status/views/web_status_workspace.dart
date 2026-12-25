import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';

class WebStatusWorkspace extends StatefulWidget {
  const WebStatusWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebStatusWorkspace> createState() => _WebStatusWorkspaceState();
}

class _WebStatusWorkspaceState extends State<WebStatusWorkspace> {
  bool _loading = true;
  List<Map<String, dynamic>> _myStatuses = [];
  List<Map<String, dynamic>> _feedUsers = [];
  Map<String, dynamic>? _selectedStatus;
  final TextEditingController _replyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStatuses();
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadStatuses() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _dio().get('status/my-status'),
        _dio().get('status/feed'),
      ]);

      final myRaw = results[0].data;
      final feedRaw = results[1].data;

      List<Map<String, dynamic>> parseList(dynamic raw, List<String> keys) {
        if (raw is List) {
          return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
        if (raw is Map) {
          for (final k in keys) {
            if (raw[k] is List) {
              return (raw[k] as List)
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList();
            }
          }
          if (raw['data'] is Map) {
            final nested = raw['data'] as Map;
            for (final k in keys) {
              if (nested[k] is List) {
                return (nested[k] as List)
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList();
              }
            }
          }
        }
        return [];
      }

      if (mounted) {
        setState(() {
          _myStatuses = parseList(myRaw, ['statuses', 'data', 'items']);
          _feedUsers = parseList(feedRaw, ['feed', 'statuses', 'data', 'users']);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createTextStatus() async {
    final textCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Text Status'),
        content: TextField(
          controller: textCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Share a 24-hour update...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = textCtrl.text.trim();
              if (text.isEmpty) return;
              await _dio().post('status/create', data: {
                'type': 'text',
                'content': text,
                'backgroundColor': '#7B61FF',
              });
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
    if (created == true) {
      await _loadStatuses();
    }
  }

  Future<void> _uploadImageStatus() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final formData = FormData.fromMap({
      'type': 'image',
      'media': MultipartFile.fromBytes(bytes, filename: file.name),
    });

    await _dio().post('status/create', data: formData);
    await _loadStatuses();
  }

  Future<void> _openStatus(Map<String, dynamic> status) async {
    setState(() => _selectedStatus = status);
    final id = (status['id'] ?? status['statusId'] ?? '').toString();
    if (id.isNotEmpty) {
      try {
        await _dio().post('status/$id/view');
      } catch (_) {}
    }
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty || _selectedStatus == null) return;
    final id = (_selectedStatus!['id'] ?? _selectedStatus!['statusId'] ?? '').toString();
    if (id.isEmpty) return;
    try {
      await _dio().post('status/$id/reply', data: {'message': text});
      _replyCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reply sent to private chat')),
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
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
                        'Status Updates',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Post text status',
                      icon: const Icon(Icons.edit_rounded, color: Color(0xFF7B61FF)),
                      onPressed: _createTextStatus,
                    ),
                    IconButton(
                      tooltip: 'Upload image status',
                      icon: const Icon(Icons.add_photo_alternate_rounded, color: Color(0xFF7B61FF)),
                      onPressed: _uploadImageStatus,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        children: [
                          if (_myStatuses.isNotEmpty) ...[
                            const Padding(
                              padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
                              child: Text(
                                'MY STATUS',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black54),
                              ),
                            ),
                            ..._myStatuses.map((s) => ListTile(
                                  onTap: () => _openStatus(s),
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFF7B61FF),
                                    child: Icon(Icons.person, color: Colors.white),
                                  ),
                                  title: Text((s['content'] ?? 'My Status').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  subtitle: Text((s['type'] ?? 'status').toString()),
                                )),
                          ],
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
                            child: Text(
                              'RECENT UPDATES',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black54),
                            ),
                          ),
                          if (_feedUsers.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No recent status updates', style: TextStyle(color: Colors.black54)),
                            )
                          else
                            ..._feedUsers.map((u) => ListTile(
                                  onTap: () => _openStatus(u),
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFF3EEFD),
                                    child: Icon(Icons.donut_large_rounded, color: Color(0xFF7B61FF)),
                                  ),
                                  title: Text((u['userName'] ?? u['Name'] ?? u['name'] ?? 'Contact').toString()),
                                  subtitle: Text((u['content'] ?? u['type'] ?? 'Tap to view').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                                )),
                        ],
                      ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _selectedStatus == null
              ? const Center(
                  child: Text(
                    'Select a status update to view or post a 24h update',
                    style: TextStyle(fontSize: 15, color: Colors.black54),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 520),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1A2E),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Center(
                            child: (_selectedStatus!['mediaUrl'] ?? _selectedStatus!['url']) != null
                                ? Image.network(
                                    (_selectedStatus!['mediaUrl'] ?? _selectedStatus!['url']).toString(),
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white54, size: 48),
                                  )
                                : Text(
                                    (_selectedStatus!['content'] ?? _selectedStatus!['caption'] ?? 'Status').toString(),
                                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
                                    textAlign: TextAlign.center,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.white,
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _replyCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Reply to status (goes to Private Chat)...',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: _sendReply,
                            child: const Text('Reply'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

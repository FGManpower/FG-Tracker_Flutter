import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/config/responsive_layout.dart';
import 'package:fgtracker/app/config/web_l10n.dart';
import 'package:fgtracker/app/config/web_theme.dart';
import 'package:fgtracker/app/modules/Group/Views/web_qr_image_decoder.dart';

/// Camera-free Join Group workspace for Flutter Web:
/// 1. Upload a QR image from gallery/computer (decoded via jsQR + HTML5 Canvas)
/// 2. Enter a group invite code manually
class WebScannerWorkspace extends StatefulWidget {
  const WebScannerWorkspace({
    super.key,
    required this.webToken,
    this.onGroupJoined,
  });

  final String webToken;
  final VoidCallback? onGroupJoined;

  @override
  State<WebScannerWorkspace> createState() => _WebScannerWorkspaceState();
}

class _WebScannerWorkspaceState extends State<WebScannerWorkspace> {
  final TextEditingController _manualCodeCtrl = TextEditingController();

  bool _isDecoding = false;
  bool _isJoining = false;
  Uint8List? _previewBytes;
  String? _statusMessage;
  bool _statusIsError = false;
  String? _joinedGroupName;

  @override
  void dispose() {
    _manualCodeCtrl.dispose();
    super.dispose();
  }

  String? _extractGroupCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final v = (decoded['groupCode'] ??
                  decoded['inviteCode'] ??
                  decoded['group_code'] ??
                  decoded['code'] ??
                  '')
              .toString()
              .trim();
          if (v.isNotEmpty) return v;
        }
      } catch (_) {
        return null;
      }
      return null;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri != null && (uri.hasScheme || trimmed.contains('://'))) {
      final q = uri.queryParameters['groupCode'] ??
          uri.queryParameters['inviteCode'] ??
          uri.queryParameters['code'] ??
          uri.queryParameters['group_code'];
      if (q != null && q.trim().isNotEmpty) return q.trim();

      final segs = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
      if (segs.length >= 2 &&
          (segs[segs.length - 2].toLowerCase().contains('group') ||
              segs[segs.length - 2].toLowerCase() == 'join')) {
        return segs.last.trim();
      }
      return null;
    }

    if (RegExp(r'^[A-Za-z0-9_-]{4,128}$').hasMatch(trimmed)) {
      return trimmed;
    }
    return null;
  }

  Future<void> _pickAndDecodeQrImage() async {
    if (_isDecoding || _isJoining) return;
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _previewBytes = bytes;
        _isDecoding = true;
        _statusMessage = null;
        _statusIsError = false;
        _joinedGroupName = null;
      });

      final mime = file.mimeType ??
          (file.name.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg');
      final decoded = await decodeQrFromImageBytes(bytes, mimeType: mime);
      if (!mounted) return;

      if (decoded == null || decoded.trim().isEmpty) {
        setState(() {
          _isDecoding = false;
          _statusIsError = true;
          _statusMessage = WebL10n.tr(context, 'no_qr_in_image');
        });
        return;
      }

      final code = _extractGroupCode(decoded);
      if (code == null || code.isEmpty) {
        setState(() {
          _isDecoding = false;
          _statusIsError = true;
          _statusMessage = WebL10n.tr(context, 'wrong_qr');
        });
        return;
      }

      setState(() {
        _isDecoding = false;
        _manualCodeCtrl.text = code;
      });
      await _joinWithCode(code);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDecoding = false;
        _statusIsError = true;
        _statusMessage = WebL10n.tr(context, 'no_qr_in_image');
      });
    }
  }

  String _mapJoinError(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.response == null) {
      return WebL10n.tr(context, 'network_error');
    }

    final statusCode = e.response?.statusCode ?? 0;
    final body = e.response?.data;
    final serverMsg = (body is Map ? (body['message'] ?? '') : '').toString();
    final lower = serverMsg.toLowerCase();

    if (lower.contains('already') || statusCode == 409) {
      return WebL10n.tr(context, 'already_member');
    }
    if (lower.contains('location') ||
        lower.contains('latitude') ||
        lower.contains('longitude')) {
      return WebL10n.tr(context, 'location_required');
    }
    if (statusCode == 404 ||
        lower.contains('invalid') ||
        lower.contains('expired') ||
        lower.contains('not found')) {
      return WebL10n.tr(context, 'invalid_expired_code');
    }
    return serverMsg.isNotEmpty
        ? serverMsg
        : WebL10n.tr(context, 'invalid_expired_code');
  }

  Future<void> _joinWithCode(String code) async {
    final cleanCode = code.trim();
    if (cleanCode.isEmpty) {
      setState(() {
        _statusIsError = true;
        _statusMessage = WebL10n.tr(context, 'enter_code_prompt');
      });
      return;
    }

    setState(() {
      _isJoining = true;
      _statusMessage = null;
      _statusIsError = false;
      _joinedGroupName = null;
    });

    try {
      final dio = ConstRes().sendRequest;
      dio.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
      final res = await dio.post('joinGroup', data: {'groupCode': cleanCode});
      final body = res.data;
      if (body is Map && body['status'] == false) {
        final msg = (body['message'] ?? '').toString();
        final lower = msg.toLowerCase();
        String friendly = msg;
        if (lower.contains('already')) {
          friendly = WebL10n.tr(context, 'already_member');
        } else if (lower.contains('location')) {
          friendly = WebL10n.tr(context, 'location_required');
        } else if (lower.contains('invalid') ||
            lower.contains('expired') ||
            lower.contains('not found')) {
          friendly = WebL10n.tr(context, 'invalid_expired_code');
        }
        if (!mounted) return;
        setState(() {
          _isJoining = false;
          _statusIsError = true;
          _statusMessage = friendly.isNotEmpty
              ? friendly
              : WebL10n.tr(context, 'invalid_expired_code');
        });
        return;
      }

      String groupName = '';
      if (body is Map && body['data'] is Map) {
        final data = body['data'] as Map;
        groupName = (data['groupName'] ??
                data['group_name'] ??
                data['name'] ??
                '')
            .toString()
            .trim();
      }

      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _statusIsError = false;
        _joinedGroupName = groupName.isNotEmpty ? groupName : null;
        _statusMessage = groupName.isNotEmpty
            ? '"$groupName" — ${WebL10n.tr(context, 'join_success')}'
            : WebL10n.tr(context, 'join_success');
      });
      widget.onGroupJoined?.call();
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _statusIsError = true;
        _statusMessage = _mapJoinError(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _statusIsError = true;
        _statusMessage = WebL10n.tr(context, 'network_error');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = !ResponsiveLayout.isLargeScreen(context);
    final textPrimary = WebTheme.textPrimary(context);
    final textSecondary = WebTheme.textSecondary(context);

    return Scaffold(
      backgroundColor: WebTheme.scaffold(context),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 16 : 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  WebL10n.tr(context, 'join_group'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  WebL10n.tr(context, 'upload_qr_hint'),
                  style: TextStyle(fontSize: 13.5, color: textSecondary),
                ),
                const SizedBox(height: 20),
                // Option A: Upload QR image from gallery/computer
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WebTheme.card(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: WebTheme.border(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: WebTheme.primary,
                            child: Icon(
                              Icons.qr_code_2_rounded,
                              color: Color(0xFFF2F0FF),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              WebL10n.tr(context, 'upload_qr_image'),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_previewBytes != null) ...[
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: WebTheme.border(context)),
                            ),
                            child: Image.memory(
                              _previewBytes!,
                              height: 160,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      ElevatedButton.icon(
                        onPressed: (_isDecoding || _isJoining)
                            ? null
                            : _pickAndDecodeQrImage,
                        icon: _isDecoding
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFF2F0FF),
                                ),
                              )
                            : const Icon(Icons.upload_file_rounded, size: 18),
                        label: Text(
                          _isDecoding
                              ? WebL10n.tr(context, 'decoding_qr')
                              : WebL10n.tr(context, 'choose_qr_image'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: WebTheme.primary,
                          foregroundColor: const Color(0xFFF2F0FF),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                // Option B: Manual Group Code
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WebTheme.card(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: WebTheme.border(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        WebL10n.tr(context, 'or_enter_code'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _manualCodeCtrl,
                              decoration: InputDecoration(
                                hintText: WebL10n.tr(context, 'group_code_hint'),
                                isDense: true,
                              ),
                              onSubmitted: (val) => _joinWithCode(val),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: (_isJoining || _isDecoding)
                                ? null
                                : () => _joinWithCode(_manualCodeCtrl.text),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: WebTheme.primary,
                              foregroundColor: const Color(0xFFF2F0FF),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isJoining
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFFF2F0FF),
                                    ),
                                  )
                                : Text(WebL10n.tr(context, 'join_group')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _statusIsError
                          ? const Color(0xFF45121B)
                          : const Color(0xFF0F3B28),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _statusIsError
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFF6EE7B7),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _statusIsError
                              ? Icons.error_outline_rounded
                              : Icons.check_circle_outline_rounded,
                          color: _statusIsError
                              ? const Color(0xFFFCA5A5)
                              : const Color(0xFF6EE7B7),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_joinedGroupName != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    _joinedGroupName!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFF2F0FF),
                                    ),
                                  ),
                                ),
                              Text(
                                _statusMessage!,
                                style: const TextStyle(
                                  color: Color(0xFFF2F0FF),
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_statusIsError && _manualCodeCtrl.text.trim().isNotEmpty)
                          TextButton(
                            onPressed: _isJoining
                                ? null
                                : () => _joinWithCode(_manualCodeCtrl.text),
                            child: Text(
                              WebL10n.tr(context, 'retry'),
                              style: const TextStyle(color: Color(0xFFFCA5A5)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

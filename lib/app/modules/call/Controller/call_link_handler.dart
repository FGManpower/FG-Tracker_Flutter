import 'dart:async';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/calling_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

/// End-to-end WhatsApp-style Call Link creation, preview, sharing and joining.
class CallLinkHandler {
  CallLinkHandler._();

  static String get _publicLinkPrefix =>
      '${ConstRes.DeepLink_Url.replaceFirst(RegExp(r'/+$'), '')}/call/';

  static String buildShareUrl(String linkToken) {
    final clean = linkToken.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    return '$_publicLinkPrefix$clean';
  }

  /// Extracts a call link token from `https://fgtracker.in/call/<token>`,
  /// `fgtracker://call/<token>`, or query `?linkToken=<token>`.
  static String? extractLinkToken(Uri? uri) {
    if (uri == null) return null;
    final queryToken = uri.queryParameters['linkToken'] ??
        uri.queryParameters['callLink'] ??
        uri.queryParameters['token'];
    if (queryToken != null && queryToken.trim().isNotEmpty) {
      return queryToken.trim();
    }
    final segs = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (uri.scheme == 'fgtracker' && uri.host == 'call' && segs.isNotEmpty) {
      return segs.first.trim();
    }
    final int callIdx = segs.indexOf('call');
    if (callIdx >= 0 && callIdx + 1 < segs.length) {
      return segs[callIdx + 1].trim();
    }
    return null;
  }

  static Future<void> createAndPresentSheet(
    BuildContext context, {
    bool isVideo = false,
  }) async {
    bool videoSelected = isVideo;
    bool busy = true;
    String? linkToken;
    String? errorMsg;

    Future<void> generate(StateSetter setState) async {
      setState(() {
        busy = true;
        errorMsg = null;
      });
      final resp = await CallRepo.createCallLink(isVideo: videoSelected);
      if (resp['status'] == true && resp['data'] is Map) {
        final data = Map<String, dynamic>.from(resp['data'] as Map);
        setState(() {
          linkToken = data['linkToken']?.toString();
          busy = false;
        });
      } else {
        setState(() {
          errorMsg = resp['message']?.toString() ?? 'Could not create call link';
          busy = false;
        });
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetCtx) {
        bool started = false;
        bool copied = false;
        Timer? copyResetTimer;

        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            if (!started) {
              started = true;
              Future<void>.microtask(() => generate(setSheetState));
            }
            final String? url =
                linkToken != null ? buildShareUrl(linkToken!) : null;
            return SafeArea(
              child: Padding(
                key: const ValueKey<String>('create_call_link_sheet'),
                padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 18.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDAD6EB),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Create call link',
                                style: TextStyle(
                                  color: const Color(0xFF1E1B39),
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 3.h),
                              Text(
                                'Anyone with the link can join this call',
                                style: TextStyle(
                                  color: const Color(0xFF6B6880),
                                  fontSize: 12.5.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            copyResetTimer?.cancel();
                            Navigator.of(sheetCtx).pop();
                          },
                          child: Container(
                            width: 32.w,
                            height: 32.w,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF4F1FA),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18.sp,
                              color: const Color(0xFF1E1B39),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    Container(
                      padding: EdgeInsets.all(3.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F1FA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFECE9F4)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _CallLinkTypeSegment(
                              label: 'Voice',
                              icon: Icons.call_rounded,
                              selected: !videoSelected,
                              onTap: () {
                                if (!videoSelected) return;
                                videoSelected = false;
                                copied = false;
                                generate(setSheetState);
                              },
                            ),
                          ),
                          Expanded(
                            child: _CallLinkTypeSegment(
                              label: 'Video',
                              icon: Icons.videocam_rounded,
                              selected: videoSelected,
                              onTap: () {
                                if (videoSelected) return;
                                videoSelected = true;
                                copied = false;
                                generate(setSheetState);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16.h),
                    if (busy)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(
                            color: Color(0xFF4A2EEA),
                          ),
                        ),
                      )
                    else if (errorMsg != null)
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEECEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFB42318)),
                        ),
                        child: Text(
                          errorMsg!,
                          style: TextStyle(
                            color: const Color(0xFFB42318),
                            fontSize: 12.5.sp,
                          ),
                        ),
                      )
                    else if (url != null) ...[
                      CustomPaint(
                        painter: _DashedRRectPainter(
                          color: const Color(0xFF4A2EEA).withValues(alpha: 0.45),
                          radius: 14,
                        ),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 12.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FF).withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: SelectableText(
                                  url,
                                  style: TextStyle(
                                    color: const Color(0xFF1E1B39),
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              GestureDetector(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: url));
                                  copyResetTimer?.cancel();
                                  setSheetState(() => copied = true);
                                  copyResetTimer = Timer(
                                    const Duration(seconds: 2),
                                    () {
                                      if (sheetCtx.mounted) {
                                        setSheetState(() => copied = false);
                                      }
                                    },
                                  );
                                  _showCopiedFeedback(context);
                                },
                                child: Icon(
                                  copied
                                      ? Icons.check_circle_rounded
                                      : Icons.copy_rounded,
                                  size: 20.sp,
                                  color: copied
                                      ? const Color(0xFF0F7B4A)
                                      : const Color(0xFF4A2EEA),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: url));
                                copyResetTimer?.cancel();
                                setSheetState(() => copied = true);
                                copyResetTimer = Timer(
                                  const Duration(seconds: 2),
                                  () {
                                    if (sheetCtx.mounted) {
                                      setSheetState(() => copied = false);
                                    }
                                  },
                                );
                                _showCopiedFeedback(context);
                              },
                              child: Container(
                                height: 46.h,
                                decoration: BoxDecoration(
                                  color: copied
                                      ? const Color(0xFFE3F4EB)
                                      : const Color(0xFFF4F1FA),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: copied
                                        ? const Color(0xFF0F7B4A)
                                            .withValues(alpha: 0.3)
                                        : const Color(0xFFECE9F4),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      copied
                                          ? Icons.check_rounded
                                          : Icons.copy_rounded,
                                      size: 17.sp,
                                      color: copied
                                          ? const Color(0xFF0F7B4A)
                                          : const Color(0xFF1E1B39),
                                    ),
                                    SizedBox(width: 6.w),
                                    Text(
                                      copied ? 'Copied' : 'Copy link',
                                      style: TextStyle(
                                        color: copied
                                            ? const Color(0xFF0F7B4A)
                                            : const Color(0xFF1E1B39),
                                        fontSize: 13.5.sp,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Builder(
                              builder: (btnCtx) => InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  final box =
                                      btnCtx.findRenderObject() as RenderBox?;
                                  final Rect? origin = box != null && box.hasSize
                                      ? (box.localToGlobal(Offset.zero) &
                                          box.size)
                                      : null;
                                  SharePlus.instance.share(
                                    ShareParams(
                                      text: url,
                                      subject: 'Join FG Tracker Call',
                                      sharePositionOrigin: origin,
                                    ),
                                  );
                                },
                                child: Container(
                                  height: 46.h,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF5B3DF5),
                                        Color(0xFF3F25D8),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  alignment: Alignment.center,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.share_rounded,
                                        size: 17.sp,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 6.w),
                                      Text(
                                        'Share link',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.5.sp,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10.h),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          copyResetTimer?.cancel();
                          final tok = linkToken!;
                          Navigator.of(sheetCtx).pop();
                          joinCallLink(tok);
                        },
                        child: Container(
                          height: 46.h,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F4EB),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                videoSelected
                                    ? Icons.videocam_rounded
                                    : Icons.call_rounded,
                                size: 18.sp,
                                color: const Color(0xFF0F7B4A),
                              ),
                              SizedBox(width: 6.w),
                              Text(
                                'Join call now',
                                style: TextStyle(
                                  color: const Color(0xFF0F7B4A),
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Center(
                        child: TextButton(
                          onPressed: () async {
                            final confirmed =
                                await _confirmDeactivateLink(sheetCtx);
                            if (confirmed != true) return;
                            final tok = linkToken!;
                            final resp = await CallRepo.deactivateCallLink(tok);
                            if (resp['status'] == true) {
                              Utils().fluttertoast('Call link deactivated');
                              if (sheetCtx.mounted) {
                                copyResetTimer?.cancel();
                                Navigator.of(sheetCtx).pop();
                              }
                            } else {
                              Utils().fluttertoast(
                                resp['message']?.toString() ??
                                    'Could not deactivate link',
                              );
                            }
                          },
                          child: Text(
                            'Deactivate link',
                            style: TextStyle(
                              color: const Color(0xFFB42318),
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static Future<void> openCallLink(String linkToken) async {
    final clean = linkToken.trim();
    if (clean.isEmpty) return;

    final details = await CallRepo.getCallLinkDetails(clean);
    if (details['status'] != true || details['data'] is! Map) {
      final msg = details['message']?.toString() ?? 'Call link not found or invalid';
      final BuildContext? ctx = Get.context;
      if (ctx != null) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        await showModalBottomSheet<void>(
          context: ctx,
          backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (sheetCtx) => SafeArea(
            child: Padding(
              padding: EdgeInsets.all(20.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Call Link Unavailable',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    msg,
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4818F0),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        Utils().fluttertoast(msg);
      }
      return;
    }

    final data = Map<String, dynamic>.from(details['data'] as Map);
    final bool isInactive = data['isExpired'] == true || data['status'] == 'ended';
    if (isInactive) {
      final BuildContext? ctx = Get.context;
      if (ctx == null) {
        Utils().fluttertoast('This call link has expired or ended');
        return;
      }
      final theme = Theme.of(ctx);
      final isDark = theme.brightness == Brightness.dark;
      await showModalBottomSheet<void>(
        context: ctx,
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (BuildContext sheetCtx) => SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Call Link Ended',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  'This call link has expired or ended. Create a new link to start a call.',
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 13.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4818F0),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                  ),
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    createAndPresentSheet(ctx, isVideo: data['isVideo'] == true);
                  },
                  icon: const Icon(Icons.add_link_rounded),
                  label: const Text('Create New Call Link'),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    final callerName =
        (data['caller'] is Map ? data['caller']['name'] : null)?.toString() ??
            'FG Tracker User';
    final bool isVideo = data['isVideo'] == true;

    final BuildContext? ctx = Get.context;
    if (ctx == null) {
      await joinCallLink(clean);
      return;
    }

    final theme = Theme.of(ctx);
    final isDark = theme.brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetCtx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isVideo ? 'Video Call Link' : 'Audio Call Link',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Hosted by $callerName',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13.sp,
                ),
              ),
              SizedBox(height: 16.h),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF22C55E),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                ),
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  joinCallLink(clean);
                },
                icon: Icon(isVideo ? Icons.videocam : Icons.call),
                label: Text(appL10n.call_joinCallLinkAction),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> joinCallLink(String linkToken) async {
    final cleanToken = linkToken.trim();
    if (cleanToken.isEmpty) {
      Utils().fluttertoast('Invalid call link');
      return;
    }
    final resp = await CallRepo.joinCallLink(cleanToken);
    if (resp['status'] != true || resp['data'] is! Map) {
      Utils().fluttertoast(
        resp['message']?.toString() ?? 'Could not join call link',
      );
      return;
    }
    final data = Map<String, dynamic>.from(resp['data'] as Map);
    final dynamic rawCallerId = (data['caller'] is Map
            ? (data['caller']['id'] ?? data['caller']['userId'])
            : null) ??
        data['callerId'] ??
        data['createdBy'];
    if ((Get.isRegistered<CallingController>() &&
            Get.find<CallingController>().isCallLive) ||
        (Get.isRegistered<GroupCallingController>() &&
            Get.find<GroupCallingController>().isCallLive)) {
      Utils().fluttertoast(
        'Please end your current call before joining a call link',
      );
      return;
    }
    Get.toNamed(
      Routes.groupCallingScreen,
      arguments: <String, dynamic>{
        'callId': data['callId']?.toString() ?? '',
        'groupId': 'link_$cleanToken',
        'linkToken': data['linkToken']?.toString() ?? cleanToken,
        if (rawCallerId != null && rawCallerId.toString().isNotEmpty)
          'callerId': rawCallerId.toString(),
        'groupName':
            (data['caller'] is Map ? data['caller']['name'] : null)?.toString() ??
                'Call Link',
        'isVideo': data['isVideo'] == true,
        'callType': 'link',
        'isCallLink': true,
        'livekitRoom': data['livekitRoom'],
        'livekitWsUrl': data['livekitWsUrl'],
        'livekitToken': data['livekitToken'],
      },
    );
  }

  static void _showCopiedFeedback(BuildContext context) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1E1B39),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
          content: const Row(
            children: [
              Icon(Icons.check_rounded, color: Color(0xFF4ADE80), size: 18),
              SizedBox(width: 8),
              Text(
                'Link copied',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );
    } else {
      Utils().fluttertoast('Link copied');
    }
  }

  static Future<bool?> _confirmDeactivateLink(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Deactivate this link?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF1E1B39),
                  fontSize: 16.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'People with this link will not be able to join. You can create a new link anytime.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF6B6880),
                  fontSize: 13.sp,
                  height: 1.35,
                ),
              ),
              SizedBox(height: 18.h),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(dialogCtx).pop(false),
                      child: Container(
                        height: 42.h,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F1FA),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Keep',
                          style: TextStyle(
                            color: const Color(0xFF1E1B39),
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(dialogCtx).pop(true),
                      child: Container(
                        height: 42.h,
                        decoration: BoxDecoration(
                          color: const Color(0xFFB42318),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Deactivate',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallLinkTypeSegment extends StatelessWidget {
  const _CallLinkTypeSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 36.h,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16.sp,
              color: selected
                  ? const Color(0xFF4A2EEA)
                  : const Color(0xFF6B6880),
            ),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFF4A2EEA)
                    : const Color(0xFF6B6880),
                fontSize: 13.sp,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashWidth = 6.0;
    const dashSpace = 4.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetCtx) {
        bool started = false;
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
                padding: EdgeInsets.all(20.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      appL10n.call_createCallLinkTitle,
                      style: TextStyle(
                        color: const Color(0xFF111827),
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      appL10n.call_createCallLinkSubtitle,
                      style: TextStyle(
                        color: const Color(0xFF6B7280),
                        fontSize: 13.sp,
                      ),
                    ),
                    SizedBox(height: 14.h),
                    SegmentedButton<bool>(
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith<Color>(
                          (states) => states.contains(WidgetState.selected)
                              ? const Color(0xFFEDE9FE)
                              : Colors.white,
                        ),
                        foregroundColor: WidgetStateProperty.resolveWith<Color>(
                          (states) => states.contains(WidgetState.selected)
                              ? const Color(0xFF4818F0)
                              : const Color(0xFF374151),
                        ),
                        side: const WidgetStatePropertyAll<BorderSide>(
                          BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                      ),
                      segments: const [
                        ButtonSegment<bool>(
                          value: false,
                          icon: Icon(Icons.call),
                          label: Text('Voice'),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          icon: Icon(Icons.videocam),
                          label: Text('Video'),
                        ),
                      ],
                      selected: <bool>{videoSelected},
                      onSelectionChanged: (Set<bool> next) {
                        videoSelected = next.first;
                        generate(setSheetState);
                      },
                    ),
                    SizedBox(height: 16.h),
                    if (busy)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (errorMsg != null)
                      Text(
                        errorMsg!,
                        style: TextStyle(color: Colors.red.shade600),
                      )
                    else if (url != null) ...[
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: SelectableText(
                          url,
                          style: const TextStyle(
                            color: Color(0xFF1F2937),
                            fontSize: 13,
                          ),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF4818F0),
                                side: const BorderSide(
                                  color: Color(0xFFD1D5DB),
                                ),
                              ),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: url));
                                Utils().fluttertoast('Call link copied');
                              },
                              icon: const Icon(Icons.copy, size: 18),
                              label: Text(appL10n.call_copyCallLinkAction),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Builder(
                              builder: (btnCtx) => ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF4818F0),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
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
                                icon: const Icon(Icons.share, size: 18),
                                label: Text(appL10n.call_shareCallLinkAction),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF4818F0),
                              ),
                              onPressed: () {
                                final tok = linkToken!;
                                Navigator.of(sheetCtx).pop();
                                joinCallLink(tok);
                              },
                              child: Text(appL10n.call_joinCallLinkAction),
                            ),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: () async {
                                final tok = linkToken!;
                                final resp =
                                    await CallRepo.deactivateCallLink(tok);
                                if (resp['status'] == true) {
                                  Utils().fluttertoast('Call link deactivated');
                                  if (sheetCtx.mounted) {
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
                                'Deactivate',
                                style: TextStyle(color: Colors.red.shade600),
                              ),
                            ),
                          ),
                        ],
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
      Utils().fluttertoast(
        details['message']?.toString() ?? 'Call link not found',
      );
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
      await showModalBottomSheet<void>(
        context: ctx,
        backgroundColor: const Color(0xFF1E1F2B),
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
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  'This call link has expired or ended. Create a new link to start a call.',
                  style: TextStyle(color: Colors.white70, fontSize: 13.sp),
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

    await showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: const Color(0xFF1E1F2B),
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
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Hosted by $callerName',
                style: TextStyle(color: Colors.white70, fontSize: 13.sp),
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
    Get.toNamed(
      Routes.groupCallingScreen,
      arguments: <String, dynamic>{
        'callId': data['callId']?.toString() ?? '',
        'groupId': 'link_$cleanToken',
        'linkToken': data['linkToken']?.toString() ?? cleanToken,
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
}

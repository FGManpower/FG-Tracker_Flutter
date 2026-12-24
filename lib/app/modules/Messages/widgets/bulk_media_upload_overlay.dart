import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../Controller/media_upload_tracker.dart';

/// Wraps a chat media bubble with a WhatsApp-style circular upload progress
/// overlay and retry button when an upload is active or has failed.
class BulkMediaUploadOverlay extends StatelessWidget {
  final String? clientMessageId;
  final Widget child;
  final double borderRadius;

  const BulkMediaUploadOverlay({
    super.key,
    required this.clientMessageId,
    required this.child,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    if (clientMessageId == null || clientMessageId!.isEmpty) {
      return child;
    }

    return Obx(() {
      final state = MediaUploadTracker.instance.stateFor(clientMessageId);
      if (state == null || (!state.isUploading && !state.isFailed)) {
        return child;
      }

      final pct = (state.overallProgress * 100).round().clamp(0, 100);
      final isBulk = state.totalFiles > 1;
      final countLabel = isBulk
          ? '${state.currentFileIndex}/${state.totalFiles}'
          : '$pct%';

      return Stack(
        children: [
          child,
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius.r),
              child: Container(
                color: Colors.black.withValues(alpha: 0.42),
                child: Center(
                  child: state.isFailed
                      ? GestureDetector(
                          onTap: state.onRetry,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 10.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(24.r),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.refresh_rounded,
                                  color: Colors.white,
                                  size: 20.sp,
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  context.l10n.chat_tapToRetry,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 54.w,
                              height: 54.w,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                shape: BoxShape.circle,
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 44.w,
                                    height: 44.w,
                                    child: CircularProgressIndicator(
                                      value: state.overallProgress > 0.02
                                          ? state.overallProgress
                                          : null,
                                      strokeWidth: 3.0,
                                      backgroundColor: Colors.white24,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    countLabel,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isBulk ? 11.5.sp : 11.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isBulk) ...[
                              SizedBox(height: 6.h),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.68),
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                child: Text(
                                  context.l10n.chat_uploadingProgress(
                                    state.currentFileIndex,
                                    state.totalFiles,
                                    pct,
                                  ),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

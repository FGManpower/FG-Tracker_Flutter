import 'package:fgtracker/app/modules/Messages/Controller/VideoController.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'dart:ui';

class VideoPlayerScreen extends GetView<VideoControllerX> {
  const VideoPlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<VideoControllerX>(
      builder: (c) {
        if (!c.videoController.value.isInitialized) {
          return Scaffold(
            backgroundColor: const Color(0xff090909),
            body: SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: 12.h,
                    left: 18.w,
                    child: AppBackButton(onTap: Get.back),
                  ),
                  Center(
                    child: Obx(
                      () => c.hasError.value
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: Colors.white70,
                                  size: 40.sp,
                                ),
                                SizedBox(height: 12.h),
                                Padding(
                                  padding:
                                      EdgeInsets.symmetric(horizontal: 24.w),
                                  child: Text(
                                    c.errorMessage.value.isNotEmpty
                                        ? c.errorMessage.value
                                        : context.l10n.chat_unableToPlayVideo,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 12.h),
                                TextButton.icon(
                                  onPressed: c.retry,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    color: Colors.white,
                                  ),
                                  label: Text(
                                    context.l10n.common_retry,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                TextButton.icon(
                                  onPressed: c.isOpeningExternal.value
                                      ? null
                                      : c.openInExternalPlayer,
                                  icon: c.isOpeningExternal.value
                                      ? SizedBox(
                                          width: 16.w,
                                          height: 16.w,
                                          child:
                                              const CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.open_in_new_rounded,
                                          color: Colors.white,
                                        ),
                                  label: Text(
                                    c.isOpeningExternal.value
                                        ? context.l10n.chat_opening
                                        : context.l10n.chat_openInExternalPlayer,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 35.w,
                                  height: 35.w,
                                  child: const CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                ),
                                if (c.isOptimizing.value) ...[
                                  SizedBox(height: 12.h),
                                  Text(
                                    context.l10n.chat_optimizingVideo,
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13.sp,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            onTap: c.toggleControls,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio: c.videoController.value.aspectRatio,
                    child: VideoPlayer(c.videoController),
                  ),
                ),
                Obx(
                  () => AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: c.showControls.value ? 1 : 0,
                    child: Container(
                      color: Colors.black26,
                    ),
                  ),
                ),
                Obx(
                  () => AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    top: c.showControls.value ? 0 : -120.h,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 110.h,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.8),
                            Colors.black.withValues(alpha: 0.4),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 18.w),
                          child: Row(
                            children: [
                              AppBackButton(onTap: Get.back),
                              const Spacer(),
                              _buildTopButton(
                                icon: Icons.share_outlined,
                                onTap: c.shareVideo,
                                size: 20,
                              ),
                              SizedBox(width: 12.w),
                              _buildTopButton(
                                icon: Icons.download_rounded,
                                onTap: c.downloadVideo,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Obx(
                  () => c.showControls.value
                      ? Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildCenterSeekButton(
                                icon: Icons.replay_10,
                                onTap: c.seekBackward,
                              ),
                              SizedBox(width: 25.w),
                              GestureDetector(
                                onTap: c.togglePlayPause,
                                child: Container(
                                  width: 85.w,
                                  height: 85.w,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.2),
                                    border: Border.all(
                                      color: Colors.white30,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    c.videoController.value.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 50.sp,
                                  ),
                                ),
                              ),
                              SizedBox(width: 25.w),
                              _buildCenterSeekButton(
                                icon: Icons.forward_10,
                                onTap: c.seekForward,
                              ),
                            ],
                          ),
                        )
                      : const SizedBox(),
                ),
                Obx(
                  () => AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    bottom: c.showControls.value ? 0 : -150.h,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(20.w, 40.h, 20.w, 40.h),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.8),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3.h,
                              thumbColor: Colors.white,
                              activeTrackColor: Colors.white,
                              inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
                              thumbShape: RoundSliderThumbShape(
                                enabledThumbRadius: 6.r,
                              ),
                              overlayShape: RoundSliderOverlayShape(
                                overlayRadius: 12.r,
                              ),
                            ),
                            child: Slider(
                              value: c.position.value.inMilliseconds
                                  .toDouble()
                                  .clamp(
                                    0,
                                    c.duration.value.inMilliseconds.toDouble(),
                                  ),
                              min: 0,
                              max: c.duration.value.inMilliseconds <= 0
                                  ? 1
                                  : c.duration.value.inMilliseconds.toDouble(),
                              onChanged: (value) {
                                c.videoController.seekTo(
                                  Duration(milliseconds: value.toInt()),
                                );
                              },
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5.w),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  c.formatDuration(c.position.value),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                                Text(
                                  c.formatDuration(c.duration.value),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopButton({
    required IconData icon,
    required VoidCallback onTap,
    required double size,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(50),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            child: Icon(icon, color: Colors.white, size: size.sp),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterSeekButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 55.w,
        height: 55.w,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 26.sp),
      ),
    );
  }
}

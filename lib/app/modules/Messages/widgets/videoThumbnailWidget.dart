import 'dart:io';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Data/Services/media_availability_service.dart';
import 'missing_media_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

class VideoThumbnailWidget extends StatefulWidget {
  final String videoUrl;
  final String thumbnail;
  final String duration;
  final VoidCallback onTap;
  final bool forceLoad;

  const VideoThumbnailWidget({
    super.key,
    required this.videoUrl,
    required this.thumbnail,
    required this.duration,
    required this.onTap,
    this.forceLoad = false,
  });

  @override
  State<VideoThumbnailWidget> createState() => _VideoThumbnailWidgetState();
}

class _VideoThumbnailWidgetState extends State<VideoThumbnailWidget> {
  bool? _allowLoad;
  Worker? _videoMobileWorker;
  Worker? _videoWifiWorker;

  @override
  void initState() {
    super.initState();
    _resolveVideoLoadPolicy();
    _videoMobileWorker = ever<bool>(
      AppDataSettings.autoDownloadVideosMobile,
      (_) => _resolveVideoLoadPolicy(),
    );
    _videoWifiWorker = ever<bool>(
      AppDataSettings.autoDownloadVideosWifi,
      (_) => _resolveVideoLoadPolicy(),
    );
  }

  @override
  void dispose() {
    _videoMobileWorker?.dispose();
    _videoWifiWorker?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant VideoThumbnailWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _allowLoad = null;
      _resolveVideoLoadPolicy();
    }
  }

  Future<void> _resolveVideoLoadPolicy() async {
    final url = widget.videoUrl;
    if (widget.forceLoad ||
        url.trim().isEmpty ||
        AppDataSettings.isManuallyDownloaded(url)) {
      if (mounted) setState(() => _allowLoad = true);
      MediaAvailabilityService.check(url);
      return;
    }
    final allowed = await AppDataSettings.shouldAutoDownloadVideo();
    if (!mounted) return;
    setState(() => _allowLoad = allowed);
    if (allowed) {
      MediaAvailabilityService.check(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.videoUrl.trim().isEmpty) return _buildMissing();
    if (_allowLoad == false) {
      return _buildTapToDownload();
    }
    if (_allowLoad == null) {
      return Container(
        width: 220.w,
        height: 180.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.r),
          color: Colors.black12,
        ),
      );
    }
    return Obx(() => MediaAvailabilityService.isMissing(widget.videoUrl)
        ? _buildMissing()
        : _buildThumbnail());
  }

  Widget _buildTapToDownload() {
    return GestureDetector(
      onTap: () {
        AppDataSettings.markManuallyDownloaded(widget.videoUrl);
        setState(() => _allowLoad = true);
        MediaAvailabilityService.check(widget.videoUrl);
        widget.onTap();
      },
      child: Container(
        width: 220.w,
        height: 180.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.r),
          color: const Color(0xFFEFEBF9),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFF7B61FF).withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.download_rounded,
                color: const Color(0xFF7B61FF),
                size: 26.sp,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              context.l10n.chat_tapToDownloadVideo,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E1A2E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Same footprint as the thumbnail, so grids don't jump.
  Widget _buildMissing() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: SizedBox(
        width: 220.w,
        height: 180.h,
        child: const MissingMediaTile(type: MissingMediaType.video),
      ),
    );
  }

  Widget _buildThumbnail() {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: 220.w,
        height: 180.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.r),
          color: Colors.black12,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.thumbnail.trim().isNotEmpty &&
                  (widget.thumbnail.startsWith('http://') ||
                      widget.thumbnail.startsWith('https://')))
                CachedNetworkImage(
                  imageUrl: widget.thumbnail,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: Colors.black12),
                  errorWidget: (_, __, ___) => Container(
                    color: Colors.black26,
                    child: const Center(
                      child: Icon(
                        Icons.videocam_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  color: Colors.black12,
                  child: const Center(
                    child: Icon(
                      Icons.videocam_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.center,
                    colors: [
                      Colors.black.withValues(alpha: .75),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 60.w,
                  height: 60.w,
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 40.sp,
                  ),
                ),
              ),
              Positioned(
                right: 8.w,
                bottom: 8.h,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(
                      5.r,
                    ),
                  ),
                  child: Text(
                    widget.duration,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> generateThumbnailFile(
  String videoPath,
) async {
  final Uint8List? bytes = await VideoThumbnail.thumbnailData(
    video: videoPath,
    imageFormat: ImageFormat.JPEG,
    maxWidth: 300,
    quality: 75,
  );

  if (bytes == null) {
    return null;
  }

  final dir = await getTemporaryDirectory();

  final thumbnailFile = File(
    "${dir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg",
  );

  await thumbnailFile.writeAsBytes(
    bytes,
  );

  return thumbnailFile.path;
}

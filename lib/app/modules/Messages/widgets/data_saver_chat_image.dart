import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// Drop-in replacement for chat message [CachedNetworkImage] that respects
/// [AppDataSettings.autoDownloadPhotosMobile] and
/// [AppDataSettings.autoDownloadPhotosWifi].
///
/// If the image is already cached on disk, or auto-download is enabled for the
/// current network, it renders [CachedNetworkImage] immediately. Otherwise it
/// shows a compact "Tap to download" placeholder until tapped.
class DataSaverChatImage extends StatefulWidget {
  const DataSaverChatImage({
    super.key,
    required this.imageUrl,
    this.forceLoad = false,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.memCacheWidth,
    this.placeholder,
    this.errorWidget,
  });

  final String imageUrl;
  final bool forceLoad;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? memCacheWidth;
  final Widget Function(BuildContext, String)? placeholder;
  final Widget Function(BuildContext, String, Object)? errorWidget;

  @override
  State<DataSaverChatImage> createState() => _DataSaverChatImageState();
}

class _DataSaverChatImageState extends State<DataSaverChatImage> {
  bool? _allowLoad;
  Worker? _mobileWorker;
  Worker? _wifiWorker;

  @override
  void initState() {
    super.initState();
    _resolveLoadPolicy();
    _mobileWorker = ever<bool>(
      AppDataSettings.autoDownloadPhotosMobile,
      (_) => _resolveLoadPolicy(),
    );
    _wifiWorker = ever<bool>(
      AppDataSettings.autoDownloadPhotosWifi,
      (_) => _resolveLoadPolicy(),
    );
  }

  @override
  void dispose() {
    _mobileWorker?.dispose();
    _wifiWorker?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant DataSaverChatImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _allowLoad = null;
      _resolveLoadPolicy();
    }
  }

  Future<void> _resolveLoadPolicy() async {
    final url = widget.imageUrl;
    if (widget.forceLoad ||
        url.isEmpty ||
        AppDataSettings.isManuallyDownloaded(url)) {
      if (mounted) setState(() => _allowLoad = true);
      return;
    }

    try {
      final cached = await DefaultCacheManager().getFileFromCache(url);
      if (cached != null && await cached.file.exists()) {
        if (mounted) setState(() => _allowLoad = true);
        return;
      }
    } catch (_) {}

    final autoDownload = await AppDataSettings.shouldAutoDownloadPhoto();
    if (mounted) setState(() => _allowLoad = autoDownload);
  }

  @override
  Widget build(BuildContext context) {
    if (_allowLoad == true) {
      return CachedNetworkImage(
        imageUrl: widget.imageUrl,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        memCacheWidth: widget.memCacheWidth,
        placeholder: widget.placeholder,
        errorWidget: widget.errorWidget,
      );
    }

    if (_allowLoad == null) {
      return Container(
        width: widget.width,
        height: widget.height,
        color: Colors.grey.shade200,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppDataSettings.markManuallyDownloaded(widget.imageUrl);
        setState(() => _allowLoad = true);
      },
      child: Container(
        width: widget.width,
        height: widget.height,
        color: const Color(0xFFEFEBF9),
        alignment: Alignment.center,
        padding: EdgeInsets.all(10.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: const Color(0xFF7B61FF).withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.download_rounded,
                color: const Color(0xFF7B61FF),
                size: 24.sp,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              context.l10n.chat_tapToDownload,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E1A2E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

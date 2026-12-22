import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/Track/Controller/LocationService.dart';
import 'package:fgtracker/app/modules/Track/Controller/TrackingController.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_data_settings.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// WhatsApp-style "Network & Data Usage" settings screen.
///
/// All options default to **Low / Minimum (Data & Battery Saver)**.
class DataStorageSettingsScreen extends StatelessWidget {
  const DataStorageSettingsScreen({super.key});

  static const Color _accent = Color(0xFF7B61FF);
  static const Color _accentBg = Color(0xFFF3EEFD);
  static const Color _titleColor = Color(0xFF1E1A2E);

  @override
  Widget build(BuildContext context) {
    AppDataSettings.load();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: trackerAppBar(
        context,
        "Data & Storage",
        onBack: () => Navigator.pop(context),
      ),
      body: Obx(
        () => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader("Calls"),
              _switchTile(
                icon: Icons.call_rounded,
                title: "Use less data for calls",
                subtitle: !CallDataSettings.highQualityCalls.value
                    ? "On (Default) — Optimized for low-speed internet"
                    : "Off — HD audio & video (uses more mobile data)",
                value: !CallDataSettings.highQualityCalls.value,
                onChanged: (dataSaverOn) =>
                    CallDataSettings.setHighQuality(!dataSaverOn),
              ),
              _divider(),

              _sectionHeader("Media Upload Quality"),
              _tapTile(
                icon: Icons.photo_size_select_large_rounded,
                title: "Photo upload quality",
                subtitle: _photoQualityLabel(
                  AppDataSettings.photoUploadQuality.value,
                ),
                onTap: () => _showPhotoQualitySheet(context),
              ),
              _tapTile(
                icon: Icons.video_settings_rounded,
                title: "Video upload quality",
                subtitle: _photoQualityLabel(
                  AppDataSettings.videoUploadQuality.value,
                ),
                onTap: () => _showVideoQualitySheet(context),
              ),
              _divider(),

              _sectionHeader("Media Auto-Download (When Using Mobile Data)"),
              _switchTile(
                icon: Icons.image_outlined,
                title: "Photos on mobile data",
                subtitle: AppDataSettings.autoDownloadPhotosMobile.value
                    ? "Auto-download enabled"
                    : "Off (Default) — Tap to download",
                value: AppDataSettings.autoDownloadPhotosMobile.value,
                onChanged: AppDataSettings.setAutoDownloadPhotosMobile,
              ),
              _switchTile(
                icon: Icons.videocam_outlined,
                title: "Videos on mobile data",
                subtitle: AppDataSettings.autoDownloadVideosMobile.value
                    ? "Auto-download enabled"
                    : "Off (Default) — Tap to download",
                value: AppDataSettings.autoDownloadVideosMobile.value,
                onChanged: AppDataSettings.setAutoDownloadVideosMobile,
              ),
              _switchTile(
                icon: Icons.insert_drive_file_outlined,
                title: "Documents on mobile data",
                subtitle: AppDataSettings.autoDownloadDocsMobile.value
                    ? "Auto-download enabled"
                    : "Off (Default) — Tap to download",
                value: AppDataSettings.autoDownloadDocsMobile.value,
                onChanged: AppDataSettings.setAutoDownloadDocsMobile,
              ),
              _divider(),

              _sectionHeader("Media Auto-Download (When Connected to Wi-Fi)"),
              _switchTile(
                icon: Icons.wifi_rounded,
                title: "Photos on Wi-Fi",
                subtitle: AppDataSettings.autoDownloadPhotosWifi.value
                    ? "Auto-download enabled on Wi-Fi"
                    : "Off (Default) — Tap to download",
                value: AppDataSettings.autoDownloadPhotosWifi.value,
                onChanged: AppDataSettings.setAutoDownloadPhotosWifi,
              ),
              _switchTile(
                icon: Icons.videocam_outlined,
                title: "Videos on Wi-Fi",
                subtitle: AppDataSettings.autoDownloadVideosWifi.value
                    ? "Auto-download enabled on Wi-Fi"
                    : "Off (Default) — Tap to download",
                value: AppDataSettings.autoDownloadVideosWifi.value,
                onChanged: AppDataSettings.setAutoDownloadVideosWifi,
              ),
              _divider(),

              _sectionHeader("Location & Background Sync"),
              _tapTile(
                icon: Icons.location_on_outlined,
                title: "Live location sync frequency",
                subtitle: _locationModeLabel(
                  AppDataSettings.locationSyncMode.value,
                ),
                onTap: () => _showLocationModeSheet(context),
              ),
              _switchTile(
                icon: Icons.sync_rounded,
                title: "Background preloading",
                subtitle: AppDataSettings.backgroundPreload.value
                    ? "Preloads contacts & feeds in background"
                    : "Off (Default) — Saves data & battery",
                value: AppDataSettings.backgroundPreload.value,
                onChanged: AppDataSettings.setBackgroundPreload,
              ),

              SizedBox(height: 20.h),
              Center(
                child: TextButton.icon(
                  onPressed: () async {
                    await AppDataSettings.resetToDefaults();
                    if (Get.isRegistered<LocationService>()) {
                      LocationService.instance.refreshSettingsFromPreferences();
                    }
                    if (Get.isRegistered<TrackController>()) {
                      Get.find<TrackController>().refreshLocationSettings();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Restored to Low / Data Saver defaults",
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.restore_rounded, color: _accent),
                  label: Text(
                    "Reset to Low / Data Saver defaults",
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: FontFamily.interSemiBold,
                      color: _accent,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
            ],
          ),
        ),
      ),
    );
  }

  String _photoQualityLabel(MediaUploadQuality q) {
    switch (q) {
      case MediaUploadQuality.low:
        return "Data Saver (Low — Recommended for slow internet)";
      case MediaUploadQuality.standard:
        return "Standard (Balanced)";
      case MediaUploadQuality.high:
        return "Best Quality (Uses more mobile data)";
    }
  }

  String _locationModeLabel(LocationSyncMode m) {
    switch (m) {
      case LocationSyncMode.superSaver:
        return "Super Saver (Every 1m / 100m)";
      case LocationSyncMode.low:
        return "Data & Battery Saver (Low — Every 30s / 50m)";
      case LocationSyncMode.balanced:
        return "Balanced (Every 15s / 25m)";
      case LocationSyncMode.high:
        return "Real-Time (High — Every 5s / 10m)";
    }
  }

  Future<void> _showPhotoQualitySheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Photo upload quality",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: _titleColor,
                ),
              ),
              SizedBox(height: 8.h),
              for (final q in MediaUploadQuality.values)
                Obx(
                  () => RadioListTile<MediaUploadQuality>(
                    value: q,
                    groupValue: AppDataSettings.photoUploadQuality.value,
                    activeColor: _accent,
                    title: Text(
                      _photoQualityLabel(q),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interRegular,
                        color: _titleColor,
                      ),
                    ),
                    onChanged: (val) async {
                      if (val != null) {
                        await AppDataSettings.setPhotoUploadQuality(val);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showVideoQualitySheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Video upload quality",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: _titleColor,
                ),
              ),
              SizedBox(height: 8.h),
              for (final q in MediaUploadQuality.values)
                Obx(
                  () => RadioListTile<MediaUploadQuality>(
                    value: q,
                    groupValue: AppDataSettings.videoUploadQuality.value,
                    activeColor: _accent,
                    title: Text(
                      _photoQualityLabel(q),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interRegular,
                        color: _titleColor,
                      ),
                    ),
                    onChanged: (val) async {
                      if (val != null) {
                        await AppDataSettings.setVideoUploadQuality(val);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLocationModeSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Live location sync frequency",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: _titleColor,
                ),
              ),
              SizedBox(height: 8.h),
              for (final m in const [
                LocationSyncMode.superSaver,
                LocationSyncMode.low,
                LocationSyncMode.balanced,
                LocationSyncMode.high,
              ])
                Obx(
                  () => RadioListTile<LocationSyncMode>(
                    value: m,
                    groupValue: AppDataSettings.locationSyncMode.value,
                    activeColor: _accent,
                    title: Text(
                      _locationModeLabel(m),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interRegular,
                        color: _titleColor,
                      ),
                    ),
                    onChanged: (val) async {
                      if (val != null) {
                        await AppDataSettings.setLocationSyncMode(val);
                        if (Get.isRegistered<LocationService>()) {
                          LocationService.instance
                              .refreshSettingsFromPreferences();
                        }
                        if (Get.isRegistered<TrackController>()) {
                          Get.find<TrackController>().refreshLocationSettings();
                        }
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.fromLTRB(8.w, 12.h, 8.w, 4.h),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12.sp,
          fontFamily: FontFamily.interSemiBold,
          color: _accent,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 8.w),
      child: Row(
        children: [
          Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              color: _accentBg,
              borderRadius: BorderRadius.circular(13.r),
            ),
            child: Icon(icon, color: _accent, size: 21.sp),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interSemiBold,
                    color: _titleColor,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontFamily: FontFamily.interRegular,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeColor: _accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _tapTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
        child: Row(
          children: [
            Container(
              width: 42.w,
              height: 42.w,
              decoration: BoxDecoration(
                color: _accentBg,
                borderRadius: BorderRadius.circular(13.r),
              ),
              child: Icon(icon, color: _accent, size: 21.sp),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: FontFamily.interSemiBold,
                      color: _titleColor,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: FontFamily.interRegular,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.grey.shade400,
              size: 22.sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      child: const Divider(
        color: Color(0xFFF0ECFC),
        height: 1,
        thickness: 1,
      ),
    );
  }
}

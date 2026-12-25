import 'dart:async';

import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/Messages/Controller/ForwardMessageController.dart';
import 'package:fgtracker/app/modules/Messages/Controller/newChat_controller.dart';
import 'package:fgtracker/app/modules/Track/Controller/LocationService.dart';
import 'package:fgtracker/app/modules/Track/Controller/TrackingController.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_data_settings.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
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
        context.l10n.storage_title,
        onBack: () => Navigator.pop(context),
      ),
      body: Obx(
        () => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(context.l10n.storage_sectionCalls),
              _switchTile(
                icon: Icons.call_rounded,
                title: context.l10n.storage_useLessDataForCalls,
                subtitle: !CallDataSettings.highQualityCalls.value
                    ? context.l10n.storage_useLessDataOnSubtitle
                    : context.l10n.storage_useLessDataOffSubtitle,
                value: !CallDataSettings.highQualityCalls.value,
                onChanged: (dataSaverOn) =>
                    CallDataSettings.setHighQuality(!dataSaverOn),
              ),
              _divider(),

              _sectionHeader(context.l10n.storage_sectionMediaUploadQuality),
              _tapTile(
                icon: Icons.photo_size_select_large_rounded,
                title: context.l10n.storage_photoUploadQuality,
                subtitle: _photoQualityLabel(
                  context,
                  AppDataSettings.photoUploadQuality.value,
                ),
                onTap: () => _showPhotoQualitySheet(context),
              ),
              _tapTile(
                icon: Icons.video_settings_rounded,
                title: context.l10n.storage_videoUploadQuality,
                subtitle: _photoQualityLabel(
                  context,
                  AppDataSettings.videoUploadQuality.value,
                ),
                onTap: () => _showVideoQualitySheet(context),
              ),
              _divider(),

              _sectionHeader(context.l10n.storage_sectionAutoDownloadMobile),
              _switchTile(
                icon: Icons.image_outlined,
                title: context.l10n.storage_photosOnMobileData,
                subtitle: AppDataSettings.autoDownloadPhotosMobile.value
                    ? context.l10n.storage_autoDownloadEnabled
                    : context.l10n.storage_autoDownloadOffSubtitle,
                value: AppDataSettings.autoDownloadPhotosMobile.value,
                onChanged: AppDataSettings.setAutoDownloadPhotosMobile,
              ),
              _switchTile(
                icon: Icons.videocam_outlined,
                title: context.l10n.storage_videosOnMobileData,
                subtitle: AppDataSettings.autoDownloadVideosMobile.value
                    ? context.l10n.storage_autoDownloadEnabled
                    : context.l10n.storage_autoDownloadOffSubtitle,
                value: AppDataSettings.autoDownloadVideosMobile.value,
                onChanged: AppDataSettings.setAutoDownloadVideosMobile,
              ),
              _switchTile(
                icon: Icons.insert_drive_file_outlined,
                title: context.l10n.storage_documentsOnMobileData,
                subtitle: AppDataSettings.autoDownloadDocsMobile.value
                    ? context.l10n.storage_autoDownloadEnabled
                    : context.l10n.storage_autoDownloadOffSubtitle,
                value: AppDataSettings.autoDownloadDocsMobile.value,
                onChanged: AppDataSettings.setAutoDownloadDocsMobile,
              ),
              _divider(),

              _sectionHeader(context.l10n.storage_sectionAutoDownloadWifi),
              _switchTile(
                icon: Icons.wifi_rounded,
                title: context.l10n.storage_photosOnWifi,
                subtitle: AppDataSettings.autoDownloadPhotosWifi.value
                    ? context.l10n.storage_autoDownloadEnabledWifi
                    : context.l10n.storage_autoDownloadOffSubtitle,
                value: AppDataSettings.autoDownloadPhotosWifi.value,
                onChanged: AppDataSettings.setAutoDownloadPhotosWifi,
              ),
              _switchTile(
                icon: Icons.videocam_outlined,
                title: context.l10n.storage_videosOnWifi,
                subtitle: AppDataSettings.autoDownloadVideosWifi.value
                    ? context.l10n.storage_autoDownloadEnabledWifi
                    : context.l10n.storage_autoDownloadOffSubtitle,
                value: AppDataSettings.autoDownloadVideosWifi.value,
                onChanged: AppDataSettings.setAutoDownloadVideosWifi,
              ),
              _divider(),

              _sectionHeader(context.l10n.storage_sectionLocationSync),
              _tapTile(
                icon: Icons.location_on_outlined,
                title: context.l10n.storage_liveLocationSyncFrequency,
                subtitle: _locationModeLabel(
                  context,
                  AppDataSettings.locationSyncMode.value,
                ),
                onTap: () => _showLocationModeSheet(context),
              ),
              _switchTile(
                icon: Icons.sync_rounded,
                title: context.l10n.storage_backgroundPreloading,
                subtitle: AppDataSettings.backgroundPreload.value
                    ? context.l10n.storage_backgroundPreloadingOnSubtitle
                    : context.l10n.storage_backgroundPreloadingOffSubtitle,
                value: AppDataSettings.backgroundPreload.value,
                onChanged: (v) async {
                  await AppDataSettings.setBackgroundPreload(v);
                  if (v) {
                    unawaited(ForwardMessageController.preWarm());
                    unawaited(NewChatController.preWarm());
                  }
                },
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
                        SnackBar(
                          content: Text(
                            context.l10n.storage_restoredDefaultsToast,
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.restore_rounded, color: _accent),
                  label: Text(
                    context.l10n.storage_resetToDefaults,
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

  String _photoQualityLabel(BuildContext context, MediaUploadQuality q) {
    switch (q) {
      case MediaUploadQuality.low:
        return context.l10n.storage_qualityLow;
      case MediaUploadQuality.standard:
        return context.l10n.storage_qualityStandard;
      case MediaUploadQuality.high:
        return context.l10n.storage_qualityHigh;
    }
  }

  String _locationModeLabel(BuildContext context, LocationSyncMode m) {
    switch (m) {
      case LocationSyncMode.superSaver:
        return context.l10n.storage_locationSuperSaver;
      case LocationSyncMode.low:
        return context.l10n.storage_locationLow;
      case LocationSyncMode.balanced:
        return context.l10n.storage_locationBalanced;
      case LocationSyncMode.high:
        return context.l10n.storage_locationHigh;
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
                ctx.l10n.storage_photoUploadQuality,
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
                      _photoQualityLabel(ctx, q),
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
                ctx.l10n.storage_videoUploadQuality,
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
                      _photoQualityLabel(ctx, q),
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
                ctx.l10n.storage_liveLocationSyncFrequency,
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
                      _locationModeLabel(ctx, m),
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

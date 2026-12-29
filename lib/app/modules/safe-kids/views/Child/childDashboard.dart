import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/modules/safe-kids/services/ShareUsageActivity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../../Data/Services/surrounding_audio_foreground_task.dart';
import '../../controller/Child/ChildDashboard_controller.dart';

class SafeKidsChildDashboard extends StatelessWidget {
  SafeKidsChildDashboard({super.key});

  final SafeKidsChildDashboardController controller =
  Get.find<SafeKidsChildDashboardController>();

  static const Color primary = Color(0xFF7770D9);
  static const Color accent = Color(0xFF5141C9);
  static const Color dark = Color(0xFF25263A);
  static const Color muted = Color(0xFF85869A);
  static const Color background = Color(0xFFF7F7FB);
  static const Color border = Color(0xFFEDEDF4);



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 58,
        leadingWidth: 62,
        centerTitle: true,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: GestureDetector(
              onTap: () => Get.back(),
              child: Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: dark,
                  size: 15,
                ),
              ),
            ),
          ),
        ),
        title: const Text(
          'Child Dashboard',
          style: TextStyle(
            color: dark,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProfileCard(),
                    const SizedBox(height: 14),
                    _buildSafetyBanner(),
                    const SizedBox(height: 22),
                    _buildSectionHeader(),
                    const SizedBox(height: 10),
                    _buildMonitoringCard(),
                    const SizedBox(height: 16),

                    _buildLiveIndicators(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildSOSButton(context),
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 11,
                        color: muted,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Last synced just now • Encrypted connection',
                        style: TextStyle(
                          fontSize: 10,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Obx(() {
      final name = controller.childName;
      final image = controller.childProfileImage;
      final code = controller.bindingCode;

      final isLoading = controller.profileLoading.value;
      final isGroupLoading =
          controller.surroundingGroupsLoading.value;

      final group = controller.selectedSurroundingGroup;

      final isConnected = group != null &&
          group.isSafeKid == true &&
          group.isCreator == false &&
          group.isActive == true;

      final statusColor = isConnected
          ? const Color(0xFF36A875)
          : muted;

      Widget defaultAvatar() {
        return Container(
          height: 52,
          width: 52,
          color: const Color(0xFFECEBFA),
          child: const Icon(
            Icons.person_rounded,
            size: 30,
            color: primary,
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF28264B)
                  .withOpacity(0.035),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primary.withOpacity(0.30),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: image.isEmpty
                        ? defaultAvatar()
                        : Image.network(
                      image,
                      height: 52,
                      width: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          defaultAvatar(),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 1,
                  right: 1,
                  child: Container(
                    height: 12,
                    width: 12,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isLoading ? 'Loading...' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    isGroupLoading
                        ? 'Binding Code: Loading...'
                        : 'Binding Code: $code',
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isConnected
                          ? const Color(0xFFE5F7EE)
                          : const Color(0xFFF0F0F4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isConnected
                              ? Icons.check_rounded
                              : Icons.info_outline_rounded,
                          size: 12,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isGroupLoading
                              ? 'Checking connection...'
                              : isConnected
                              ? 'Connected to Parent'
                              : 'Connection not confirmed',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.verified_user_outlined,
              size: 22,
              color: accent,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSafetyBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF5E4), Color(0xFFFFEFCF)],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFFFE6BB)),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.shield_outlined,
            color: Color(0xFFBA852F),
            size: 23,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Child Safety Mode Active',
                  style: TextStyle(
                    color: Color(0xFF71521E),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Your safety settings are enabled and syncing',
                  style: TextStyle(
                    color: Color(0xFF9A7C4C),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_rounded,
            color: Color(0xFFC9A66A),
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader() {
    return const Padding(
      padding: EdgeInsets.only(left: 2),
      child: Text(
        'MONITORING CONTROLS',
        style: TextStyle(
          color: muted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      ),
    );
  }

  Widget _buildMonitoringCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28264B)
                .withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // AUTOMATIC CAMERA
          Obx(
                () => _buildMonitoringRow(
              icon: Icons.camera_alt_outlined,
              title: 'Automatic Camera',
              subtitle: controller.cameraActive.value
                  ? 'Camera sharing is active'
                  : controller.automaticCamera.value
                  ? 'Parent camera requests enabled'
                  : 'Camera sharing disabled',
              value: controller.automaticCamera.value,
              onChanged: controller.toggleAutomaticCamera,
            ),
          ),

          _rowDivider(),

          Obx(
                () => _buildMonitoringRow(
              icon: Icons.bar_chart_rounded,
              title: 'Dashboard Activity',
              subtitle: 'App usage monitored',
              value: controller.dashboardActivity.value,
              onChanged: controller.toggleDashboardActivity,
            ),
          ),

          _rowDivider(),

          Obx(() {
            final isActive =
                controller.isSurroundingAudioActive;

            final isEnabled =
                controller.surroundingSound.value;

            final isLoading =
                controller.surroundingAudioLoading.value;

            return _buildMonitoringRow(
              icon: Icons.volume_up_outlined,
              title: 'Surrounding Sound',
              subtitle: isActive
                  ? 'Live audio sharing is active'
                  : isLoading
                  ? 'Please wait...'
                  : isEnabled
                  ? 'Audio requests enabled'
                  : 'Audio sharing disabled',
              value: isEnabled,
              onChanged: isLoading
                  ? null
                  : controller.toggleSurroundingSound,
            );
          }),

          Obx(() {
            if (!controller.isSurroundingAudioActive) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(
                12,
                0,
                12,
                12,
              ),
              child: SurroundingAudioActiveIndicator(
                duration:
                controller.surroundingAudioDuration,
                onStop: () {
                  controller.stopSurroundingAudio();
                },
              ),
            );
          }),
        ],
      ),
    );
  }



  Widget _rowDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFFF0F0F6),
    );
  }

  Widget _buildMonitoringRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 11,
      ),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: accent,
              size: 20,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  subtitle,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: accent,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor:
            const Color(0xFFD8D9E2),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveIndicators() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7F0)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.sensors_rounded,
              color: Color(0xFF7784A0),
              size: 20,
            ),
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Indicators',
                  style: TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Parent view is active whenever system indicators '
                      'show at the top of your screen',
                  style: TextStyle(
                    color: Color(0xFF7B8296),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF8992A7),
              size: 18,
            ),
          ),
        ],
      ),
    );
  }


  Future<void> initializeUsageActivity() async {
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      final packageInfo = await PackageInfo.fromPlatform();

      final String actualDeviceTimezone = timezone.identifier;
      final String actualAppVersion = packageInfo.version;

      await Shareusageactivity().initializeUsageData(
        deviceIanaTimezone: actualDeviceTimezone,
        fcmToken: Global.storageServices.get(PrefConst.DEVICE_ID).toString(),
        appVersion: actualAppVersion,
        groupIdOf: (group) {
          return int.tryParse('${group.id}');
        },
        isSharingEnabled: () async {
          return true;
        },
      );
    } catch (e) {
      debugPrint('initializeUsageActivity error: $e');
    }
  }
  Widget _buildSOSButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: () {
          initializeUsageActivity();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE04848),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 20,
            ),
            SizedBox(width: 9),
            Text(
              'SOS Alert',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

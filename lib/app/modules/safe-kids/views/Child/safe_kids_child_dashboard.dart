
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/safe_kids_child_dashboard_controller.dart';

class SafeKidsChildDashboard extends StatelessWidget {
  SafeKidsChildDashboard({super.key});

  final SafeKidsChildDashboardController controller =
  Get.isRegistered<SafeKidsChildDashboardController>()
      ? Get.find<SafeKidsChildDashboardController>()
      : Get.put(SafeKidsChildDashboardController());

  static const Color primary = Color(0xFF7770D9);
  static const Color dark = Color(0xFF25263A);
  static const Color muted = Color(0xFF85869A);
  static const Color background = Color(0xFFF7F7FB);

  final String childImage =
      'https://images.unsplash.com/photo-1749234771276-ad74b0add9d1'
      '?auto=format&fit=crop&w=400&q=85';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 54,
        leadingWidth: 60,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: dark,
            size: 19,
          ),
        ),
        title: const SizedBox.shrink(),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProfileCard(),
              const SizedBox(height: 14),
              _buildSafetyBanner(),
              const SizedBox(height: 23),
              _buildSectionHeader(),
              const SizedBox(height: 12),

              Obx(
                    () => _buildMonitoringTile(
                  icon: Icons.camera_alt_rounded,
                  title: 'Automatic Camera',
                  subtitle: 'Parent view available',
                  value: controller.automaticCamera.value,
                  onChanged: controller.toggleAutomaticCamera,
                ),
              ),
              const SizedBox(height: 10),

              Obx(
                    () => _buildMonitoringTile(
                  icon: Icons.bar_chart_rounded,
                  title: 'Dashboard Activity',
                  subtitle: 'App usage monitored',
                  value: controller.dashboardActivity.value,
                  onChanged: controller.toggleDashboardActivity,
                ),
              ),
              const SizedBox(height: 10),

              Obx(
                    () => _buildMonitoringTile(
                  icon: Icons.volume_up_rounded,
                  title: 'Surrounding Sound',
                  subtitle: 'Audio view available',
                  value: controller.surroundingSound.value,
                  onChanged: controller.toggleSurroundingSound,
                ),
              ),

              const SizedBox(height: 15),
              _buildLiveIndicators(),
              const SizedBox(height: 55),
              _buildSOSButton(context),
            ],
          ),
        ),
      ),
    );
  }

  // Profile Card
  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFEDEDF4),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28264B).withOpacity(0.035),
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
                  child: Image.network(
                    childImage,
                    height: 52,
                    width: 52,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 52,
                      width: 52,
                      color: const Color(0xFFECEBFA),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 30,
                        color: primary,
                      ),
                    ),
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
                    color: const Color(0xFF35B77A),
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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aarav Sharma',
                  style: TextStyle(
                    color: dark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Age 13 years',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      Icons.link_rounded,
                      size: 13,
                      color: Color(0xFF36A875),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Connected to Parent',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF36A875),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_rounded,
            size: 21,
            color: primary,
          ),
        ],
      ),
    );
  }

  // Safety Banner
  Widget _buildSafetyBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFF5E4),
            Color(0xFFFFEFCF),
          ],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFFFE6BB),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.shield_rounded,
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
                  'Your safety settings are enabled',
                  style: TextStyle(
                    color: Color(0xFF9A7C4C),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle_rounded,
            color: Color(0xFFB78A35),
            size: 20,
          ),
        ],
      ),
    );
  }

  // Section Header
  Widget _buildSectionHeader() {
    return const Row(
      children: [
        Expanded(
          child: Text(
            'Monitoring Controls',
            style: TextStyle(
              color: dark,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ),

      ],
    );
  }

  // Monitoring Card
  Widget _buildMonitoringTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFEDEDF4),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 39,
            width: 39,
            decoration: BoxDecoration(
              color: primary.withOpacity(0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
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
            activeColor: Colors.white,
            activeTrackColor: primary,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFD8D9E2),
          ),
        ],
      ),
    );
  }

  // Live Indicators
  Widget _buildLiveIndicators() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE5E7F0),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.sensors_rounded,
            color: Color(0xFF7784A0),
            size: 22,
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
                  'Parent view is active when indicators show',
                  style: TextStyle(
                    color: Color(0xFF7B8296),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF8992A7),
            size: 18,
          ),
        ],
      ),
    );
  }

  // SOS Button
  Widget _buildSOSButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: () {
          controller.sendSOSAlert();

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('SOS API integration pending'),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD95353),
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
              Icons.notifications_active_rounded,
              size: 19,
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

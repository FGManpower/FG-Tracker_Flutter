
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Group/controller/JoinGroup_Controller.dart';
import 'package:fgtracker/app/Core/values/bottomSheet.dart';
import 'package:fgtracker/app/Core/values/Dialog/DialogBox.dart';

import '../../../Core/constant/BottomSheet/bottom_actions_bar.dart';

class SafeKidsWelcomeScreen extends StatelessWidget {
  final bool isParent;

  const SafeKidsWelcomeScreen({
    super.key,
    required this.isParent,
  });

  static const Color primary = Color(0xFF7770D9);
  static const Color dark = Color(0xFF25263A);
  static const Color background = Color(0xFFF7F7FB);

  void _createSafeKidsGroup() {
    showCreateGroupSheet(isSafeKid: true);
  }

  void _joinSafeKidsGroup(BuildContext context) {
    final groupController = Get.find<GroupController>();

    final joinController = Get.isRegistered<JoinGroupController>()
        ? Get.find<JoinGroupController>()
        : Get.put(JoinGroupController());

    DialogBox().showQRScanOptions(
      context,
      controller: joinController,
      groupController: groupController,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: dark,
            size: 19,
          ),
        ),
        title: Text(
          'Safe Kids',
          style: TextStyle(
            color: dark,
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 22.w),
          child: Column(
            children: [
              SizedBox(height: 16.h),

              // Hero Image
              _buildHeroImage(),

              SizedBox(height: 27.h),

              // Heading
              Text(
                isParent
                    ? 'Welcome, Parent!'
                    : 'Welcome to Safe Kids!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: dark,
                  fontSize: 26.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),

              SizedBox(height: 10.h),

              // Description
              Text(
                isParent
                    ? 'Create a safer digital and real-world environment for your child. Connect with them and stay informed about their safety through FG Tracker.'
                    : 'Stay connected with your family and feel safe wherever you go. Join your parent’s Safe Kids group to get connected.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF77788B),
                  fontSize: 14.sp,
                  height: 1.65,
                  fontWeight: FontWeight.w400,
                ),
              ),

              SizedBox(height: 25.h),

              // Feature Card
              _buildFeatureCard(),

              SizedBox(height: 28.h),

              // Main Action
              _buildActionButton(context),

              SizedBox(height: 15.h),

              Text(
                isParent
                    ? 'Your family safety journey starts here.'
                    : 'Stay connected. Stay safe.',
                style: TextStyle(
                  color: const Color(0xFF9999A8),
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),

              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }

  // Hero Image
  Widget _buildHeroImage() {
    final imageUrl = isParent
        ? 'https://images.squarespace-cdn.com/content/v1/536c7966e4b06a137909c882/1730223726451-YKELEMI9SRX2A1SM0MA9/ShawFamily-NCMA-8.jpg'
        : 'https://images.unsplash.com/photo-1503454537195-1dcabb73ffb9?auto=format&fit=crop&w=1000&q=85';
    return Container(
      height: 235.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFECEBFA),
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.10),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return Container(
                  color: const Color(0xFFECEBFA),
                  child: Icon(
                    isParent
                        ? Icons.family_restroom_rounded
                        : Icons.child_care_rounded,
                    color: primary,
                    size: 90.sp,
                  ),
                );
              },
            ),

            // Image overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.35),
                  ],
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }

  // Feature Card
  Widget _buildFeatureCard() {
    final features = isParent
        ? [
      _FeatureData(
        icon: Icons.family_restroom_rounded,
        title: 'Stay Connected',
        subtitle: 'Connect with your child',
      ),
      _FeatureData(
        icon: Icons.shield_outlined,
        title: 'Safety Monitoring',
        subtitle: 'Manage safety settings',
      ),
      _FeatureData(
        icon: Icons.notifications_active_outlined,
        title: 'Safety Alerts',
        subtitle: 'Stay informed about alerts',
      ),
    ]
        : [
      _FeatureData(
        icon: Icons.people_alt_outlined,
        title: 'Family Connection',
        subtitle: 'Stay connected with parents',
      ),
      _FeatureData(
        icon: Icons.verified_user_outlined,
        title: 'Stay Protected',
        subtitle: 'Use your family safety features',
      ),
      _FeatureData(
        icon: Icons.notifications_active_outlined,
        title: 'Emergency Support',
        subtitle: 'Access your safety options',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: const Color(0xFFECECF3),
        ),
      ),
      child: Column(
        children: features.map((feature) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 9.h),
            child: Row(
              children: [
                Container(
                  height: 40.r,
                  width: 40.r,
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(
                    feature.icon,
                    color: primary,
                    size: 21.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feature.title,
                        style: TextStyle(
                          color: dark,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        feature.subtitle,
                        style: TextStyle(
                          color: const Color(0xFF88899A),
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.check_circle_rounded,
                  color: const Color(0xFF47B889),
                  size: 19.sp,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // Action Button
  Widget _buildActionButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 53.h,
      child: ElevatedButton(
        onPressed: () {
          if (isParent) {
            _createSafeKidsGroup();
          } else {
            _joinSafeKidsGroup(context);
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15.r),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isParent
                  ? Icons.add_circle_outline_rounded
                  : Icons.qr_code_scanner_rounded,
              size: 21.sp,
            ),
            SizedBox(width: 9.w),
            Text(
              isParent ? 'Create Safe Kids Group' : 'Join Safe Kids Group',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );


  }
}

class _FeatureData {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureData({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

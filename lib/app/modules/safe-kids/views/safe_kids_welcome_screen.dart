
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Group/controller/JoinGroup_Controller.dart';
import 'package:fgtracker/app/Core/values/bottomSheet.dart';


import '../../../Core/constant/BottomSheet/bottom_actions_bar.dart';
import '../../../Core/values/Dialog/DialogBox.dart';

class SafeKidsWelcomeScreen extends StatelessWidget {
  final bool isParent;

  const SafeKidsWelcomeScreen({
    super.key,
    required this.isParent,
  });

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
    final Color primary = const Color(0xFF6B4DFF);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F7FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: Get.back,
        ),
        title: const Text(
          'Safe Kids',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 150.r,
                width: 150.r,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isParent
                      ? Icons.family_restroom_rounded
                      : Icons.child_care_rounded,
                  size: 76.sp,
                  color: primary,
                ),
              ),
              SizedBox(height: 32.h),

              Text(
                isParent
                    ? 'Welcome, Parent!'
                    : 'Welcome to Safe Kids!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25.sp,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF17152B),
                ),
              ),
              SizedBox(height: 12.h),

              Text(
                isParent
                    ? 'Create a Safe Kids group to connect with your child and help keep them safe.'
                    : 'Join your parent’s Safe Kids group to get connected and stay safe.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  height: 1.6,
                  color: Colors.black54,
                ),
              ),
              SizedBox(height: 40.h),

              SizedBox(
                width: double.infinity,
                height: 54.h,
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
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isParent
                            ? Icons.add_rounded
                            : Icons.qr_code_scanner_rounded,
                        size: 21.sp,
                      ),
                      SizedBox(width: 9.w),
                      Text(
                        isParent ? 'Create Group' : 'Join Group',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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

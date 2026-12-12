import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:screenshot/screenshot.dart';
import 'package:fgtracker/app/modules/Group/controller/QrController.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';


import 'PrivacyConsentScreen.dart';

class SafeKidBindingScreen extends StatefulWidget {
  const SafeKidBindingScreen({super.key});

  @override
  State<SafeKidBindingScreen> createState() =>
      _SafeKidBindingScreenState();
}

class _SafeKidBindingScreenState extends State<SafeKidBindingScreen> {
  late final QrController controller;

  late final String groupName;
  late final String groupCode;

  final Color primaryPurple = const Color(0xFF4A3BD1);

  @override
  void initState() {
    super.initState();

    final args = Get.arguments ?? {};

    groupName = args['groupName'] ?? '';
    groupCode = args['groupCode'] ?? '';

    controller = Get.isRegistered<QrController>()
        ? Get.find<QrController>()
        : Get.put(QrController());

    controller.initializeNotifications();
    controller.groupCode.value = groupCode;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FA),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 18.w,
                vertical: 12.h,
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Get.back(),
                    borderRadius: BorderRadius.circular(20.r),
                    child: Container(
                      padding: EdgeInsets.all(7.r),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.07),
                            blurRadius: 9,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.arrow_back),
                    ),
                  ),

                  SizedBox(width: 14.w),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          groupName.isEmpty
                              ? 'Family - KidSafe Group'
                              : groupName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontFamily: FontFamily.interBold,
                            color: Colors.black,
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          'Parent Setup & Binding',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 7.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F8EC),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user,
                          color: Colors.green.shade700,
                          size: 14.sp,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          'KidSafe ON',
                          style: TextStyle(
                            fontSize: 10.sp,
                            color: Colors.green.shade700,
                            fontFamily: FontFamily.interSemiBold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 18.w,
                  vertical: 12.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 22.h),

                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 13.h,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFFF9DE),
                            Color(0xFFFFF3C8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(17.r),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFD9C77D)
                                .withOpacity(0.20),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'No Child Devices Linked Yet',
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontFamily: FontFamily.interBold,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 11.w,
                                    vertical: 3.h,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient:
                                    const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFFFE9A8),
                                        Color(0xFFFFF4D2),
                                        Color(0xFFF6E7FF),
                                      ],
                                    ),
                                    borderRadius:
                                    BorderRadius.circular(30.r),
                                    border: Border.all(
                                      color:
                                      const Color(0xFFEAD9A5),
                                      width: 0.7,
                                    ),
                                  ),
                                  child: Text(
                                    'Pending Device Binding',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color:
                                      const Color(0xFF79552B),
                                      fontFamily:
                                      FontFamily.interMedium,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.child_care_rounded,
                            size: 48.sp,
                            color: primaryPurple,
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 18.h),

                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.r),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(19.r),
                        boxShadow: [
                          BoxShadow(
                            color:
                            Colors.black.withOpacity(0.055),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                color: primaryPurple,
                                size: 23.sp,
                              ),
                              SizedBox(width: 9.w),
                              Text(
                                'Link Child Device',
                                style: TextStyle(
                                  fontSize: 19.sp,
                                  fontFamily:
                                  FontFamily.interBold,
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: 9.h),

                          Text(
                            "Scan this QR code or enter the group code on the child's device to bind it.",
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.black87,
                              height: 1.4,
                            ),
                          ),

                          SizedBox(height: 17.h),

                          Center(
                            child: Screenshot(
                              controller:
                              controller.screenshotController,
                              child: Container(
                                padding: EdgeInsets.all(13.r),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F1FF),
                                  borderRadius:
                                  BorderRadius.circular(14.r),
                                  border: Border.all(
                                    color:
                                    const Color(0xFFE5DDF8),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      height: 155.w,
                                      width: 155.w,
                                      child: PrettyQrView.data(
                                        data: groupCode,
                                        errorCorrectLevel:
                                        QrErrorCorrectLevel.H,
                                        decoration:
                                        PrettyQrDecoration(
                                          shape:
                                          PrettyQrRoundedSymbol(
                                            color: Colors.black,
                                            borderRadius:
                                            BorderRadius.circular(
                                                5.r),
                                          ),
                                          image:
                                          PrettyQrDecorationImage(
                                            image: AssetImage(
                                              Assets.icons.appIcon.path,
                                            ),
                                            padding:
                                            const EdgeInsets.all(5),
                                          ),
                                        ),
                                      ),
                                    ),

                                    SizedBox(height: 9.h),

                                    Text(
                                      'Group Binding QR',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: 17.h),

                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 13.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F7FC),
                              borderRadius:
                              BorderRadius.circular(12.r),
                              border: Border.all(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Binding Code:',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontFamily:
                                    FontFamily.interMedium,
                                  ),
                                ),

                                SizedBox(width: 7.w),

                                Expanded(
                                  child: Text(
                                    groupCode,
                                    style: TextStyle(
                                      fontSize: 17.sp,
                                      color: primaryPurple,
                                      fontFamily:
                                      FontFamily.interSemiBold,
                                    ),
                                  ),
                                ),

                                InkWell(
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: groupCode,
                                      ),
                                    );

                                    Utils().fluttertoast(
                                      appL10n.group_codeCopied,
                                    );
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.copy,
                                        size: 16.sp,
                                        color: primaryPurple,
                                      ),
                                      SizedBox(width: 5.w),
                                      Text(
                                        'Copy Code',
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          color: primaryPurple,
                                          fontFamily:
                                          FontFamily.interSemiBold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 12.h),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: groupCode.isEmpty
                                  ? null
                                  : () => controller.shareQrCode(
                                context,
                                groupCode,
                              ),
                              icon: Icon(
                                Icons.share,
                                color: Colors.white,
                                size: 19.sp,
                              ),
                              label: Text(
                                'Share QR & Code',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.sp,
                                  fontFamily:
                                  FontFamily.interSemiBold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryPurple,
                                padding: EdgeInsets.symmetric(
                                  vertical: 10.h,
                                ),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(11.r),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: 10.h),

                          // Download QR button
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: groupCode.isEmpty
                                  ? null
                                  : () => controller.downloadQrCode(
                                context,
                              ),
                              icon: Icon(
                                Icons.download_outlined,
                                color: primaryPurple,
                                size: 19.sp,
                              ),
                              label: Text(
                                'Download QR',
                                style: TextStyle(
                                  color: primaryPurple,
                                  fontSize: 14.sp,
                                  fontFamily:
                                  FontFamily.interSemiBold,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  vertical: 11.h,
                                ),
                                side: BorderSide(
                                  color: Colors.grey.shade500,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(30.r),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: 17.h),

                          // Three step instructions
                          Text(
                            "1. Install FG Tracker on child's device.\n"
                                '2. Select "Join Group as Child".\n'
                                '3. Scan this QR code or enter the binding code.',
                            style: TextStyle(
                              fontSize: 12.sp,
                              height: 1.8,
                              color: Colors.black87,
                            ),
                          ),

                          SizedBox(height: 13.h),

                          Divider(
                            color: Colors.grey.shade300,
                            thickness: 1,
                          ),

                          SizedBox(height: 11.h),

                          // Additional instruction
                          Row(
                            children: [
                              Expanded(
                                child: Center(
                                  child: Text(
                                    'Open the child device and enter the binding code.',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: Colors.grey.shade700,
                                      fontFamily:
                                      FontFamily.interMedium,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 15.h),

                    // Bottom information card
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(14.r),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13.r),
                        border: Border.all(
                          color: Colors.grey.shade200,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                            Colors.black.withOpacity(0.045),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: primaryPurple,
                            size: 20.sp,
                          ),
                          SizedBox(width: 9.w),
                          Expanded(
                            child: Text(
                              'Once a child joins, the monitoring dashboard will appear automatically.',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: Colors.black87,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 20.h),

                    Center(
                      child: Text(
                        'Waiting for child device to connect...',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                    SizedBox(height: 18.h),

                    SizedBox(height: 18.h),

                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          Get.to(
                                () => PrivacyConsentScreen(
                              onContinue: () {
                                Get.toNamed( Routes.ageVerificationScreen);
                                // Get.to(
                                //       () => AgeVerificationScreen(
                                //
                                //         // onVerify: (aadhaarNumber) {
                                //         //   debugPrint('PARENT CALLBACK RECEIVED');
                                //         //
                                //         //   Get.to(
                                //         //         () => AgeVerificationResultScreen(
                                //         //       verifiedAge: 13,
                                //         //       onContinue: () {
                                //         //         Get.snackbar(
                                //         //           'Success',
                                //         //           'Child Dashboard UI testing',
                                //         //         );
                                //         //       },
                                //         //     ),
                                //         //   );
                                //         // },
                                //   ),
                                // );
                              },
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.privacy_tip_outlined,
                          color: primaryPurple,
                          size: 18.sp,
                        ),
                        label: Text(
                          'Privacy & Transparency',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: primaryPurple,
                            fontFamily: FontFamily.interSemiBold,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: 15.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

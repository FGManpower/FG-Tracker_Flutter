import 'dart:developer';
import 'dart:io';

import 'package:dio/dio.dart' as dio;
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/theme/AppText.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/Context_Utility.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/app/Core/values/bottomSheet.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/loading.dart';
import 'package:fgtracker/app/Core/values/utility.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Dashboard_Service.dart';
import 'package:fgtracker/app/Data/Services/Tracking.dart';
import 'package:fgtracker/app/Model/CommonRes.dart';
import 'package:fgtracker/app/Model/ProfileRes.dart';
import 'package:fgtracker/app/modules/auth/Controller/logout_controller.dart';
import 'package:fgtracker/app/modules/auth/Controller/account_deletion_controller.dart';
import 'package:fgtracker/app/modules/home/Controller/LiveStatus_controller.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/app/modules/home/Views/contact_us_bottom_sheet.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http_parser/http_parser.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';

class Sidemenu extends StatelessWidget {
  final controller = Get.put(HomeController());
  final GlobalKey<ScaffoldState> scaffoldKey;
  final RxString localPickedImage = ''.obs;

  Sidemenu({super.key, required this.scaffoldKey});

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.userData.value.userId == null) {
        controller.getProfileData();
      }
    });

    return Drawer(
      width: 280.w,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: _buildMenuItems(context),
            ),
          ),
          _buildFooterSection(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Obx(() {
      final user = controller.userData.value;
      // Track liveLocations to reactively re-evaluate online status on socket updates
      final _ = controller.liveLocations.length;
      final bool isOnline = _isUserOnline(user);
      return Stack(
        children: [
          // Background Curved Header
          ClipPath(
            clipper: _WaveHeaderClipper(),
            child: Container(
              height: 225.h,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF5D47F1),
                    Color(0xFF755EF7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),

          // Decorative Glow Circle
          Positioned(
            right: -25.w,
            top: 70.h,
            child: Container(
              width: 110.w,
              height: 110.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),

          // Decorative Dot Matrix in top right
          Positioned(
            top: 36.h,
            right: 14.w,
            child: _buildDecorativeDots(),
          ),

          // User Profile Info
          Padding(
            padding: EdgeInsets.only(top: 54.h, left: 14.w, right: 12.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar with Camera Badge
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Navigator.pop(context);
                        Get.toNamed(Routes.Register, arguments: {
                          "type": "Update",
                          'userData': user,
                          'email': (user.email != null &&
                                  user.email!.trim().isNotEmpty &&
                                  user.email != "null")
                              ? user.email!.trim()
                              : (Global.storageServices
                                      .get(PrefConst.userEmail)
                                      ?.toString() ??
                                  ""),
                          'mobNo': user.mobileNo ??
                              Global.storageServices
                                  .get(PrefConst.userPhone)
                                  ?.toString() ??
                              "",
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.all(2.5.w),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5.w),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 40.r,
                          backgroundColor: const Color(0xFFEDE9FE),
                          child: ClipOval(
                            child: Obx(
                              () => _buildAvatarImage(40.r, user.profileImage),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 1.w,
                      bottom: 1.h,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _pickProfileImage(context),
                        child: Container(
                          padding: EdgeInsets.all(2.5.w),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 13.5.r,
                            backgroundColor: const Color(0xFF5D47F1),
                            child: Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 14.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: 14.w),

                // Name, Phone, and Online Status
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        Utility.isNotNullEmptyOrFalse(user.name)
                            ? user.name.toString()
                            : "divesh shinde",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          fontFamily: FontFamily.interBold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        Utility.isNotNullEmptyOrFalse(user.mobileNo)
                            ? user.mobileNo.toString()
                            : "",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13.5.sp,
                          fontFamily: FontFamily.interRegular,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 6.h),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }

  bool _isUserOnline(UserData user) {
    if (user.isOnline != null) {
      if (user.isOnline is bool) return user.isOnline as bool;
      if (user.isOnline is num) return user.isOnline == 1;
      final s = user.isOnline.toString().toLowerCase().trim();
      if (s == '1' || s == 'true' || s == 'online') return true;
      if (s == '0' || s == 'false' || s == 'offline') return false;
    }

    if (user.lastSeen != null && user.lastSeen!.isNotEmpty) {
      if (Tracking().isOnline(lastSeen: user.lastSeen, thresholdMinutes: 5)) {
        return true;
      }
    }

    final myId = user.userId ??
        int.tryParse(
            Global.storageServices.get(PrefConst.userId)?.toString() ?? '');
    if (myId != null) {
      final member = controller.liveLocations.firstWhereOrNull(
        (m) => m.userId == myId,
      );
      if (member != null) {
        return member.isOnline;
      }

      if (Get.isRegistered<LivesStatusController>()) {
        final groupMember = LivesStatusController.instance.memberData
            .firstWhereOrNull((m) => m.userId == myId);
        if (groupMember != null) {
          return groupMember.isOnline == 1;
        }
      }
    }

    return SocketDashboardService.instance.isConnected;
  }

  void _pickProfileImage(BuildContext context) {
    ModalImage bottomNavbar = ModalImage(
      isImageCroppable: true,
      onImageSelect: (path) async {
        if (Utility.isNotNullEmptyOrFalse(path)) {
          Navigator.pop(context);
          localPickedImage.value = path;
          await _uploadProfileImage(context, path);
        }
      },
    );
    bottomNavbar.mainBottomSheet(context);
  }

  Future<void> _uploadProfileImage(BuildContext context, String path) async {
    try {
      Loading().showloading();
      final user = controller.userData.value;
      final Map<String, dynamic> formMap = {
        'Name': Utility.isNotNullEmptyOrFalse(user.name) ? user.name : 'User',
        'Gender':
            Utility.isNotNullEmptyOrFalse(user.gender) ? user.gender : 'Male',
      };
      if (Utility.isNotNullEmptyOrFalse(user.email)) {
        formMap['Email'] = user.email;
        formMap['email'] = user.email;
      } else {
        final savedEmail =
            Global.storageServices.get(PrefConst.userEmail)?.toString();
        if (Utility.isNotNullEmptyOrFalse(savedEmail)) {
          formMap['Email'] = savedEmail;
          formMap['email'] = savedEmail;
        }
      }
      formMap['ProfileImage'] = await dio.MultipartFile.fromFile(
        path,
        filename: path.split(Platform.isWindows ? r'\' : '/').last,
        contentType: MediaType('image', 'jpeg'),
      );

      final dio.FormData data = dio.FormData.fromMap(formMap);
      final response = await HttpUtil().Authpost(
        Urls.updateProfile,
        formdata: data,
        type: "formdata",
      );

      Loading().dismissloading();
      final commonResponse = CommonResponse.fromJson(response);
      if (commonResponse.status == true) {
        await controller.getProfileData();
        if (controller.userData.value.profileImage != null) {
          Global.storageServices.setString(
            PrefConst.profileImage,
            controller.userData.value.profileImage!,
          );
        }
        Utils().fluttertoast(
          commonResponse.message ?? appL10n.menu_profileImageUpdated,
        );
      } else {
        localPickedImage.value = '';
        CommonDialog.errorMessage(
          commonResponse.message ?? appL10n.menu_profileImageUpdateFailed,
        );
      }
    } catch (e) {
      Loading().dismissloading();
      localPickedImage.value = '';
      CommonDialog.errorMessage(e.toString());
    }
  }

  Widget _buildAvatarImage(double radius, String? profileImage) {
    if (localPickedImage.isNotEmpty &&
        File(localPickedImage.value).existsSync()) {
      return Image.file(
        File(localPickedImage.value),
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
      );
    }
    if (!DefaultProfileAvatar.isPlaceholderImage(profileImage)) {
      return Image.network(
        "${ConstRes.aImageBaseUrl}$profileImage",
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _defaultAvatar(radius),
      );
    }
    return _defaultAvatar(radius);
  }

  Widget _defaultAvatar(double radius) {
    return DefaultProfileAvatar(
      size: radius * 2,
      iconSize: radius * 1.1,
      isCircle: false,
    );
  }

  Widget _buildDecorativeDots() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (row) {
        return Padding(
          padding: EdgeInsets.only(bottom: 4.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(6, (col) {
              return Container(
                margin: EdgeInsets.symmetric(horizontal: 2.5.w),
                width: 3.5.w,
                height: 3.5.w,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildMenuItems(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDrawerItem(
            icon: Icons.person_rounded,
            title: context.l10n.menu_editProfile,
            subtitle: context.l10n.menu_editProfileSubtitle,
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(Routes.Register, arguments: {
                "type": "Update",
                'userData': controller.userData.value,
                'email': (controller.userData.value.email != null &&
                        controller.userData.value.email!.trim().isNotEmpty &&
                        controller.userData.value.email != "null")
                    ? controller.userData.value.email!.trim()
                    : (Global.storageServices
                            .get(PrefConst.userEmail)
                            ?.toString() ??
                        ""),
                'mobNo': controller.userData.value.mobileNo ??
                    Global.storageServices
                        .get(PrefConst.userPhone)
                        ?.toString() ??
                    "",
              });
            },
          ),
          _buildDivider(),
          // Contact Us
          _buildDrawerItem(
            icon: Icons.headset_mic_rounded,
            title: context.l10n.about_contactUs,
            subtitle: "Phone, Email & WhatsApp",
            onTap: () {
              Navigator.pop(context);
              showContactUsBottomSheet(context);
            },
          ),
          _buildDivider(),
          // Settings (containing Language, Legal, Update App & Delete Account)
          _buildDrawerItem(
            icon: Icons.settings_rounded,
            title: context.l10n.common_settings,
            subtitle: "Language, legal & updates",
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(Routes.settings);
            },
          ),
          // Clear gap + visible divider separating Log Out
          SizedBox(height: 14.h),
          Padding(
            key: const ValueKey('menu_logout_divider'),
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: const Divider(
              color: Color(0xFFE2DCF3),
              height: 1,
              thickness: 1,
            ),
          ),
          SizedBox(height: 14.h),
          _buildLogoutItem(context),
          SizedBox(height: 8.h),
          _buildSupportItem(context),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: const Divider(
        color: Color(0xFFF0ECFC),
        height: 1,
        thickness: 1,
      ),
    );
  }

  Widget _buildBottomAppCard() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F4FE),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(2.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5D47F1).withValues(alpha: 0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 22.r,
              backgroundColor: Colors.transparent,
              backgroundImage: AssetImage(Assets.icons.fgManpowerLogo.path),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              "FG Manpower LLP",
              style: TextStyle(
                fontSize: 15.sp,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E202B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterSection() {
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h, top: 2.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildBottomAppCard(),
          SizedBox(height: 8.h),
          Text(
            appL10n.menu_followUsOn,
            style: TextStyle(
              fontSize: 11.5.sp,
              fontFamily: FontFamily.interMedium,
              color: const Color(0xFF8C8E9D),
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Real brand logos in their official colours.
              _buildSocialIcon(
                key: const ValueKey('menu_social_facebook'),
                icon: FontAwesomeIcons.facebookF,
                label: 'Facebook',
                color: const Color(0xFF1877F2),
                url: AppText.facebookUrl,
              ),
              SizedBox(width: 12.w),
              _buildSocialIcon(
                key: const ValueKey('menu_social_instagram'),
                icon: FontAwesomeIcons.instagram,
                label: 'Instagram',
                gradient: const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    Color(0xFFFEDA75),
                    Color(0xFFFA7E1E),
                    Color(0xFFD62976),
                    Color(0xFF962FBF),
                    Color(0xFF4F5BD5),
                  ],
                ),
                url: AppText.instagramUrl,
              ),
              SizedBox(width: 12.w),
              _buildSocialIcon(
                key: const ValueKey('menu_social_youtube'),
                icon: FontAwesomeIcons.youtube,
                label: 'YouTube',
                color: const Color(0xFFFF0000),
                url: AppText.youtubeUrl,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            "v ${ConstRes.appVersion}",
            style: TextStyle(
              fontSize: 12.sp,
              fontFamily: FontFamily.interRegular,
              color: const Color(0xFF8C8E9D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 8.w),
        child: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Icon(icon, color: const Color(0xFF5D47F1), size: 22.sp),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E202B),
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: FontFamily.interRegular,
                      color: const Color(0xFF7A7F93),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: const Color(0xFF7E69F7),
              size: 24.sp,
            ),
          ],
        ),
      ),
    );
  }

  /// Brand tile: official logo (Font Awesome brands) in white on the
  /// brand's own colour or gradient. Tap opens the page outside the app
  /// (unchanged).
  Widget _buildSocialIcon({
    Key? key,
    required FaIconData icon,
    required String label,
    required String url,
    Color? color,
    Gradient? gradient,
  }) {
    return Semantics(
      key: key,
      button: true,
      label: label,
      child: InkWell(
        onTap: () async {
          try {
            final Uri uri = Uri.parse(url);
            if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
              AppLog.d('Could not launch $url');
            }
          } catch (e) {
            log(e.toString());
          }
        },
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          width: 40.w,
          height: 40.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: gradient == null ? color : null,
            gradient: gradient,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: FaIcon(icon, color: Colors.white, size: 19.sp),
        ),
      ),
    );
  }

  Widget _buildLogoutItem(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: const Color(0xFFFECACA), width: 1.0),
      ),
      child: InkWell(
        onTap: () {
          CommonDialog.ConfirmationDialog(
            title: context.l10n.menu_logOut,
            content: context.l10n.menu_logOutConfirmMessage,
            confirm: context.l10n.common_confirm,
            cancel: context.l10n.common_cancel,
            icon: Icons.logout_rounded,
            onConfirm: () {
              Navigator.pop(ContextUtility.context!);
              Navigator.pop(context);
              logOutController().logOutUser();
            },
            onCancel: () {
              Navigator.pop(ContextUtility.context!);
            },
          );
        },
        borderRadius: BorderRadius.circular(15.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 8.w),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: const Color(0xFFDC2626),
                  size: 22.sp,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.menu_logOut,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFDC2626),
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      context.l10n.menu_logOutSubtitle,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontFamily: FontFamily.interRegular,
                        color: const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: const Color(0xFFDC2626),
                size: 24.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSupportItem(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: const Color(0xFFC4B5FD), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5D47F1).withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          Get.toNamed(Routes.support);
        },
        borderRadius: BorderRadius.circular(15.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 9.h, horizontal: 9.w),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5D47F1), Color(0xFF755EF7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  Icons.forum_rounded,
                  color: Colors.white,
                  size: 21.sp,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            context.l10n.support_menuTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF312E81),
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5D47F1),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            'CHAT',
                            style: TextStyle(
                              fontSize: 9.sp,
                              fontFamily: FontFamily.interBold,
                              letterSpacing: 0.4,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      context.l10n.support_menuSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontFamily: FontFamily.interMedium,
                        color: const Color(0xFF5B4DF5),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6.w),
              Container(
                width: 28.w,
                height: 28.w,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: const Color(0xFF5D47F1),
                  size: 16.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 25);

    final firstControl = Offset(size.width * 0.40, size.height + 15);
    final midPoint = Offset(size.width * 0.65, size.height - 20);
    path.quadraticBezierTo(
        firstControl.dx, firstControl.dy, midPoint.dx, midPoint.dy);

    final secondControl = Offset(size.width * 0.85, size.height - 55);
    final endPoint = Offset(size.width, size.height - 50);
    path.quadraticBezierTo(
        secondControl.dx, secondControl.dy, endPoint.dx, endPoint.dy);

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

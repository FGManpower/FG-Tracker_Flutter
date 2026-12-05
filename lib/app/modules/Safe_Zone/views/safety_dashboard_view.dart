import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_route_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_saved_items_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_zone_view.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';
// import '../../../routes/app_pages.dart';
import '../../Notification/Controller/Notification_Controller.dart';
import '../controller/safety_dashboard_controller.dart';
import '../Widgets/safe_common_widgets.dart';

class SafetyDashboardView extends StatelessWidget {
   SafetyDashboardView({Key? key}) : super(key: key);

  final Color _textColorDark = const Color(0xFF1A1A2C);
  final Color _textColorGrey = const Color(0xFF7A7A8C);
  final Color _primaryColor = const Color(0xFF6B4DFF);

  final Color _featureIconBg = const Color(0xFFF3F0FF);
  final Color _safeNowIconBg = const Color(0xFFE3F6EA);
  final Color _alertIconBg = const Color(0xFFFCE9E9);
  final Color _zoneAlertIconBg = const Color(0xFFFCE6E6);
  final Color _routeAlertIconBg = const Color(0xFFFDF0E1);
  final notificationController = Get.find<NotificationController>();

  List<BoxShadow> get _cardShadow => [
    BoxShadow(
      color: const Color(0xFF6B4DFF).withOpacity(0.04),
      blurRadius: 20,
      spreadRadius: 2,
      offset: const Offset(0, 6),
    )
  ];

  Widget _circleIconBg(
      Widget child, {
        required Color bgColor,
        double size = 56,
      }) {
    return Container(
      width: size.w,
      height: size.w,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SafetyDashboardController());

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: SafeAppBar(
        title: context.l10n.safety_title,
        subtitle: context.l10n.safety_tagline,
        backgroundColor: const Color(0xFFF9F9FB),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: 16.w.clamp(12.0, 24.0),
              vertical: 8.h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBanner(),
                SizedBox(height: 12.h),
                _buildPlansBanner(),
                SizedBox(height: 10.h),
                _buildManageSavedBanner(),
                SizedBox(height: 18.h),
                _buildSectionTitle(context.l10n.safety_chooseFeature),
                SizedBox(height: 13.h),
                _buildFeatureCard(
                  title: context.l10n.safeZone_title,
                  tag: context.l10n.safeZone_subtitle,
                  desc: context.l10n.safeZone_featureDesc,
                  image: Assets.icons.safeZone.image(
                    height: 40.w.clamp(34.0, 48.0),
                    width: 40.w.clamp(34.0, 48.0),
                    fit: BoxFit.contain,
                  ),
                  onTap: () => Get.to(() => const SafeZoneView()),
                ),
                SizedBox(height: 13.h),
                _buildFeatureCard(
                  title: context.l10n.safeRoute_title,
                  tag: context.l10n.safeRoute_subtitle,
                  desc: context.l10n.safeRoute_featureDesc,
                  image: Assets.icons.safeRoute.image(
                    height: 40.w.clamp(34.0, 48.0),
                    width: 40.w.clamp(34.0, 48.0),
                    fit: BoxFit.contain,
                  ),
                  onTap: () => Get.to(() => const SafeRouteView()),
                ),
                SizedBox(height: 20.h),
                _buildSectionTitle(context.l10n.safety_quickOverview),
                SizedBox(height: 13.h),
                _buildQuickOverviewCard(controller),
                SizedBox(height: 22.h),
                _buildSectionTitle(context.l10n.safety_recentAlerts),
                SizedBox(height: 13.h),
                _buildRecentAlertsList(controller),
                SizedBox(height: 28.h),
                _buildNeedHelpCard(),
                SizedBox(height: 30.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlansBanner() {
    return GestureDetector(
      onTap: () => Get.to(() => const SafePlansScreen()),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE9FE),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: _primaryColor.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Icon(Icons.workspace_premium_outlined, color: _primaryColor, size: 22.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                'View Single & Group Plans / Start 7-Day Free Trial',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: _textColorDark,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 14.sp, color: _primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildManageSavedBanner() {
    return GestureDetector(
      onTap: () => Get.to(() => const SafeSavedItemsScreen()),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.list_alt_rounded, color: _primaryColor, size: 22.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                'View Created Zones, Routes & Alert Logs',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: _textColorDark,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 14.sp, color: _primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBanner() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 16.w,
        vertical: 0,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: _cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 150.w,
            height: 150.w,
            child: Assets.icons.yourSafetyOurPrioty.image(
              width: 150.w,
              height: 150.w,
              fit: BoxFit.contain,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appL10n.safety_bannerTitle,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: _textColorDark,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  appL10n.safety_bannerBody,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    color: _textColorGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14.sp,
        fontWeight: FontWeight.bold,
        color: _textColorDark,
      ),
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String tag,
    required String desc,
    required Widget image,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(15.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13.r),
          boxShadow: _cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _circleIconBg(image, bgColor: _featureIconBg, size: 58),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8.w,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: _textColorDark,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FF),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w600,
                            color: _primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    desc,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                      color: _textColorGrey,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              width: 34.w,
              height: 34.w,
              decoration: BoxDecoration(
                color: const Color(0xFF6B4DFF).withOpacity(0.06),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14.sp,
                color: _primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickOverviewCard(
      SafetyDashboardController controller,
      ) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: 12.h,
        horizontal: 12.w,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: _cardShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _circleIconBg(
                    Icon(
                      Icons.verified_user_rounded,
                      color: const Color(0xFF00B960),
                      size: 30.sp,
                    ),
                    bgColor: _safeNowIconBg,
                    size: 52,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Obx(
                              () => Text(
                            controller.safeNowCount.value.toString(),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF00B960),
                            ),
                          ),
                        ),
                        Text(
                          appL10n.safety_safeNow,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF00B960),
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          appL10n.safety_safeNowDesc,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w600,
                            color: _textColorGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w),
              child: VerticalDivider(
                color: Colors.grey.shade200,
                thickness: 1,
              ),
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _circleIconBg(
                    Icon(
                      Icons.warning_rounded,
                      color: const Color(0xFFFF3B30),
                      size: 30.sp,
                    ),
                    bgColor: _alertIconBg,
                    size: 52,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Obx(
                              () => Text(
                            controller.alertsCount.value
                                .toString()
                                .padLeft(2, '0'),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFFF3B30),
                            ),
                          ),
                        ),
                        Text(
                          appL10n.safety_alerts,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFFF3B30),
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          appL10n.safety_alertsDesc,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w600,
                            color: _textColorGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDynamicAlertSheet(
    BuildContext context,
    SafetyAlert alert,
    SafetyDashboardController controller,
  ) {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: alert.isZone ? _zoneAlertIconBg : _routeAlertIconBg,
                  child: Icon(
                    alert.isZone ? Icons.warning_amber_rounded : Icons.alt_route_rounded,
                    color: alert.isZone ? Colors.red : Colors.orange,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.type,
                        style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                      ),
                      if (alert.time.isNotEmpty)
                        Text(
                          alert.time,
                          style: TextStyle(fontSize: 12.sp, color: _textColorGrey),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Text(alert.desc, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500)),
            SizedBox(height: 8.h),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 16.sp, color: _primaryColor),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    alert.location,
                    style: TextStyle(fontSize: 12.sp, color: _textColorGrey),
                  ),
                ),
              ],
            ),
            SizedBox(height: 18.h),
            Row(
              children: [
                if (!alert.isRead && alert.id != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        Get.back();
                        await controller.markAlertAsRead(alert.id);
                      },
                      child: const Text('Mark as Read'),
                    ),
                  ),
                if (!alert.isRead && alert.id != null) SizedBox(width: 10.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Get.back();
                      Get.to(() => const SafeSavedItemsScreen(initialTabIndex: 2));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('View All Logs'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentAlertsList(SafetyDashboardController controller) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: _cardShadow,
      ),
      child: Obx(() {
        if (controller.isLoading.value && controller.recentAlerts.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 24.h),
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        if (controller.recentAlerts.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 22.h, horizontal: 16.w),
            child: Center(
              child: Text(
                'No alerts yet. Create a Safe Zone or Safe Route to start monitoring.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.sp, color: _textColorGrey),
              ),
            ),
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: controller.recentAlerts.length,
          separatorBuilder: (context, index) => Divider(
            color: Colors.grey.shade100,
            height: 1,
            indent: 70.w,
            endIndent: 20.w,
          ),
          itemBuilder: (context, index) {
            final alert = controller.recentAlerts[index];
            final bool isZone = alert.isZone;

            return InkWell(
              onTap: () => _showDynamicAlertSheet(context, alert, controller),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 16.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _circleIconBg(
                      isZone
                          ? Assets.icons.safeZoneAlart.image(
                        height: 34.w,
                        width: 34.w,
                        fit: BoxFit.contain,
                      )
                          : Assets.icons.safeRoute.image(
                        height: 34.w,
                        width: 34.w,
                        fit: BoxFit.contain,
                      ),
                      bgColor: isZone ? _zoneAlertIconBg : _routeAlertIconBg,
                      size: 44,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            alert.type,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: _textColorDark,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            alert.desc,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: _textColorGrey,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                size: 12.sp,
                                color: Colors.grey,
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: Text(
                                  alert.location,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w500,
                                    color: _textColorGrey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          alert.time,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: _textColorGrey,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14.sp,
                          color: Colors.grey.shade400,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildNeedHelpCard() {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: _cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24.r,
            backgroundColor: const Color(0xFFF3F0FF),
            child: Icon(
              Icons.headset_mic_rounded,
              color: _primaryColor,
              size: 26.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appL10n.sos_needHelp,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    color: _textColorDark,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  appL10n.safety_needHelpBody,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w600,
                    color: _textColorGrey,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          SizedBox(
            height: 31.h,
            child: ElevatedButton.icon(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6.r),
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(Icons.headset_mic_rounded, size: 14.sp),
              label: Text(
                appL10n.safety_contactSupport,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
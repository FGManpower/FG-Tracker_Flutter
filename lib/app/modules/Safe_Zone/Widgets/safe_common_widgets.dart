import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/plan_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../gen/fonts.gen.dart';
import '../../../global_widget/auto_fit_text.dart';
import '../../../global_widget/common_widget.dart';
import 'package:fgtracker/l10n/l10n.dart';

class SafeColors {
  static const Color primary = Color(0xFF5338EE);
  static const Color bg = Color(0xFFF5F3FF);
  static const Color cardBg = Colors.white;
  static const Color cardOuter = Color(0xFFF8F7FD);
  static const Color searchBg = Color(0xFFF5F6FA);
  static const Color border = Color(0xFFE8E6F0);
}

enum SafePlanStatusType { subscribed, trialActive, trialAvailable, expired }

class SafePlanStatusInfo {
  final SafePlanStatusType type;
  final String label;
  final Color color;
  final Color bgColor;

  const SafePlanStatusInfo({
    required this.type,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  static SafePlanStatusInfo resolve({
    required bool hasActiveSubscription,
    required bool isTrialActive,
    required bool canStartTrial,
    required bool isTrialExpired,
    int trialDaysLeft = 0,
  }) {
    final unified = AppPlanStatusInfo.resolve(
      hasActiveSubscription: hasActiveSubscription,
      isTrialActive: isTrialActive,
      canStartTrial: canStartTrial,
      isExpired: isTrialExpired,
      daysRemaining: trialDaysLeft,
    );
    final SafePlanStatusType mappedType;
    switch (unified.type) {
      case AppPlanStatusType.active:
      case AppPlanStatusType.expiringSoon:
        mappedType = SafePlanStatusType.subscribed;
        break;
      case AppPlanStatusType.trialActive:
        mappedType = SafePlanStatusType.trialActive;
        break;
      case AppPlanStatusType.expired:
      case AppPlanStatusType.revoked:
        mappedType = SafePlanStatusType.expired;
        break;
      case AppPlanStatusType.trialAvailable:
      case AppPlanStatusType.starterAvailable:
      case AppPlanStatusType.subscribe:
        mappedType = SafePlanStatusType.trialAvailable;
        break;
    }
    return SafePlanStatusInfo(
      type: mappedType,
      label: unified.label,
      color: unified.color,
      bgColor: unified.bgColor,
    );
  }
}

class SafePlanStatusBadge extends StatelessWidget {
  final SafePlanStatusInfo info;

  const SafePlanStatusBadge({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: info.bgColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        info.label,
        style: TextStyle(
          fontFamily: FontFamily.interBold,
          fontSize: 10.5.sp.clamp(10.0, 12.0),
          fontWeight: FontWeight.w700,
          color: info.color,
        ),
      ),
    );
  }
}

class SafeFeedbackDialog {
  static String cleanMessage(dynamic raw) {
    var msg = raw?.toString().trim() ?? 'Something went wrong. Please try again.';
    msg = msg.replaceFirst(RegExp(r'^Exception:\s*', caseSensitive: false), '');
    msg = msg.replaceFirst(RegExp(r'^DioException\s*\[[^\]]*\]:\s*', caseSensitive: false), '');
    if (msg.isEmpty) return 'Something went wrong. Please try again.';
    return msg;
  }

  static Future<void> showError(
    String title,
    dynamic error, {
    String buttonText = 'Got It',
    VoidCallback? onPressed,
  }) async {
    final msg = cleanMessage(error);
    if (Get.isDialogOpen == true) {
      Get.back();
    }
    await Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54.r,
                height: 54.r,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: const Color(0xFFDC2626),
                  size: 30.r,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111827),
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                msg,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interRegular,
                  fontSize: 13.sp,
                  height: 1.4,
                  color: const Color(0xFF4B5563),
                ),
              ),
              SizedBox(height: 18.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    onPressed?.call();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    buttonText,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  static Future<void> showSuccess(
    String title,
    String message, {
    String buttonText = 'OK',
    VoidCallback? onPressed,
  }) async {
    if (Get.isDialogOpen == true) {
      Get.back();
    }
    await Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54.r,
                height: 54.r,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: const Color(0xFF16A34A),
                  size: 30.r,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111827),
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interRegular,
                  fontSize: 13.sp,
                  height: 1.4,
                  color: const Color(0xFF4B5563),
                ),
              ),
              SizedBox(height: 18.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    onPressed?.call();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafeColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    buttonText,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }
}

class SafeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onInfoTap;
  final VoidCallback? onBack;
  final Color? backgroundColor;
  final List<Widget>? actions;

  const SafeAppBar({
    Key? key,
    required this.title,
    this.subtitle,
    this.onInfoTap,
    this.onBack,
    this.backgroundColor,
    this.actions,
  }) : super(key: key);

  double get _barHeight => 70.h.clamp(62.0, 80.0);

  @override
  Size get preferredSize => Size.fromHeight(_barHeight);

  @override
  Widget build(BuildContext context) {
    final double sideGap = 16.w.clamp(12.0, 24.0);
    final double iconPad = 10.w.clamp(8.0, 12.0);
    final double iconSize = 20.sp.clamp(18.0, 22.0);

    return AppBar(
      backgroundColor: backgroundColor ?? const Color(0xFFF8F7FF),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: _barHeight,
      automaticallyImplyLeading: false,
      titleSpacing: sideGap,
      title: Row(
        children: [
          AppBackButton(onTap: onBack ?? () => Get.back()),
          SizedBox(width: 12.w.clamp(10.0, 16.0)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AutoFitText(
                  title,
                  style: TextStyle(
                    fontSize: 18.sp.clamp(16.0, 20.0),
                    fontFamily: FontFamily.interBold,
                    color: Colors.black87,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.sp.clamp(10.0, 13.0),
                      fontFamily: FontFamily.interRegular,
                      color: Colors.grey,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: actions ??
          (onInfoTap != null
              ? [
                  GestureDetector(
                    onTap: onInfoTap,
                    child: Container(
                      padding: EdgeInsets.all(iconPad),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.info_outline,
                        size: iconSize,
                        color: const Color(0xFF6B4DFF),
                      ),
                    ),
                  ),
                  SizedBox(width: sideGap),
                ]
              : null),
    );
  }
}

class SafeTabBar extends StatelessWidget {
  final TabController controller;
  const SafeTabBar({Key? key, required this.controller}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40.h.clamp(38.0, 48.0),
      margin: EdgeInsets.symmetric(horizontal: 16.w.clamp(12.0, 24.0)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: TabBar(
        controller: controller,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: SafeColors.primary,
          borderRadius: BorderRadius.circular(10.r),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey.shade600,
        labelStyle: TextStyle(
          fontSize: 13.sp.clamp(11.5, 15.0),
          fontWeight: FontWeight.w600,
        ),
        tabs: [
          Tab(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person, size: 18),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(context.l10n.safety_tabIndividual),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Tab(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.group, size: 18),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(context.l10n.track_groupTab),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SafeCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final double gapAfterTitle;
  final EdgeInsetsGeometry? padding;
  final bool innerCard;
  final EdgeInsetsGeometry? innerPadding;

  const SafeCard({
    Key? key,
    required this.title,
    this.subtitle,
    required this.child,
    this.gapAfterTitle = 10,
    this.padding,
    this.innerCard = true,
    this.innerPadding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Widget content = innerCard
        ? Container(
            width: double.infinity,
            padding: innerPadding ??
                EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: SafeColors.cardBg,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: SafeColors.border),
            ),
            child: child,
          )
        : child;

    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: SafeColors.cardOuter,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          reausabletext(
            title,
            fontsize: 12,
            fontfamily: FontFamily.interSemiBold,
            color: Colors.black87,
          ),
          if (subtitle != null) ...[
            SizedBox(height: 2.h),
            reausabletext(
              subtitle!,
              fontsize: 10,
              color: Colors.grey.shade600,
            ),
          ],
          SizedBox(height: gapAfterTitle.h),
          content,
        ],
      ),
    );
  }
}

class SafeInnerCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  const SafeInnerCard({
    Key? key,
    required this.child,
    this.padding,
    this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding:
          padding ?? EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: color ?? SafeColors.cardBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: child,
    );
  }
}

class SafeMemberCard extends StatelessWidget {
  final String name;
  final String phone;
  final String avatarUrl;
  final VoidCallback? onTap;
  final bool showContainer;

  const SafeMemberCard({
    Key? key,
    required this.name,
    required this.phone,
    this.avatarUrl = 'https://i.pravatar.cc/150?img=11',
    this.onTap,
    this.showContainer = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 22.r,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: NetworkImage(avatarUrl),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12.w,
                height: 12.w,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              reausabletext(name,
                  fontsize: 12,
                  fontfamily: FontFamily.interSemiBold,
                  color: Colors.black),
              SizedBox(height: 2.h),
              reausabletext(phone, fontsize: 10, color: Colors.grey),
            ],
          ),
        ),
        Icon(Icons.keyboard_arrow_down, color: SafeColors.primary),
      ],
    );

    if (!showContainer) return GestureDetector(onTap: onTap, child: content);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: SafeColors.cardBg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: SafeColors.border),
        ),
        child: content,
      ),
    );
  }
}

class SafeGroupCard extends StatelessWidget {
  final String groupName;
  final int totalMembers;
  final int previewCount;
  final VoidCallback? onViewAll;
  final bool showContainer;

  const SafeGroupCard({
    Key? key,
    required this.groupName,
    this.totalMembers = 12,
    this.previewCount = 5,
    this.onViewAll,
    this.showContainer = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final int extra = totalMembers - previewCount;
    final content = Column(
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: SafeColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.people, color: SafeColors.primary, size: 22.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  reausabletext(groupName,
                      fontsize: 12,
                      fontfamily: FontFamily.interSemiBold,
                      color: Colors.black),
                  reausabletext(
                      context.l10n.safeZone_totalMembers(totalMembers),
                      fontsize: 10,
                      color: Colors.grey.shade500),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down, color: SafeColors.primary),
          ],
        ),
        Divider(color: Colors.grey.shade100, height: 24.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                for (int i = 0; i < previewCount; i++)
                  Align(
                    widthFactor: 0.7,
                    child: CircleAvatar(
                      radius: 14.r,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 12.r,
                        backgroundImage: NetworkImage(
                            'https://i.pravatar.cc/150?img=${i + 10}'),
                      ),
                    ),
                  ),
                if (extra > 0)
                  Align(
                    widthFactor: 0.7,
                    child: CircleAvatar(
                      radius: 14.r,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 12.r,
                        backgroundColor: const Color(0xFFF0EFFF),
                        child: reausabletext("+$extra",
                            fontsize: 10,
                            color: SafeColors.primary,
                            fontweight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            Flexible(
              child: GestureDetector(
                onTap: onViewAll,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: AutoFitText(context.l10n.safety_viewAllMembers,
                          style: TextStyle(
                              fontFamily: "geographeditwebbold",
                              fontSize: 11.sp,
                              color: SafeColors.primary,
                              fontWeight: FontWeight.w600)),
                    ),
                    Icon(Icons.chevron_right,
                        size: 16.sp, color: SafeColors.primary),
                  ],
                ),
              ),
            ),
          ],
        )
      ],
    );

    if (!showContainer) return content;

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: SafeColors.cardBg,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: content,
    );
  }
}

class SafeMapCard extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchSubmit;
  final VoidCallback onClearSearch;
  final void Function(GoogleMapController) onMapCreated;
  final VoidCallback onRecenter;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final Set<Marker> markers;
  final Set<Circle> circles;
  final Set<Polyline> polylines;
  final Set<Polygon> polygons;
  final CameraPosition initialCamera;
  final Key? mapKey;
  final bool showSearchBar;
  final bool showContainer;
  final double mapHeight;
  final void Function(LatLng)? onMapTap;

  const SafeMapCard({
    Key? key,
    required this.searchController,
    required this.onSearchSubmit,
    required this.onClearSearch,
    required this.onMapCreated,
    required this.onRecenter,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.initialCamera,
    this.markers = const {},
    this.circles = const {},
    this.polylines = const {},
    this.polygons = const {},
    this.mapKey,
    this.showSearchBar = true,
    this.showContainer = true,
    this.mapHeight = 220,
    this.onMapTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        if (showSearchBar) ...[
          Container(
            height: 40.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: SafeColors.border),
            ),
            child: Row(
              children: [
                SizedBox(width: 12.w),
                Icon(Icons.search, color: Colors.grey.shade500, size: 25.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onSubmitted: onSearchSubmit,
                    textAlignVertical: TextAlignVertical.center,
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: context.l10n.safeZone_searchLocation,
                      hintStyle: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade600,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close,
                      color: Colors.grey.shade400, size: 18.sp),
                  onPressed: onClearSearch,
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(12.r),
          child: SizedBox(
            height: mapHeight.h,
            width: double.infinity,
            child: Stack(
              children: [
                GoogleMap(
                  key: mapKey,
                  initialCameraPosition: initialCamera,
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  mapToolbarEnabled: false,
                  onMapCreated: onMapCreated,
                  onTap: onMapTap,
                  markers: markers,
                  circles: circles,
                  polylines: polylines,
                  polygons: polygons,
                ),
                Positioned(
                  left: 10.w,
                  bottom: 10.h,
                  child: GestureDetector(
                    onTap: onRecenter,
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8.r),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 4)
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.my_location,
                              color: SafeColors.primary, size: 14.sp),
                          SizedBox(width: 4.w),
                          reausabletext(context.l10n.safety_recenter,
                              fontsize: 11,
                              color: SafeColors.primary,
                              fontweight: FontWeight.bold),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 10.w,
                  bottom: 10.h,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8.r),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 4)
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: onZoomIn,
                          child: Padding(
                            padding: EdgeInsets.all(6.w),
                            child: Icon(Icons.add,
                                size: 16.sp, color: Colors.grey.shade700),
                          ),
                        ),
                        Divider(height: 1, color: Colors.grey.shade300),
                        InkWell(
                          onTap: onZoomOut,
                          child: Padding(
                            padding: EdgeInsets.all(6.w),
                            child: Icon(Icons.remove,
                                size: 16.sp, color: Colors.grey.shade700),
                          ),
                        ),
                        Divider(height: 1, color: Colors.grey.shade300),
                        InkWell(
                          onTap: () {},
                          child: Padding(
                            padding: EdgeInsets.all(6.w),
                            child: Icon(Icons.layers_outlined,
                                size: 16.sp, color: Colors.grey.shade700),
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
      ],
    );

    if (!showContainer) return content;

    return Container(
      decoration: BoxDecoration(
        color: SafeColors.cardBg,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      padding: EdgeInsets.all(8.w),
      child: content,
    );
  }
}

class SafeSaveButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  const SafeSaveButton({Key? key, required this.text, this.onPressed})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return reausablebutton(
      title: text,
      ontap: onPressed ?? () {},
      width: double.maxFinite,
      height: 46,
      fontSize: 13,
      borderradiues: 12,
      backgroundColor: SafeColors.primary,
      trailingIcon: Icons.chevron_right,
    );
  }
}

class SafeFooterNote extends StatelessWidget {
  const SafeFooterNote({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 16.h, bottom: 20.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 14.sp, color: Colors.grey.shade500),
          SizedBox(width: 4.w),
          reausabletext(
            context.l10n.safety_editAnytime,
            fontsize: 11,
            fontweight: FontWeight.w600,
            color: Colors.grey.shade500,
          ),
        ],
      ),
    );
  }
}

class SafeLocationInput extends StatelessWidget {
  final String label;
  final String value;
  final Color dotColor;
  final VoidCallback? onLocate;

  const SafeLocationInput({
    Key? key,
    required this.label,
    required this.value,
    required this.dotColor,
    this.onLocate,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: SafeColors.border),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                reausabletext(label, fontsize: 10, color: Colors.grey.shade600),
                SizedBox(height: 2.h),
                Row(
                  children: [
                    Icon(Icons.circle, size: 8.sp, color: dotColor),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: reausabletext(
                        value,
                        fontsize: 8,
                        fontfamily: FontFamily.interSemiBold,
                        color: Colors.black87,
                        textoverflow: TextOverflow.ellipsis,
                        maxline: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onLocate,
            child: Container(
              padding: EdgeInsets.all(6.w),
              decoration: BoxDecoration(
                color: SafeColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Icon(Icons.my_location,
                  color: SafeColors.primary, size: 14.sp),
            ),
          )
        ],
      ),
    );
  }
}

void showSafeZoneAlertSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const SafeAlertBottomSheet(
      type: SafeAlertType.zone,
    ),
  );
}

void showSafeRouteAlertSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const SafeAlertBottomSheet(
      type: SafeAlertType.route,
    ),
  );
}

enum SafeAlertType { zone, route }

class SafeAlertBottomSheet extends StatelessWidget {
  final SafeAlertType type;

  const SafeAlertBottomSheet({
    Key? key,
    required this.type,
  }) : super(key: key);

  bool get isZone => type == SafeAlertType.zone;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.64,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24.r),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: 8.h),

          Container(
            width: 40.w,
            height: 4.h,
            decoration: BoxDecoration(
              color: const Color(0xFFD0CDE0),
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),

          SizedBox(height: 12.h),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: isZone
                        ? SafeColors.primary.withOpacity(0.10)
                        : const Color(0xFFFFF0E8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isZone ? Icons.shield_outlined : Icons.route_outlined,
                    color:
                        isZone ? SafeColors.primary : const Color(0xFFFF8A3D),
                    size: 21.sp,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      reausabletext(
                        isZone
                            ? context.l10n.safeZone_alertTitle
                            : context.l10n.safeRoute_alertTitle,
                        fontsize: 15,
                        fontfamily: FontFamily.interSemiBold,
                        color: Colors.black,
                      ),
                      SizedBox(height: 1.h),
                      reausabletext(
                        isZone
                            ? context.l10n.safeZone_alertSheetDesc
                            : context.l10n.safeRoute_alertSheetDesc,
                        fontsize: 9,
                        color: Colors.grey.shade600,
                        fontweight: FontWeight(600),
                        height: 1.15,
                        maxline: 2,
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Icon(
                    Icons.close,
                    color: Colors.grey.shade500,
                    size: 21.sp,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 12.h),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 10.h,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: SafeColors.border,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        reausabletext(
                            isZone
                                ? context.l10n.safeZone_activeTitle
                                : context.l10n.safeRoute_activeTitle,
                            fontsize: 9,
                            color: Colors.grey.shade600,
                            fontweight: FontWeight(600)),
                        SizedBox(height: 2.h),
                        reausabletext(
                          isZone ? "Chembur Zone" : "Mumbai Delivery Route",
                          fontsize: 13,
                          fontfamily: FontFamily.interSemiBold,
                          color: Colors.black,
                        ),
                        SizedBox(height: 2.h),
                        reausabletext(
                          isZone
                              ? context.l10n.safeZone_activeDetails(
                                  "500 m", "Chembur, Mumbai")
                              : context.l10n
                                  .safeRoute_activeDetails("12.5 km", "500 m"),
                          fontsize: 9,
                          color: Colors.grey.shade600,
                          fontweight: FontWeight(600),
                          maxline: 1,
                          textoverflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F9EE),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: reausabletext(
                      context.l10n.safety_active,
                      fontsize: 10,
                      color: const Color(0xFF1DBF73),
                      fontweight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: 5.w),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.grey.shade400,
                    size: 19.sp,
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 12.h),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: AutoFitText(
                    context.l10n.safety_recentAlerts,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: FontFamily.interSemiBold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Flexible(
                  child: GestureDetector(
                    onTap: () {},
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: AutoFitText(
                            context.l10n.common_viewAll,
                            style: TextStyle(
                              fontFamily: "geographeditwebbold",
                              fontSize: 11.sp,
                              color: SafeColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 15.sp,
                          color: SafeColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 7.h),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: 10.w,
                vertical: 4.h,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: SafeColors.border,
                ),
              ),
              child: Column(
                children: isZone
                    ? [
                        _alertTile(
                          name: "Rahul Verma",
                          status: context.l10n.safeZone_exited,
                          location: context.l10n.safeZone_nearOutsideZone(
                              "Ghatkopar", "Chembur Zone"),
                          time: appTime(DateTime(2000, 1, 1, 16, 32)),
                          ago: context.l10n.common_minutesAgo(2),
                          avatar: "https://i.pravatar.cc/150?img=12",
                          isZone: true,
                        ),
                        Divider(
                          height: 1,
                          color: SafeColors.border,
                        ),
                        _alertTile(
                          name: "Aamir Khan",
                          status: context.l10n.safeZone_exited,
                          location: context.l10n
                              .safeZone_outsideZone("Vikhroli", "Chembur Zone"),
                          time: appTime(DateTime(2000, 1, 1, 16, 45)),
                          ago: context.l10n.common_minutesAgo(5),
                          avatar: "https://i.pravatar.cc/150?img=13",
                          isZone: true,
                        ),
                      ]
                    : [
                        _alertTile(
                          name: "Aamir Khan",
                          status: context.l10n.safeRoute_deviated,
                          location: context.l10n
                              .safeRoute_deviationAt("Vikhroli", "780 m"),
                          time: appTime(DateTime(2000, 1, 1, 16, 45)),
                          ago: context.l10n.common_minutesAgo(3),
                          avatar: "https://i.pravatar.cc/150?img=13",
                          isZone: false,
                        ),
                        Divider(
                          height: 1,
                          color: SafeColors.border,
                        ),
                        _alertTile(
                          name: "Sameer Shaikh",
                          status: context.l10n.safeRoute_deviated,
                          location: context.l10n
                              .safeRoute_deviationAt("Kurla", "650 m"),
                          time: appTime(DateTime(2000, 1, 1, 16, 32)),
                          ago: context.l10n.common_minutesAgo(6),
                          avatar: "https://i.pravatar.cc/150?img=15",
                          isZone: false,
                        ),
                      ],
              ),
            ),
          ),

          SizedBox(height: 8.h),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 9.h,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: SafeColors.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38.w,
                    height: 38.w,
                    decoration: BoxDecoration(
                      color: SafeColors.primary.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.notifications_outlined,
                      color: SafeColors.primary,
                      size: 19.sp,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        reausabletext(
                          context.l10n.safety_alertSettings,
                          fontsize: 12,
                          fontfamily: FontFamily.interSemiBold,
                          color: Colors.black,
                        ),
                        SizedBox(height: 1.h),
                        reausabletext(
                          isZone
                              ? context.l10n.safeZone_alertSettingsDesc
                              : context.l10n.safeRoute_alertSettingsDesc,
                          fontsize: 9,
                          color: Colors.grey.shade600,
                          fontweight: FontWeight(600),
                          height: 1.15,
                          maxline: 2,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.grey.shade400,
                    size: 19.sp,
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 10.h),

          // ================= EDIT BUTTON =================
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: SizedBox(
              width: double.infinity,
              height: 44.h,
              child: ElevatedButton(
                onPressed: () {
                  Get.back();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafeColors.primary,
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isZone ? Icons.shield_outlined : Icons.route_outlined,
                      color: Colors.white,
                      size: 17.sp,
                    ),
                    SizedBox(width: 7.w),
                    Flexible(
                      child: AutoFitText(
                        isZone
                            ? context.l10n.safeZone_edit
                            : context.l10n.safeRoute_edit,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontFamily: FontFamily.interSemiBold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SizedBox(
            height: MediaQuery.of(context).padding.bottom + 10.h,
          ),
        ],
      ),
    );
  }

  Widget _alertTile({
    required String name,
    required String status,
    required String location,
    required String time,
    required String ago,
    required String avatar,
    required bool isZone,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 2.w,
        vertical: 8.h,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ================= AVATAR =================
          Stack(
            children: [
              CircleAvatar(
                radius: 20.r,
                backgroundImage: NetworkImage(avatar),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 15.w,
                  height: 15.w,
                  decoration: BoxDecoration(
                    color: isZone ? Colors.red : const Color(0xFFFF8A3D),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    isZone ? Icons.priority_high : Icons.alt_route,
                    color: Colors.white,
                    size: 9.sp,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(width: 10.w),

          // ================= USER DETAILS =================
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                reausabletext(
                  name,
                  fontsize: 12,
                  fontfamily: FontFamily.interSemiBold,
                  color: Colors.black,
                ),
                SizedBox(height: 1.h),
                reausabletext(
                  status,
                  fontsize: 10,
                  color: Colors.red,
                  fontweight: FontWeight.w600,
                ),
                SizedBox(height: 1.h),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 11.sp,
                      color: Colors.grey.shade600,
                    ),
                    SizedBox(width: 2.w),
                    Flexible(
                      child: reausabletext(
                        location,
                        fontsize: 9,
                        color: Colors.grey.shade600,
                        fontweight: FontWeight(600),
                        maxline: 1,
                        textoverflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(width: 6.w),

          // ================= TIME =================
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              reausabletext(
                time,
                fontsize: 10,
                color: Colors.grey.shade600,
              ),
              SizedBox(height: 1.h),
              reausabletext(
                ago,
                fontsize: 9,
                color: Colors.red,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shared Rapido-style fixed center pin used by Safe Zone, Safe Route, and Safe Combo.
class SafeRapidoCenterPin extends StatelessWidget {
  final Color color;
  final Color stemColor;
  final double topPadding;
  final double bottomPadding;
  final bool isMoving;

  const SafeRapidoCenterPin({
    super.key,
    required this.color,
    required this.stemColor,
    this.topPadding = 0,
    required this.bottomPadding,
    required this.isMoving,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Padding(
        padding: EdgeInsets.only(top: topPadding, bottom: bottomPadding),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            transform: Matrix4.translationValues(
              0,
              isMoving ? -10.h : 0,
              0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30.w,
                  height: 30.w,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 8.w,
                      height: 8.w,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 3.w,
                  height: 10.h,
                  decoration: BoxDecoration(
                    color: stemColor,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                Container(
                  width: isMoving ? 8.w : 12.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Formats a stored `'HH:mm'` (24-hour) string into `'hh:mm AM/PM'` for display.
/// Leaves the underlying API/DB `'HH:mm'` format unchanged.
String formatSafeTime12h(String? rawTime) {
  final t = (rawTime ?? '').trim();
  if (t.isEmpty) return '';
  final upper = t.toUpperCase();
  if (upper.endsWith('AM') || upper.endsWith('PM')) return t;
  final parts = t.split(':');
  if (parts.length < 2) return t;
  final h24 = int.tryParse(parts[0].trim());
  final m = int.tryParse(parts[1].trim());
  if (h24 == null || m == null || h24 < 0 || h24 > 23 || m < 0 || m > 59) {
    return t;
  }
  final period = h24 >= 12 ? 'PM' : 'AM';
  final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
  return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
}

/// Formats a start/end `'HH:mm'` pair using Combo Zone's exact `'hh:mm AM/PM – hh:mm AM/PM'` style.
String formatSafeTimeRange12h(String? start, String? end) {
  return '${formatSafeTime12h(start)} – ${formatSafeTime12h(end)}';
}

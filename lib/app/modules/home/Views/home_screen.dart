import 'dart:async';
import 'dart:io';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Core/values/utility.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/NotificationServices.dart';
import 'package:fgtracker/app/Data/Services/PermissionGuard.dart';
import 'package:fgtracker/app/Data/Services/Share/app_share_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Dashboard_Service.dart';
import 'package:fgtracker/app/Data/Services/local_banner_service.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/global_widget/crown_icon.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Group/controller/JoinGroup_Controller.dart';
import 'package:fgtracker/app/modules/Messages/Controller/ForwardMessageController.dart';
import 'package:fgtracker/app/modules/Track/Controller/GroupTrackController.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/app/modules/home/Home_Widget/bannerUi.dart';
import 'package:fgtracker/app/modules/home/Views/LiveStatus/StatsGrid.dart';
import 'package:fgtracker/app/modules/home/Views/bottom_actions_bar.dart';
import 'package:fgtracker/app/modules/home/Views/quick_actions_section.dart';
import 'package:fgtracker/app/modules/home/Views/sidemenu.dart';
import 'package:fgtracker/app/modules/home/Views/support_feedback_screen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/widgets/Appbar.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:upgrader/upgrader.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  final groupController = Get.put(GroupController());
  final controller = Get.put(HomeController());
  final joinGroupController = Get.put(JoinGroupController());
  final trackingController = Get.put(GroupTrackingController());

  final GlobalKey<ScaffoldState> _scaffoldKey =
  GlobalKey<ScaffoldState>();

  final firebaseNotificationServices notificationServices =
  firebaseNotificationServices();

  bool _isPermissionCheckRunning = false;
  final ValueNotifier<Offset?> _supportCircleOffset =
      ValueNotifier<Offset?>(null);
  final ValueNotifier<bool> _supportCirclePressed =
      ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    LocalBannerService.pickInProgress.addListener(_onBannerPickChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      notificationServices.setupInteractMessage(context);

      CallKitService.instance.markAppReady();

      await _checkLocationPermission();

      if (mounted) {
        _initializeHomeServices();
      }
    });
  }

  Future<void> _checkLocationPermission() async {
    if (!mounted || _isPermissionCheckRunning) return;

    _isPermissionCheckRunning = true;

    try {
      await PermissionGuard.checkAndRequestAllPermissions(
        context,
        autoFetchLocation: true,
      );
    } catch (e) {
      AppLog.d('Location permission check error: $e');
    } finally {
      _isPermissionCheckRunning = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (LocalBannerService.pickInProgress.value) return;
      _checkLocationPermission();
    }
  }

  void _onBannerPickChanged() {
    if (!LocalBannerService.pickInProgress.value && mounted) {
      _checkLocationPermission();
    }
  }

  Future<void> _initializeHomeServices() async {
    final bool fastShareIos =
        Platform.isIOS && AppShareService.instance.hasPendingShare;
    if (fastShareIos) {
      unawaited(AppShareService.instance.consumePendingOnHomeReady());
    }

    await trackingController.loadLocationSharing();

    await SocketService.instance.init(ConstRes.socketUrl);

    trackingController.initializeLocation();

    if (!fastShareIos) {
      await AppShareService.instance.consumePendingOnHomeReady();
    }

    unawaited(ForwardMessageController.preWarm());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LocalBannerService.pickInProgress.removeListener(_onBannerPickChanged);
    _supportCircleOffset.dispose();
    _supportCirclePressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UpgradeAlert(
      child: Obx(
            () {
          final bool hasInitError =
              controller.InitializeResponeMessage.value.trim().isNotEmpty;

          return Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: const Color(0xFFF4F6FC),
            key: _scaffoldKey,
            drawer: Sidemenu(scaffoldKey: _scaffoldKey),
            appBar: hasInitError
                ? null
                : HomeAppBar(
              scaffoldKey: _scaffoldKey,
              controller: controller,
              trackingController: trackingController,
            ),
            body: hasInitError
                ? LostinternetConnection(
              retry: () async {
                controller.init();
              },
              messgae: controller.InitializeResponeMessage.value,
            )
                : LayoutBuilder(
              builder: (context, constraints) {
                const double circleSize = 58.0;
                const double edgePadding = 12.0;
                final double maxLeft =
                    (constraints.maxWidth - circleSize - edgePadding)
                        .clamp(edgePadding, double.infinity);
                final double maxTop =
                    (constraints.maxHeight - circleSize - edgePadding)
                        .clamp(edgePadding, double.infinity);

                return Stack(
                  children: [
                    RepaintBoundary(
                      child: RefreshIndicator(
                        onRefresh: () async {
                          controller.init();
                          SocketDashboardService.instance.requestGroupCount();
                          SocketService.instance.requestGroupCount();
                          SocketService.instance.requestNotificationMarkers();
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          child: ListView(
                            padding: EdgeInsets.only(bottom: 8.h),
                            children: [
                              BannerUi(),
                              const StatsGrid(),
                              SizedBox(height: 10.h),
                              _UpgradeToPremiumCard(
                                onReturned: () {
                                  if (!mounted) return;
                                  controller.init();
                                },
                              ),
                              SizedBox(height: 12.h),
                              QuickActionsSection(),
                              SizedBox(height: 4.h),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<Offset?>(
                      valueListenable: _supportCircleOffset,
                      builder: (context, pos, child) {
                        final double currentLeft =
                            (pos?.dx ?? maxLeft).clamp(edgePadding, maxLeft);
                        final double currentTop =
                            (pos?.dy ?? maxTop).clamp(edgePadding, maxTop);

                        return Positioned(
                          left: currentLeft,
                          top: currentTop,
                          child: GestureDetector(
                            key: const Key('home_support_floating_button'),
                            behavior: HitTestBehavior.opaque,
                            dragStartBehavior: DragStartBehavior.down,
                            onPanDown: (_) =>
                                _supportCirclePressed.value = true,
                            onPanStart: (_) =>
                                _supportCirclePressed.value = true,
                            onPanUpdate: (details) {
                              final current = _supportCircleOffset.value ??
                                  Offset(maxLeft, maxTop);
                              _supportCircleOffset.value = Offset(
                                (current.dx + details.delta.dx)
                                    .clamp(edgePadding, maxLeft),
                                (current.dy + details.delta.dy)
                                    .clamp(edgePadding, maxTop),
                              );
                            },
                            onPanEnd: (_) =>
                                _supportCirclePressed.value = false,
                            onPanCancel: () =>
                                _supportCirclePressed.value = false,
                            onTap: () {
                              _supportCirclePressed.value = false;
                              HapticFeedback.lightImpact();
                              showSupportPopup(context);
                            },
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _supportCirclePressed,
                              builder: (_, pressed, innerChild) {
                                return AnimatedScale(
                                  scale: pressed ? 0.92 : 1.0,
                                  duration: const Duration(milliseconds: 90),
                                  curve: Curves.easeOut,
                                  child: innerChild,
                                );
                              },
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: RepaintBoundary(
                        child: _buildFloatingSupportCircle(context),
                      ),
                    ),
                  ],
                );
              },
            ),
            bottomNavigationBar: hasInitError
                ? null
                : BottomActionsBar(
              groupController: groupController,
              joinGroupController: joinGroupController,
            ),
          );
        },
      ),
    );
  }

  Widget _buildFloatingSupportCircle(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.support_menuTitle,
      child: Tooltip(
        message: context.l10n.support_menuTitle,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF5D47F1).withValues(alpha: 0.18),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF312E81), Color(0xFF5B45F8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: Colors.white, width: 2.4),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF312E81).withValues(alpha: 0.36),
                      blurRadius: 16,
                      spreadRadius: 1,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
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

class _UpgradeToPremiumCard extends StatelessWidget {
  final VoidCallback? onReturned;

  const _UpgradeToPremiumCard({this.onReturned});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Get.toNamed(Routes.packagePricing);
        onReturned?.call();
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF5B45F8),
              Color(0xFF7E64FF),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(8.r),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5B45F8).withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: CrownIcon(
                  width: 22.w,
                  height: 16.h,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.home_upgradeToPremium,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    context.l10n.home_upgradeSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 9.5.sp,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.home_viewPlans,
                    style: TextStyle(
                      fontFamily: FontFamily.interSemiBold,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF5B45F8),
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: const Color(0xFF5B45F8),
                    size: 13.sp,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
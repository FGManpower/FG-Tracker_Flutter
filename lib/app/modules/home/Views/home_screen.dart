import 'dart:async';
import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Core/util/route_animation_helper.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/utility.dart';
import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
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
import 'package:fgtracker/app/modules/Messages/Controller/newChat_controller.dart';
import 'package:fgtracker/app/modules/Notification/Controller/Notification_Controller.dart';
import 'package:fgtracker/app/modules/status/controller/status_feed_controller.dart';
import 'package:fgtracker/app/modules/Track/Controller/GroupTrackController.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/app/modules/home/Home_Widget/bannerUi.dart';
import 'package:fgtracker/app/modules/home/Views/LiveStatus/StatsGrid.dart';
import 'package:fgtracker/app/modules/home/Views/bottom_actions_bar.dart';
import 'package:fgtracker/app/modules/home/Views/quick_actions_section.dart';
import 'package:fgtracker/app/modules/home/Views/service_coach_mark_overlay.dart';
import 'package:fgtracker/app/modules/home/Views/sidemenu.dart';
import 'package:fgtracker/app/modules/home/Views/support_feedback_screen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/widgets/Appbar.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:upgrader/upgrader.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, RouteAware {
  final groupController = Get.isRegistered<GroupController>()
      ? Get.find<GroupController>()
      : Get.put(GroupController(deferInitialLoad: true));
  final controller = Get.isRegistered<HomeController>()
      ? Get.find<HomeController>()
      : Get.put(HomeController(deferInitialLoad: true));
  final joinGroupController = Get.put(JoinGroupController());
  final trackingController = Get.put(GroupTrackingController());
  final notificationController = Get.isRegistered<NotificationController>()
      ? Get.find<NotificationController>()
      : Get.put(NotificationController(deferInitialLoad: true));

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final firebaseNotificationServices notificationServices =
      firebaseNotificationServices();

  final ValueNotifier<bool> _postTransitionReady = ValueNotifier<bool>(false);
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _avatarKey = GlobalKey();
  final GlobalKey _locationStatusKey = GlobalKey();
  final GlobalKey _notificationBellKey = GlobalKey();
  final GlobalKey _bannerKey = GlobalKey();
  final GlobalKey _statsGridKey = GlobalKey();
  final GlobalKey _upgradeCardKey = GlobalKey();
  final GlobalKey _quickActionsKey = GlobalKey();
  final List<GlobalKey> _serviceKeys = List.generate(6, (_) => GlobalKey());
  final GlobalKey _joinGroupKey = GlobalKey();
  final GlobalKey _createGroupKey = GlobalKey();
  final GlobalKey _supportButtonKey = GlobalKey();
  VoidCallback? _cancelTransitionHook;
  Timer? _phaseTwoTimer;
  Timer? _phaseThreeTimer;
  Timer? _coachMarkTimer;
  OverlayEntry? _coachMarkEntry;
  ModalRoute<void>? _subscribedRoute;
  bool _transitionHookAttached = false;
  bool _isPermissionCheckRunning = false;
  bool _isCoachMarkVisible = false;

  @override
  void initState() {
    super.initState();

    // Ensure any keyboard left open by Login / OTP / Registration closes at
    // once rather than fighting the Home screen entrance transition.
    FocusManager.instance.primaryFocus?.unfocus();

    WidgetsBinding.instance.addObserver(this);
    LocalBannerService.pickInProgress.addListener(_onBannerPickChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        appRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
    if (!_transitionHookAttached) {
      _transitionHookAttached = true;
      _cancelTransitionHook = runAfterRouteTransition(
        context,
        _onRouteTransitionCompleted,
      );
    }
  }

  @override
  void didPushNext() {
    _coachMarkTimer?.cancel();
    _removeCoachMark();
  }

  @override
  void didPopNext() {
    _scheduleCoachMarkCheck();
    if (mounted) {
      notificationServices.consumePendingNotificationIfReady(context);
    }
  }

  @override
  void didPop() {
    _coachMarkTimer?.cancel();
    _removeCoachMark();
  }

  void _onRouteTransitionCompleted() {
    if (!mounted) return;
    _postTransitionReady.value = true;

    final bool launchingFromNotif =
        firebaseNotificationServices.pendingInitialMessage != null;
    notificationServices.setupInteractMessage(context);
    CallKitService.instance.markAppReady();

    controller.startDeferredInit(includeChatAndLinks: false);
    notificationController.ensureInitialLoadStarted();

    _phaseTwoTimer = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      groupController.ensureCachedGroupsLoaded();
      _initializeHomeServices();
    });

    _phaseThreeTimer = Timer(const Duration(milliseconds: 360), () async {
      if (!mounted) return;
      if (!launchingFromNotif && ModalRoute.of(context)?.isCurrent == true) {
        await _checkLocationPermission();
      }
      if (!mounted) return;
      _scheduleCoachMarkCheck();
      if (AppDataSettings.backgroundPreload.value) {
        unawaited(ForwardMessageController.preWarm());
        unawaited(NewChatController.preWarm());
        if (Get.isRegistered<StatusFeedController>()) {
          unawaited(Get.find<StatusFeedController>().refreshAll());
        }
      }
    });
  }

  Future<void> _checkLocationPermission() async {
    if (!mounted || _isPermissionCheckRunning) return;
    if (PermissionGuard.isCallOrWalkieActive) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;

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
    if (LocalBannerService.pickInProgress.value) {
      _coachMarkTimer?.cancel();
      _removeCoachMark();
      return;
    }
    if (mounted) {
      _checkLocationPermission();
      _scheduleCoachMarkCheck();
    }
  }

  void _scheduleCoachMarkCheck() {
    _coachMarkTimer?.cancel();
    if (!mounted || _isCoachMarkVisible) return;
    _coachMarkTimer = Timer(const Duration(milliseconds: 500), () {
      _tryShowServiceCoachMark();
    });
  }

  bool _canShowCoachMarkNow() {
    if (!mounted || _isCoachMarkVisible) return false;
    if (controller.InitializeResponeMessage.value.trim().isNotEmpty) {
      return false;
    }
    if (_isPermissionCheckRunning || PermissionGuard.isCallOrWalkieActive) {
      return false;
    }
    if (LocalBannerService.pickInProgress.value) return false;
    if (_scaffoldKey.currentState?.isDrawerOpen == true) return false;
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    return true;
  }

  Future<String> _getCurrentVersionBuild() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final ver = info.version.trim();
      final build = info.buildNumber.trim();
      if (ver.isNotEmpty) {
        return build.isNotEmpty ? '$ver+$build' : ver;
      }
    } catch (_) {}
    return ConstRes.appVersion;
  }

  bool _isKeyVisible(GlobalKey key, {bool requireFullyOnScreen = false}) {
    final ctx = key.currentContext;
    if (ctx == null || !ctx.mounted) return false;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return false;
    if (ro.size.width <= 0 || ro.size.height <= 0) return false;
    if (requireFullyOnScreen && mounted) {
      final pos = ro.localToGlobal(Offset.zero);
      final screenW = MediaQuery.sizeOf(context).width;
      if (pos.dx < 0 || pos.dx + ro.size.width > screenW) return false;
    }
    return true;
  }

  List<ServiceCoachStep> _buildVisibleTourSteps(AppLocalizations l10n) {
    final bool bannerReady =
        !(controller.isLoadingBanners.value && controller.bannerList.isEmpty);

    final candidates = <({ServiceCoachStep step, bool available})>[
      (
        step: ServiceCoachStep(
          targetKey: _avatarKey,
          title: l10n.home_coachMenuTitle,
          message: l10n.home_coachMenuMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_avatarKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _locationStatusKey,
          title: l10n.home_coachLocationTitle,
          message: l10n.home_coachLocationMsg,
          shape: ServiceCoachShape.roundedRect,
        ),
        available: _isKeyVisible(_locationStatusKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _notificationBellKey,
          title: l10n.home_coachNotificationsTitle,
          message: l10n.home_coachNotificationsMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_notificationBellKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _bannerKey,
          title: l10n.home_coachBannerTitle,
          message: l10n.home_coachBannerMsg,
          shape: ServiceCoachShape.roundedRect,
        ),
        available: bannerReady && _isKeyVisible(_bannerKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _statsGridKey,
          title: l10n.home_coachStatsTitle,
          message: l10n.home_coachStatsMsg,
          shape: ServiceCoachShape.roundedRect,
        ),
        available: _isKeyVisible(_statsGridKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _upgradeCardKey,
          title: l10n.home_upgradeToPremium,
          message: l10n.home_coachUpgradeMsg,
          shape: ServiceCoachShape.roundedRect,
        ),
        available: _isKeyVisible(_upgradeCardKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _serviceKeys[0],
          title: l10n.home_actionSafeKids,
          message: l10n.home_coachSafeKidsMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_serviceKeys[0]),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _serviceKeys[1],
          title: l10n.home_actionChatting,
          message: l10n.home_coachChattingMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_serviceKeys[1]),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _serviceKeys[2],
          title: l10n.home_actionTracking,
          message: l10n.home_coachTrackingMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_serviceKeys[2]),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _serviceKeys[3],
          title: l10n.home_actionWalkieTalkie,
          message: l10n.home_coachWalkieTalkieMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_serviceKeys[3]),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _serviceKeys[4],
          title: l10n.home_actionAttendance,
          message: l10n.home_coachAttendanceMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_serviceKeys[4]),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _serviceKeys[5],
          title: l10n.home_actionSafeZone,
          message: l10n.home_coachSafeZoneMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_serviceKeys[5]),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _joinGroupKey,
          title: l10n.home_joinGroup,
          message: l10n.home_coachJoinGroupMsg,
          shape: ServiceCoachShape.roundedRect,
        ),
        available: _isKeyVisible(_joinGroupKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _createGroupKey,
          title: l10n.home_createGroup,
          message: l10n.home_coachCreateGroupMsg,
          shape: ServiceCoachShape.roundedRect,
        ),
        available: _isKeyVisible(_createGroupKey),
      ),
      (
        step: ServiceCoachStep(
          targetKey: _supportButtonKey,
          title: l10n.home_coachSupportTitle,
          message: l10n.home_coachSupportMsg,
          shape: ServiceCoachShape.circle,
        ),
        available: _isKeyVisible(_supportButtonKey, requireFullyOnScreen: true),
      ),
    ];

    return [
      for (final item in candidates)
        if (item.available) item.step,
    ];
  }

  Future<void> _tryShowServiceCoachMark() async {
    if (!_canShowCoachMarkNow()) return;

    final String currentVersionBuild = await _getCurrentVersionBuild();
    final String? savedVersion =
        Global.storageServices.get(PrefConst.homeFullTourCoachMarkVersion);
    if (!ServiceCoachMarkOverlay.shouldShowTour(
          savedVersion: savedVersion,
          currentVersion: currentVersionBuild,
        ) ||
        !_canShowCoachMarkNow()) {
      return;
    }

    if (!mounted) return;
    final List<ServiceCoachStep> steps = _buildVisibleTourSteps(context.l10n);
    if (steps.isEmpty) return;

    final BuildContext? firstCtx = steps.first.targetKey.currentContext;
    if (firstCtx != null &&
        firstCtx.mounted &&
        Scrollable.maybeOf(firstCtx) != null) {
      final RenderObject? ro = firstCtx.findRenderObject();
      if (ro is RenderBox && ro.hasSize && mounted) {
        final MediaQueryData mq = MediaQuery.of(context);
        final Offset pos = ro.localToGlobal(Offset.zero);
        final double safeTop = mq.padding.top + kToolbarHeight + 8.0;
        final double safeBottom = mq.size.height - mq.padding.bottom - 80.0;
        if (pos.dy < safeTop || pos.dy + ro.size.height > safeBottom) {
          await Scrollable.ensureVisible(
            firstCtx,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: 0.5,
          );
          if (!mounted || !_canShowCoachMarkNow()) return;
        }
      }
    }

    if (!mounted) return;
    final OverlayState? overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    Future<void> completeTour() async {
      await Global.storageServices.setString(
        PrefConst.homeFullTourCoachMarkVersion,
        currentVersionBuild,
      );
      _removeCoachMark();
    }

    _coachMarkEntry = OverlayEntry(
      builder: (overlayContext) {
        final l10n = overlayContext.l10n;
        return ServiceCoachMarkOverlay(
          steps: steps,
          backLabel: l10n.common_back,
          nextLabel: l10n.common_next,
          doneLabel: l10n.common_done,
          skipLabel: l10n.intro_skip,
          layoutTrigger: _scrollController,
          onDone: completeTour,
          onSkip: completeTour,
        );
      },
    );

    overlay.insert(_coachMarkEntry!);
    if (mounted) {
      setState(() {
        _isCoachMarkVisible = true;
      });
    }
  }

  void _removeCoachMark() {
    _coachMarkEntry?.remove();
    _coachMarkEntry = null;
    if (!_isCoachMarkVisible) return;
    _isCoachMarkVisible = false;
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  void deactivate() {
    _coachMarkTimer?.cancel();
    _coachMarkEntry?.remove();
    _coachMarkEntry = null;
    _isCoachMarkVisible = false;
    super.deactivate();
  }

  Future<void> _initializeHomeServices() async {
    final bool fastShareIos =
        Platform.isIOS && AppShareService.instance.hasPendingShare;
    if (fastShareIos) {
      unawaited(AppShareService.instance.consumePendingOnHomeReady());
    }

    // Initialize socket & share intake immediately without blocking on the
    // location-sharing API call (important on slow 2G/3G networks).
    unawaited(SocketService.instance.init(ConstRes.socketUrl));

    unawaited(
      trackingController.loadLocationSharing().then((_) {
        if (trackingController.isLocationSharing.value) {
          trackingController.initializeLocation();
        }
      }),
    );

    if (!fastShareIos) {
      await AppShareService.instance.consumePendingOnHomeReady();
    }

    controller.initChatAndDeepLinks();
  }

  @override
  void dispose() {
    _cancelTransitionHook?.call();
    _phaseTwoTimer?.cancel();
    _phaseThreeTimer?.cancel();
    _coachMarkTimer?.cancel();
    _removeCoachMark();
    if (_subscribedRoute != null) {
      appRouteObserver.unsubscribe(this);
      _subscribedRoute = null;
    }
    _scrollController.dispose();
    _postTransitionReady.dispose();
    WidgetsBinding.instance.removeObserver(this);
    LocalBannerService.pickInProgress.removeListener(_onBannerPickChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () {
        final bool hasInitError =
            controller.InitializeResponeMessage.value.trim().isNotEmpty;

        return PopScope(
          canPop: !_isCoachMarkVisible,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _isCoachMarkVisible) {
              _removeCoachMark();
            }
          },
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: const Color(0xFFF4F6FC),
            key: _scaffoldKey,
            onDrawerChanged: (isOpened) {
              if (isOpened) {
                _coachMarkTimer?.cancel();
                _removeCoachMark();
              } else {
                _scheduleCoachMarkCheck();
              }
            },
            drawer: Sidemenu(scaffoldKey: _scaffoldKey),
            appBar: hasInitError
                ? null
                : HomeAppBar(
                    scaffoldKey: _scaffoldKey,
                    controller: controller,
                    trackingController: trackingController,
                    avatarKey: _avatarKey,
                    locationStatusKey: _locationStatusKey,
                    notificationBellKey: _notificationBellKey,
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
                      return Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          RepaintBoundary(
                            child: RefreshIndicator(
                              onRefresh: () async {
                                controller.init();
                                SocketDashboardService.instance
                                    .requestGroupCount();
                                SocketService.instance.requestGroupCount();
                                SocketService.instance
                                    .requestNotificationMarkers();
                              },
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16.w),
                                child: ListView(
                                  controller: _scrollController,
                                  padding: EdgeInsets.only(bottom: 8.h),
                                  children: [
                                    BannerUi(key: _bannerKey),
                                    StatsGrid(key: _statsGridKey),
                                    SizedBox(height: 10.h),
                                    _UpgradeToPremiumCard(
                                      key: _upgradeCardKey,
                                      onReturned: () {
                                        if (!mounted) return;
                                        controller.init();
                                      },
                                    ),
                                    SizedBox(height: 12.h),
                                    QuickActionsSection(
                                      key: _quickActionsKey,
                                      serviceKeys: _serviceKeys,
                                    ),
                                    SizedBox(height: 4.h),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          ValueListenableBuilder<bool>(
                            valueListenable: _postTransitionReady,
                            builder: (context, ready, _) {
                              if (!ready) return const SizedBox.shrink();
                              return UpgradeAlert(
                                child: const SizedBox.shrink(),
                              );
                            },
                          ),
                          _SupportFloatingButton(
                            buttonKey: _supportButtonKey,
                            maxWidth: constraints.maxWidth,
                            maxHeight: constraints.maxHeight,
                            onOpenSupport: () => showSupportPopup(context),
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
                    joinGroupKey: _joinGroupKey,
                    createGroupKey: _createGroupKey,
                  ),
          ),
        );
      },
    );
  }
}

class _SupportFloatingButton extends StatefulWidget {
  final GlobalKey? buttonKey;
  final double maxWidth;
  final double maxHeight;
  final Future<void> Function() onOpenSupport;

  const _SupportFloatingButton({
    this.buttonKey,
    required this.maxWidth,
    required this.maxHeight,
    required this.onOpenSupport,
  });

  @override
  State<_SupportFloatingButton> createState() => _SupportFloatingButtonState();
}

class _SupportFloatingButtonState extends State<_SupportFloatingButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const double _circleSize = 58.0;
  static const double _edgePadding = 12.0;
  static const double _hiddenFraction = 0.67;
  static const double _edgePushThreshold = 8.0;
  static const double _edgeFlickVelocity = 240.0;

  late final AnimationController _hideController;
  late final Animation<double> _hideCurve;

  late final ValueNotifier<Offset> _expandedOffset;
  final ValueNotifier<double?> _dragRawDx = ValueNotifier<double?>(null);

  Timer? _autoHideTimer;

  bool _isHidden = false;
  bool _dockedOnLeft = false;
  bool _isDragging = false;
  bool _isSupportOpen = false;
  bool _userKeptOut = false;
  bool _wasInBackground = false;
  double? _dragStartDx;

  double get _maxLeft => (widget.maxWidth - _circleSize - _edgePadding)
      .clamp(_edgePadding, double.infinity);

  double get _maxTop => (widget.maxHeight - _circleSize - _edgePadding)
      .clamp(_edgePadding, double.infinity);

  double get _leftHiddenX => -(_circleSize * _hiddenFraction);

  double get _rightHiddenX =>
      widget.maxWidth - (_circleSize * (1.0 - _hiddenFraction));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _hideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _hideCurve = CurvedAnimation(
      parent: _hideController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeOut,
    );

    _expandedOffset = ValueNotifier<Offset>(Offset(_maxLeft, _maxTop));
    _startAutoHideTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasInBackground = true;
      return;
    }

    if (state == AppLifecycleState.resumed && _wasInBackground) {
      _wasInBackground = false;
      if (!mounted ||
          LocalBannerService.pickInProgress.value ||
          _isSupportOpen ||
          _isDragging) {
        return;
      }
      _autoHideTimer?.cancel();
      _userKeptOut = false;
      _isHidden = false;
      _hideController.reverse();
      _startAutoHideTimer();
    }
  }

  @override
  void didUpdateWidget(covariant _SupportFloatingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maxWidth != widget.maxWidth ||
        oldWidget.maxHeight != widget.maxHeight) {
      final current = _expandedOffset.value;
      _expandedOffset.value = Offset(
        current.dx.clamp(_edgePadding, _maxLeft),
        current.dy.clamp(_edgePadding, _maxTop),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoHideTimer?.cancel();
    _hideController.dispose();
    _expandedOffset.dispose();
    _dragRawDx.dispose();
    super.dispose();
  }

  void _startAutoHideTimer() {
    _autoHideTimer?.cancel();
    if (_userKeptOut || _isSupportOpen || _isDragging) return;
    _autoHideTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted || _userKeptOut || _isSupportOpen || _isDragging) return;
      _enterHiddenState();
    });
  }

  void _enterHiddenState({bool? dockedOnLeft, double initialProgress = 0.0}) {
    final expanded = _expandedOffset.value;
    _dockedOnLeft = dockedOnLeft ??
        ((expanded.dx + _circleSize / 2) < (widget.maxWidth / 2));
    if (dockedOnLeft != null) {
      _expandedOffset.value = Offset(
        dockedOnLeft ? _edgePadding : _maxLeft,
        expanded.dy,
      );
    }
    _userKeptOut = false;
    _isHidden = true;
    if (initialProgress > 0.0) {
      _hideController.value = initialProgress.clamp(0.0, 1.0);
    }
    _hideController.forward();
  }

  double _manualHideProgressForX(double rawDx) {
    if (rawDx < _edgePadding) {
      final double span =
          (_edgePadding - _leftHiddenX).clamp(1.0, double.infinity);
      return ((_edgePadding - rawDx) / span).clamp(0.0, 1.0);
    }
    if (rawDx > _maxLeft) {
      final double span =
          (_rightHiddenX - _maxLeft).clamp(1.0, double.infinity);
      return ((rawDx - _maxLeft) / span).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  double _currentRenderedLeft(double expandedLeft) {
    final double hiddenLeft = _dockedOnLeft ? _leftHiddenX : _rightHiddenX;
    return lerpDouble(expandedLeft, hiddenLeft, _hideCurve.value)!;
  }

  void _handlePanStart() {
    _isDragging = true;
    _autoHideTimer?.cancel();

    if (_isHidden) {
      final double currentVisibleX =
          _currentRenderedLeft(_expandedOffset.value.dx)
              .clamp(_edgePadding, _maxLeft);
      _expandedOffset.value = Offset(currentVisibleX, _expandedOffset.value.dy);
      _isHidden = false;
      _userKeptOut = true;
      _hideController.reverse();
    }

    _dragStartDx = _expandedOffset.value.dx;
    _dragRawDx.value = _expandedOffset.value.dx;
  }

  void _handlePanEnd(DragEndDetails details) {
    final double rawDx = _dragRawDx.value ?? _expandedOffset.value.dx;
    final double startDx = _dragStartDx ?? rawDx;
    final double vx = details.velocity.pixelsPerSecond.dx;

    _isDragging = false;
    _dragRawDx.value = null;
    _dragStartDx = null;

    if (!_isSupportOpen) {
      final bool pushLeft = rawDx <= _edgePadding - _edgePushThreshold;
      final bool flickLeft = startDx <= _edgePadding + 36.0 &&
          rawDx <= _edgePadding + 48.0 &&
          vx < -_edgeFlickVelocity;
      if (pushLeft || flickLeft) {
        _enterHiddenState(
          dockedOnLeft: true,
          initialProgress: _manualHideProgressForX(rawDx),
        );
        return;
      }

      final bool pushRight = rawDx >= _maxLeft + _edgePushThreshold;
      final bool flickRight = startDx >= _maxLeft - 36.0 &&
          rawDx >= _maxLeft - 48.0 &&
          vx > _edgeFlickVelocity;
      if (pushRight || flickRight) {
        _enterHiddenState(
          dockedOnLeft: false,
          initialProgress: _manualHideProgressForX(rawDx),
        );
        return;
      }
    }

    final current = _expandedOffset.value;
    _dockedOnLeft = (current.dx + _circleSize / 2) < (widget.maxWidth / 2);
    _userKeptOut = true;
  }

  void _handlePanCancel() {
    if (!_isDragging) return;
    _isDragging = false;
    _dragRawDx.value = null;
    _dragStartDx = null;
    final current = _expandedOffset.value;
    _dockedOnLeft = (current.dx + _circleSize / 2) < (widget.maxWidth / 2);
    if (!_userKeptOut && !_isSupportOpen) {
      _startAutoHideTimer();
    }
  }

  Future<void> _handleTap() async {
    HapticFeedback.lightImpact();

    // Hidden greyish tap: bring it out and leave it under user control.
    if (_isHidden) {
      _autoHideTimer?.cancel();
      _isHidden = false;
      _userKeptOut = true;
      _hideController.reverse();
      return;
    }

    // Expanded tap: keep open until user closes Support himself.
    _autoHideTimer?.cancel();
    _isSupportOpen = true;
    try {
      await widget.onOpenSupport();
    } finally {
      if (mounted) {
        _isSupportOpen = false;
        _isHidden = false;
        _hideController.value = 0.0;
        if (!_userKeptOut) {
          _startAutoHideTimer();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String semanticLabel = context.l10n.support_menuTitle;

    return AnimatedBuilder(
      animation: Listenable.merge(
        [_hideController, _expandedOffset, _dragRawDx],
      ),
      builder: (context, _) {
        final Offset expanded = _expandedOffset.value;
        final double? rawDragDx = _isDragging ? _dragRawDx.value : null;
        final double manualHideT =
            rawDragDx != null ? _manualHideProgressForX(rawDragDx) : 0.0;
        final double renderedLeft = (rawDragDx != null &&
                (rawDragDx < _edgePadding || rawDragDx > _maxLeft))
            ? rawDragDx
            : _currentRenderedLeft(expanded.dx);
        final double renderedTop = expanded.dy.clamp(_edgePadding, _maxTop);
        final double hideT =
            _hideCurve.value > manualHideT ? _hideCurve.value : manualHideT;

        final double opacity = lerpDouble(1.0, 0.62, hideT)!;
        final Color topColor = Color.lerp(
          const Color(0xFF312E81),
          const Color(0xFF94A3B8),
          hideT,
        )!;
        final Color bottomColor = Color.lerp(
          const Color(0xFF5B45F8),
          const Color(0xFF64748B),
          hideT,
        )!;
        final double haloAlpha = lerpDouble(0.18, 0.0, hideT)!;
        final double shadowAlpha = lerpDouble(0.36, 0.10, hideT)!;
        final double dotScale = (1.0 - hideT * 1.4).clamp(0.0, 1.0);

        return Positioned(
          left: renderedLeft,
          top: renderedTop,
          child: RepaintBoundary(
            child: GestureDetector(
              key:
                  widget.buttonKey ?? const Key('home_support_floating_button'),
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onPanStart: (_) => _handlePanStart(),
              onPanUpdate: (details) {
                final cur = _expandedOffset.value;
                final double nextRawDx =
                    ((_dragRawDx.value ?? cur.dx) + details.delta.dx)
                        .clamp(_leftHiddenX, _rightHiddenX);
                _dragRawDx.value = nextRawDx;
                _expandedOffset.value = Offset(
                  nextRawDx.clamp(_edgePadding, _maxLeft),
                  (cur.dy + details.delta.dy).clamp(_edgePadding, _maxTop),
                );
              },
              onPanEnd: _handlePanEnd,
              onPanCancel: _handlePanCancel,
              onTap: _handleTap,
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Semantics(
                  button: true,
                  label: semanticLabel,
                  child: Tooltip(
                    message: semanticLabel,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF5D47F1)
                            .withValues(alpha: haloAlpha),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [topColor, bottomColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(
                                    alpha: lerpDouble(1.0, 0.78, hideT)!),
                                width: 2.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      topColor.withValues(alpha: shadowAlpha),
                                  blurRadius: lerpDouble(16.0, 8.0, hideT)!,
                                  spreadRadius: lerpDouble(1.0, 0.0, hideT)!,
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
                          if (dotScale > 0.05)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Transform.scale(
                                scale: dotScale,
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF22C55E),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _UpgradeToPremiumCard extends StatelessWidget {
  final VoidCallback? onReturned;

  const _UpgradeToPremiumCard({super.key, this.onReturned});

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

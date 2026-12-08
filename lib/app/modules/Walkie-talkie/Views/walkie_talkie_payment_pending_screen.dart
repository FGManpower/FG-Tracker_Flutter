import 'dart:math' as math;
import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/Data/Repositories/walkie_plan_repo.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Razorpay/Controller/razorpay_payment_controller.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Razorpay/Model/razorpay_payment_model.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_failed_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_plan_details.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Utils/walkie_plan_l10n.dart';
import 'package:fgtracker/l10n/l10n.dart';

class WalkieTalkiePaymentPendingScreen extends StatefulWidget {
  final bool isTeam;
  final String planTitle;
  final int? memberCount;
  final num? amountPaid;
  final String? transactionTime;
  final String? orderId;
  final String source;
  final String? currency;
  final String? durationName;
  final int? attendancePaymentId;
  final String? razorpayOrderId;
  final String? razorpayPaymentId;
  final String? razorpaySignature;
  final int? groupId;
  final int? subscriptionId;
  final String? validTill;
  final int? bannerSlot;
  final String? bannerTitle;

  const WalkieTalkiePaymentPendingScreen({
    super.key,
    this.isTeam = true,
    this.planTitle = "Safe Route Plan",
    this.memberCount = 1,
    this.amountPaid,
    this.transactionTime,
    this.orderId,
    this.source = 'walkie',
    this.currency,
    this.durationName,
    this.attendancePaymentId,
    this.razorpayOrderId,
    this.razorpayPaymentId,
    this.razorpaySignature,
    this.groupId,
    this.subscriptionId,
    this.validTill,
    this.bannerSlot,
    this.bannerTitle,
  });

  @override
  State<WalkieTalkiePaymentPendingScreen> createState() =>
      _WalkieTalkiePaymentPendingScreenState();
}

class _WalkieTalkiePaymentPendingScreenState
    extends State<WalkieTalkiePaymentPendingScreen>
    with TickerProviderStateMixin {
  late final RazorpayPaymentController controller;
  late final AnimationController _pulseController;
  late final AnimationController _orbitController;
  late final AnimationController _fadeController;

  final RxBool _isRefreshing = false.obs;

  static const Color _primaryPurple = AppColors.primaryDarkblue;
  static const Color _bgSoft = Color(0xFFF8FAFC);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _cardBorder = Color(0xFFE2E8F0);
  static const Color _pendingAmber = Color(0xFFF59E0B);

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<RazorpayPaymentController>()
        ? Get.find<RazorpayPaymentController>()
        : Get.put(RazorpayPaymentController());
    if ((_isAttendance || _isBanner || _isSafeZone) &&
        widget.currency != null &&
        widget.currency!.isNotEmpty) {
      controller.currency.value = CurrencyFormat.code(widget.currency);
    }

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    )..repeat();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _orbitController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  String get _displayTime {
    if (widget.transactionTime != null && widget.transactionTime!.isNotEmpty) {
      return widget.transactionTime!;
    }
    if (controller.transactionTime.value.isNotEmpty) {
      return controller.transactionTime.value;
    }
    return appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
  }

  num get _displayAmount {
    if (widget.amountPaid != null && widget.amountPaid! > 0) {
      return widget.amountPaid!;
    }
    if (controller.amountPaid.value > 0) {
      return controller.amountPaid.value;
    }
    return 798;
  }

  bool get _isAttendance => widget.source == 'attendance';
  bool get _isBanner => widget.source == 'banner';
  bool get _isSafeZone => widget.source == 'safe_zone';

  String get _displayTitle {
    if ((_isAttendance || _isBanner || _isSafeZone) &&
        widget.planTitle.isNotEmpty) {
      return widget.planTitle;
    }
    if (controller.planTitle.value.isNotEmpty &&
        controller.planTitle.value != "Team Plan (Monthly)") {
      return controller.planTitle.value;
    }
    return widget.planTitle;
  }

  String get _displayInterval {
    final d = (widget.durationName ?? '').toLowerCase();
    if (d.contains("year") || d.contains("annual")) {
      return context.l10n.walkiePlan_payIntervalYear;
    }
    if (d.contains("quarter")) {
      return context.l10n.walkiePlan_payIntervalQuarter;
    }
    if (d.contains("month")) {
      return context.l10n.walkiePlan_payIntervalMonth;
    }
    return context.l10n.walkiePlan_payIntervalPlan;
  }

  Future<void> _handleAttendanceRefreshStatus() async {
    final payId = widget.attendancePaymentId;
    if (payId == null || payId <= 0) {
      controller.showTopSnackbar(appL10n.walkiePlan_payPendingStillProcessing);
      return;
    }

    if (widget.razorpayPaymentId != null &&
        widget.razorpayPaymentId!.isNotEmpty &&
        widget.razorpaySignature != null &&
        widget.razorpaySignature!.isNotEmpty) {
      try {
        final verifyRes = await AttendanceSubscriptionRepo.verifyPayment(
          paymentId: payId,
          razorpayOrderId: widget.razorpayOrderId ?? widget.orderId ?? '',
          razorpayPaymentId: widget.razorpayPaymentId!,
          razorpaySignature: widget.razorpaySignature!,
        );
        final subData = (verifyRes['data'] as Map?)?['subscription'] as Map?;
        final subId =
            (subData?['id'] as num?)?.toInt() ?? widget.subscriptionId;
        final expiresAt =
            subData?['expiresAt']?.toString() ?? widget.validTill ?? '';
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<bool>(
            builder: (_) => WalkieTalkiePurchaseSuccessScreen(
              source: 'attendance',
              isTeam: true,
              planTitle: _displayTitle,
              memberCount: widget.memberCount ?? 1,
              validTill: expiresAt,
              paymentId: widget.razorpayPaymentId,
              orderId: widget.orderId,
              amountPaid: _displayAmount,
              transactionTime: _displayTime,
              currency: widget.currency,
              groupId: widget.groupId,
              subscriptionId: subId,
            ),
          ),
        );
        return;
      } catch (_) {}
    }

    final rt = await AttendanceSubscriptionRepo.getPaymentStatus(payId);
    final statusStr = (rt['status'] ?? '').toString().toLowerCase();
    if (statusStr == 'paid') {
      final subData = rt['subscription'] as Map?;
      final subId = (subData?['id'] as num?)?.toInt() ?? widget.subscriptionId;
      final expiresAt =
          subData?['expiresAt']?.toString() ?? widget.validTill ?? '';
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<bool>(
          builder: (_) => WalkieTalkiePurchaseSuccessScreen(
            source: 'attendance',
            isTeam: true,
            planTitle: _displayTitle,
            memberCount: widget.memberCount ?? 1,
            validTill: expiresAt,
            paymentId: widget.razorpayPaymentId,
            orderId: widget.orderId,
            amountPaid: _displayAmount,
            transactionTime: _displayTime,
            currency: widget.currency,
            groupId: widget.groupId,
            subscriptionId: subId,
          ),
        ),
      );
      return;
    }
    if (statusStr == 'failed' || statusStr == 'cancelled') {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<dynamic>(
          builder: (_) => WalkieTalkiePaymentFailedScreen(
            source: 'attendance',
            isTeam: true,
            planTitle: _displayTitle,
            durationName: widget.durationName,
            memberCount: widget.memberCount ?? 1,
            amountPaid: _displayAmount,
            transactionTime: _displayTime,
            errorMessage: rt['failureReason']?.toString(),
            orderId: widget.orderId,
            currency: widget.currency,
            retryResult: 'retry',
          ),
        ),
      );
      return;
    }

    controller.showTopSnackbar(appL10n.walkiePlan_payPendingStillProcessing);
  }

  Future<void> _handleBannerRefreshStatus() async {
    if (widget.razorpayPaymentId != null &&
        widget.razorpayPaymentId!.isNotEmpty &&
        widget.razorpaySignature != null &&
        widget.razorpaySignature!.isNotEmpty) {
      try {
        await BannerRepo.verifyPayment(
          razorpayOrderId: widget.razorpayOrderId ?? widget.orderId ?? '',
          razorpayPaymentId: widget.razorpayPaymentId!,
          razorpaySignature: widget.razorpaySignature!,
        );
        if (!mounted) return;
        Get.offAll(
          () => WalkieTalkiePurchaseSuccessScreen(
            source: 'banner',
            isTeam: true,
            planTitle: _displayTitle,
            memberCount: 1,
            validTill: widget.validTill ?? '',
            paymentId: widget.razorpayPaymentId,
            orderId: widget.orderId,
            amountPaid: _displayAmount,
            transactionTime: _displayTime,
            currency: widget.currency,
            bannerSlot: widget.bannerSlot,
            bannerTitle: widget.bannerTitle,
          ),
        );
        return;
      } catch (e) {
        final lower = e.toString().toLowerCase();
        if (lower.contains('invalid') ||
            lower.contains('failed') ||
            lower.contains('rejected') ||
            lower.contains('signature')) {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<dynamic>(
              builder: (_) => WalkieTalkiePaymentFailedScreen(
                source: 'banner',
                isTeam: false,
                planTitle: _displayTitle,
                durationName: widget.durationName,
                memberCount: 1,
                amountPaid: _displayAmount,
                transactionTime: _displayTime,
                errorMessage: e.toString(),
                orderId: widget.orderId,
                currency: widget.currency,
                retryResult: 'retry',
                bannerSlot: widget.bannerSlot,
                bannerTitle: widget.bannerTitle,
              ),
            ),
          );
          return;
        }
      }
    }
    controller.showTopSnackbar(appL10n.walkiePlan_payPendingStillProcessing);
  }

  Future<void> _handleSafeZoneRefreshStatus() async {
    if (widget.razorpayPaymentId != null &&
        widget.razorpayPaymentId!.isNotEmpty &&
        widget.razorpaySignature != null &&
        widget.razorpaySignature!.isNotEmpty) {
      try {
        await SafeModuleRepo.verifyPayment(
          razorpayOrderId: widget.razorpayOrderId ?? widget.orderId ?? '',
          razorpayPaymentId: widget.razorpayPaymentId!,
          razorpaySignature: widget.razorpaySignature!,
        );
        if (Get.isRegistered<SafetyDashboardController>()) {
          await Get.find<SafetyDashboardController>().loadDashboardData();
        }
        if (!mounted) return;
        Navigator.of(context).pushReplacement<bool, bool>(
          MaterialPageRoute<bool>(
            builder: (_) => WalkieTalkiePurchaseSuccessScreen(
              source: 'safe_zone',
              isTeam: widget.isTeam,
              planTitle: _displayTitle,
              memberCount: widget.memberCount ?? 1,
              validTill: widget.validTill ?? '',
              paymentId: widget.razorpayPaymentId,
              orderId: widget.orderId,
              amountPaid: _displayAmount,
              transactionTime: _displayTime,
              currency: widget.currency,
              bannerTitle: widget.bannerTitle,
            ),
          ),
        );
        return;
      } catch (e) {
        final lower = e.toString().toLowerCase();
        if (lower.contains('invalid') ||
            lower.contains('failed') ||
            lower.contains('rejected') ||
            lower.contains('signature')) {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<dynamic>(
              builder: (_) => WalkieTalkiePaymentFailedScreen(
                source: 'safe_zone',
                isTeam: widget.isTeam,
                planTitle: _displayTitle,
                durationName: widget.durationName,
                memberCount: widget.memberCount ?? 1,
                amountPaid: _displayAmount,
                transactionTime: _displayTime,
                errorMessage: e.toString(),
                orderId: widget.orderId,
                currency: widget.currency,
                retryResult: 'retry',
                bannerTitle: widget.bannerTitle,
              ),
            ),
          );
          return;
        }
      }
    }
    controller.showTopSnackbar(appL10n.walkiePlan_payPendingStillProcessing);
  }

  Future<void> _handleRefreshStatus() async {
    if (_isRefreshing.value) return;
    _isRefreshing.value = true;
    HapticFeedback.mediumImpact();

    try {
      if (_isBanner) {
        await _handleBannerRefreshStatus();
        return;
      }
      if (_isAttendance) {
        await _handleAttendanceRefreshStatus();
        return;
      }
      if (_isSafeZone) {
        await _handleSafeZoneRefreshStatus();
        return;
      }
      if (controller.createdPaymentId != null &&
          controller.createdPaymentId! > 0) {
        final verifyRes = await WalkiePlanRepo.verifyPayment(
          paymentId: controller.createdPaymentId!,
          razorpayOrderId: controller.createdRazorpayOrderId ?? '',
          razorpayPaymentId: controller.successPaymentId.value ?? '',
          razorpaySignature: controller.successSignature.value ?? '',
        );

        if (verifyRes.status == true) {
          controller.status.value = PaymentProcessStatus.success;
          controller.refreshWalkieOverviewSilently();
          Get.off(() => WalkieTalkiePurchaseSuccessScreen(
                isTeam: controller.isTeam.value,
                planTitle: _displayTitle,
                memberCount: controller.memberCount.value,
                amountPaid: _displayAmount,
                paymentId: controller.successPaymentId.value,
                orderId: controller.createdRazorpayOrderId,
                transactionTime: _displayTime,
              ));
          return;
        }
      }

      await Future.delayed(const Duration(milliseconds: 1200));
      controller.showTopSnackbar(appL10n.walkiePlan_payPendingStillProcessing);
    } catch (e) {
      controller.showTopSnackbar(appL10n.walkiePlan_payPendingStillInProgress);
    } finally {
      _isRefreshing.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWideScreen = screenWidth > 600;

    return Scaffold(
      backgroundColor: _bgSoft,
      appBar: _buildAppBar(isWideScreen),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeController,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: isWideScreen ? (screenWidth - 520) / 2 : 18.w,
                  vertical: 14.h,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 28.h,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(height: 6.h),

                          // Top Animated Orbiting Clock Graphic
                          _buildTopPendingIllustration(),

                          SizedBox(height: 18.h),

                          // Title & Subtitle
                          Text(
                            context.l10n.walkiePlan_payPendingTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20.sp,
                              fontFamily: FontFamily.interBold,
                              color: _textDark,
                              letterSpacing: -0.4,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8.w),
                            child: Text(
                              context.l10n.walkiePlan_payPendingSubtitleLong,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontFamily: FontFamily.interRegular,
                                color: _textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ),

                          SizedBox(height: 20.h),

                          // Plan Details Card
                          _buildPlanDetailsCard(),

                          SizedBox(height: 16.h),

                          // Payment Status Stepper Card
                          _buildPaymentStatusCard(),
                        ],
                      ),

                      // Bottom Action Buttons
                      Padding(
                        padding: EdgeInsets.only(top: 24.h, bottom: 12.h),
                        child: _buildActionButtons(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isWideScreen) {
    return AppBar(
      backgroundColor: _bgSoft,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(
        onTap: (_isAttendance || _isBanner || _isSafeZone)
            ? () => Navigator.of(context).pop(false)
            : () => Get.back(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AutoFitText(
            context.l10n.walkiePlan_payPendingTitle,
            style: TextStyle(
              fontSize: 15.sp,
              fontFamily: FontFamily.interBold,
              color: _textDark,
            ),
          ),
          AutoFitText(
            context.l10n.walkiePlan_payPendingSubtitleShort,
            style: TextStyle(
              fontSize: 10.5.sp,
              fontFamily: FontFamily.interRegular,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TOP PENDING ORBITING ILLUSTRATION (Clock + Card + Shield)
  // ============================================================
  Widget _buildTopPendingIllustration() {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseController, _orbitController]),
      builder: (context, child) {
        final double pulse = _pulseController.value;
        final double orbit = _orbitController.value * 2 * math.pi;

        return SizedBox(
          width: 240.w,
          height: 110.h,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ambient soft golden/orange background glow
              Container(
                width: 110.w + (pulse * 20.w),
                height: 80.h + (pulse * 15.h),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _pendingAmber.withValues(alpha: 0.25),
                      _pendingAmber.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),

              // Orbiting curved dotted ring
              CustomPaint(
                size: Size(220.w, 90.h),
                painter: _OrbitRingPainter(pulse: pulse),
              ),

              // Left floating Card badge
              Positioned(
                left: 10.w + math.sin(orbit) * 3.w,
                child: Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEFF2FE),
                    border:
                        Border.all(color: const Color(0xFFC7D2FE), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.credit_card_rounded,
                      color: const Color(0xFF4F46E5),
                      size: 18.sp,
                    ),
                  ),
                ),
              ),

              // Right floating Shield badge
              Positioned(
                right: 10.w - math.sin(orbit) * 3.w,
                child: Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEFF6FF),
                    border:
                        Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.shield_rounded,
                      color: const Color(0xFF2563EB),
                      size: 18.sp,
                    ),
                  ),
                ),
              ),

              // Center Glowing Clock
              Container(
                width: 66.w,
                height: 66.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _pendingAmber.withValues(alpha: 0.45),
                      blurRadius: 18,
                      spreadRadius: 2,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    Icons.access_time_filled_rounded,
                    color: Colors.white,
                    size: 34.sp,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // PLAN DETAILS CARD
  // ============================================================
  Widget _buildPlanDetailsCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.walkiePlan_payPlanDetails,
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: FontFamily.interBold,
              color: _textDark,
            ),
          ),
          SizedBox(height: 12.h),

          // Plan Item Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  _isBanner
                      ? Icons.campaign_rounded
                      : (_isAttendance
                          ? Icons.event_available_rounded
                          : (_isSafeZone
                              ? Icons.shield_outlined
                              : Icons.near_me_rounded)),
                  color: _primaryPurple,
                  size: 18.sp,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            (_isAttendance || _isBanner || _isSafeZone)
                                ? _displayTitle
                                : walkiePlanTitleText(
                                    _displayTitle, context.l10n),
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontFamily: FontFamily.interBold,
                              color: _textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6.w, vertical: 2.h),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(5.r),
                          ),
                          child: Text(
                            _isBanner
                                ? (widget.bannerSlot != null
                                    ? 'Slide ${widget.bannerSlot}'
                                    : 'Banner Ad')
                                : (_isAttendance
                                    ? context.l10n.walkiePlan_orderMemberCount(
                                        widget.memberCount ?? 1)
                                    : (_isSafeZone
                                        ? (widget.isTeam
                                            ? context.l10n
                                                .walkiePlan_orderMemberCount(
                                                    widget.memberCount ?? 1)
                                            : 'Individual Plan')
                                        : context.l10n.walkiePlan_monthlyPlan)),
                            style: TextStyle(
                              fontSize: 9.sp,
                              fontFamily: FontFamily.interMedium,
                              color: const Color(0xFF6D28D9),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      _isBanner
                          ? (widget.bannerTitle != null &&
                                  widget.bannerTitle!.isNotEmpty
                              ? '${widget.bannerTitle} • ${widget.orderId ?? ''}'
                              : 'Banner Ad • ${widget.orderId ?? ''}')
                          : (_isAttendance
                              ? (widget.orderId != null &&
                                      widget.orderId!.isNotEmpty
                                  ? 'Attendance • ${widget.orderId}'
                                  : 'Attendance Subscription • ${context.l10n.common_membersCount(widget.memberCount ?? 1)}')
                              : (_isSafeZone
                                  ? (widget.orderId != null &&
                                          widget.orderId!.isNotEmpty
                                      ? '${widget.bannerTitle?.isNotEmpty == true ? widget.bannerTitle : 'Safe Zone / Route'} • ${widget.orderId}'
                                      : '${widget.bannerTitle?.isNotEmpty == true ? widget.bannerTitle : 'Safe Zone / Route'} • ${context.l10n.common_membersCount(widget.memberCount ?? 1)}')
                                  : context.l10n.walkiePlan_payIndividualFeatures)),
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontFamily: FontFamily.interRegular,
                        color: _textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                controller.money(_displayAmount),
                style: TextStyle(
                  fontSize: 13.5.sp,
                  fontFamily: FontFamily.interBold,
                  color: _textDark,
                ),
              ),
            ],
          ),

          SizedBox(height: 12.h),
          const Divider(color: _cardBorder, height: 1),
          SizedBox(height: 12.h),

          // Total Amount Row (Responsive with Expanded)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.walkiePlan_orderTotalAmount,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: FontFamily.interBold,
                        color: _textDark,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.l10n.walkiePlan_payInitiatedOn(_displayTime),
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontFamily: FontFamily.interRegular,
                        color: _textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: controller.money(_displayAmount),
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontFamily: FontFamily.interBold,
                        color: _primaryPurple,
                      ),
                    ),
                    TextSpan(
                      text:
                          " / ${(_isBanner || _isSafeZone) ? (widget.durationName ?? context.l10n.walkiePlan_payIntervalPlan) : (_isAttendance ? _displayInterval : context.l10n.walkiePlan_payIntervalMonth)}",
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontFamily: FontFamily.interRegular,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PAYMENT STATUS STEPPER CARD
  // ============================================================
  Widget _buildPaymentStatusCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.walkiePlan_payStatusTitle,
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: FontFamily.interBold,
              color: _textDark,
            ),
          ),
          SizedBox(height: 14.h),

          // Step 1: Payment Initiated (Completed)
          _buildStepItem(
            icon: Icons.check_circle_rounded,
            iconColor: _pendingAmber,
            title: context.l10n.walkiePlan_payStepInitiated,
            subtitle: _displayTime,
            statusBadgeText: context.l10n.walkiePlan_payBadgeCompleted,
            statusBadgeBg: const Color(0xFFDCFCE7),
            statusBadgeTextColor: const Color(0xFF15803D),
            showBottomLine: true,
            isCompleted: true,
          ),

          // Step 2: Processing Payment (In Progress)
          _buildStepItem(
            icon: Icons.radio_button_checked_rounded,
            iconColor: _pendingAmber,
            title: context.l10n.walkiePlan_payStepProcessing,
            subtitle: context.l10n.walkiePlan_payStepProcessingSub,
            statusBadgeText: context.l10n.walkiePlan_payBadgeInProgress,
            statusBadgeBg: const Color(0xFFFEF3C7),
            statusBadgeTextColor: const Color(0xFFB45309),
            showBottomLine: true,
            isCompleted: false,
            isActive: true,
          ),

          // Step 3: Activate Plan (Pending)
          _buildStepItem(
            icon: Icons.circle_outlined,
            iconColor: const Color(0xFFCBD5E1),
            title: context.l10n.walkiePlan_payStepActivate,
            subtitle: context.l10n.walkiePlan_payStepActivateSub,
            statusBadgeText: context.l10n.walkiePlan_payBadgePending,
            statusBadgeBg: const Color(0xFFF1F5F9),
            statusBadgeTextColor: const Color(0xFF64748B),
            showBottomLine: false,
            isCompleted: false,
          ),

          SizedBox(height: 12.h),

          // Notice Info Container
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: _primaryPurple,
                  size: 16.sp,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    context.l10n.walkiePlan_payPendingDoNotClose,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: FontFamily.interRegular,
                      color: _textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String statusBadgeText,
    required Color statusBadgeBg,
    required Color statusBadgeTextColor,
    required bool showBottomLine,
    bool isCompleted = false,
    bool isActive = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon and vertical connector column
        SizedBox(
          width: 22.w,
          child: Column(
            children: [
              Container(
                width: 20.w,
                height: 20.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (isActive || isCompleted)
                      ? _pendingAmber.withValues(alpha: 0.15)
                      : Colors.transparent,
                ),
                child: Center(
                  child: Icon(icon, color: iconColor, size: 16.sp),
                ),
              ),
              if (showBottomLine)
                Container(
                  width: 2.w,
                  height: 28.h,
                  margin: EdgeInsets.symmetric(vertical: 2.h),
                  color: isCompleted
                      ? _pendingAmber.withValues(alpha: 0.6)
                      : const Color(0xFFE2E8F0),
                ),
            ],
          ),
        ),

        SizedBox(width: 10.w),

        // Text & Badge Row
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: showBottomLine ? 10.h : 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AutoFitText(
                        title,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontFamily: FontFamily.interBold,
                          color: _textDark,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          fontFamily: FontFamily.interRegular,
                          color: _textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 6.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: statusBadgeBg,
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 80.w),
                    child: AutoFitText(
                      statusBadgeText,
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontFamily: FontFamily.interMedium,
                        color: statusBadgeTextColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ACTION BUTTONS (Refresh Status & View Plan Details)
  // ============================================================
  Widget _buildActionButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Refresh Status Primary Button
        Obx(() {
          final bool loading = _isRefreshing.value;
          return SizedBox(
            width: double.infinity,
            height: 48.h,
            child: ElevatedButton(
              onPressed: loading ? null : _handleRefreshStatus,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryPurple,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: loading
                  ? SizedBox(
                      width: 20.w,
                      height: 20.w,
                      child: const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            context.l10n.walkiePlan_payRefreshStatus,
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              fontFamily: FontFamily.interBold,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Icon(
                          Icons.refresh_rounded,
                          color: Colors.white,
                          size: 18.sp,
                        ),
                      ],
                    ),
            ),
          );
        }),

        SizedBox(height: 10.h),

        // View Plan Details Secondary Button (Back for Attendance/Banner)
        SizedBox(
          width: double.infinity,
          height: 48.h,
          child: OutlinedButton(
            onPressed: (_isAttendance || _isBanner || _isSafeZone)
                ? () => Navigator.of(context).pop(false)
                : () {
                    Get.to(() => WalkieTalkiePlanScreen(
                          initialTabIndex: widget.isTeam ? 1 : 0,
                        ));
                  },
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.transparent,
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: Text(
              (_isAttendance || _isBanner || _isSafeZone)
                  ? context.l10n.common_back
                  : context.l10n.walkiePlan_payViewPlanDetails,
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: FontFamily.interMedium,
                color: _primaryPurple,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OrbitRingPainter extends CustomPainter {
  final double pulse;

  _OrbitRingPainter({required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final Rect rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width,
      height: size.height,
    );

    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _OrbitRingPainter oldDelegate) =>
      oldDelegate.pulse != pulse;
}

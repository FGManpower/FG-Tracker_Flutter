import 'dart:math' as math;
import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_assign_member_screen.dart';
import 'package:fgtracker/app/modules/banners/Views/my_banners_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Razorpay/Controller/razorpay_payment_controller.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_group_select_screen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/global_widget/blend_mask.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Utils/walkie_plan_l10n.dart';
import 'package:fgtracker/l10n/l10n.dart';

class WalkieTalkiePurchaseSuccessScreen extends StatefulWidget {
  final bool isTeam;
  final String planTitle;
  final int memberCount;
  final String validTill;
  final String? paymentId;
  final String? orderId;
  final num? amountPaid;
  final String? paymentMethod;
  final String? transactionTime;
  final String source;
  final String? currency;
  final int? groupId;
  final int? subscriptionId;
  final int? bannerSlot;
  final String? bannerTitle;

  const WalkieTalkiePurchaseSuccessScreen({
    super.key,
    this.isTeam = true,
    this.planTitle = "Team Plan (Monthly)",
    this.memberCount = 5,
    this.validTill = "15 Oct 2026",
    this.paymentId,
    this.orderId,
    this.amountPaid,
    this.paymentMethod,
    this.transactionTime,
    this.source = 'walkie',
    this.currency,
    this.groupId,
    this.subscriptionId,
    this.bannerSlot,
    this.bannerTitle,
  });

  @override
  State<WalkieTalkiePurchaseSuccessScreen> createState() =>
      _WalkieTalkiePurchaseSuccessScreenState();
}

class _WalkieTalkiePurchaseSuccessScreenState
    extends State<WalkieTalkiePurchaseSuccessScreen>
    with TickerProviderStateMixin {
  late final RazorpayPaymentController controller;
  late final AnimationController _mainController;
  late final AnimationController _pulseController;

  late final Animation<double> _scaleAnimation;
  late final Animation<double> _rippleAnimation;
  late final Animation<double> _rippleOpacity;
  late final Animation<double> _checkAnimation;
  late final Animation<double> _confettiScale;
  late final Animation<double> _confettiOpacity;
  late final Animation<double> _contentFade;
  late final Animation<Offset> _contentSlide;

  bool get _isAttendance => widget.source == 'attendance';
  bool get _isBanner => widget.source == 'banner';
  bool get _isSafeZone => widget.source == 'safe_zone';

  bool get isTeam {
    if (_isAttendance || _isBanner) return true;
    if (_isSafeZone) return widget.isTeam;
    if (widget.isTeam == false) return false;
    if (controller.isTeam.value == false) return false;
    if (controller.memberCount.value <= 1 &&
        controller.planTitle.value.toLowerCase().contains("individual")) {
      return false;
    }
    if (widget.memberCount <= 1 &&
        widget.planTitle.toLowerCase().contains("individual")) {
      return false;
    }
    return controller.isTeam.value;
  }
  String get planTitle => controller.planTitle.value;
  int get memberCount => controller.memberCount.value;
  String get validTill => controller.validTill.value.isNotEmpty ? controller.validTill.value : widget.validTill;
  String get paymentId => controller.successPaymentId.value?.isNotEmpty == true ? controller.successPaymentId.value! : (widget.paymentId ?? "pay_SUCCESS");
  num get amountPaid => controller.amountPaid.value > 0 ? controller.amountPaid.value : (widget.amountPaid ?? 0);
  String get paymentMethod => controller.paymentMethod.value;
  String get formattedDateTime => controller.transactionTime.value.isNotEmpty ? controller.transactionTime.value : (widget.transactionTime ?? appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()));

  String get _attendanceValidTillText {
    final raw = widget.validTill.trim();
    if (raw.isEmpty) return 'Active';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return context.l10n.walkiePlan_successValidTill(raw);
    return context.l10n.walkiePlan_successValidTill(
        appDateFormat('dd MMM yyyy').format(dt));
  }

  static const Color _primaryPurple = AppColors.primaryDarkblue;
  static const Color _bgSoft = AppColors.primarySecondaryBackground;
  static const Color _textDark = AppColors.authTextNavy;
  static const Color _textSecondary = AppColors.primarySecondaryElementText;
  static const Color _cardBorder = AppColors.textbordercolor;
  static const Color _lightPillBg = AppColors.authIconBgCircle;
  static const Color _greenBadgeBg = AppColors.greenLight;
  static const Color _greenBadgeText = AppColors.primaryElementStatus;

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

    controller.isTeam.value =
        (_isAttendance || _isBanner) ? true : widget.isTeam;
    if (!_isAttendance &&
        !_isBanner &&
        !_isSafeZone &&
        widget.memberCount <= 1 &&
        widget.planTitle.toLowerCase().contains("individual")) {
      controller.isTeam.value = false;
    }
    controller.planTitle.value = widget.planTitle;
    controller.memberCount.value = widget.memberCount;
    if (widget.validTill.isNotEmpty) controller.validTill.value = widget.validTill;
    if (widget.paymentId != null && widget.paymentId!.isNotEmpty) {
      controller.successPaymentId.value = widget.paymentId;
    }
    if (widget.orderId != null && widget.orderId!.isNotEmpty) {
      controller.successOrderId.value = widget.orderId;
    }
    if (widget.amountPaid != null) {
      controller.amountPaid.value = widget.amountPaid!.toDouble();
    }
    if (widget.paymentMethod != null && widget.paymentMethod!.isNotEmpty) {
      controller.paymentMethod.value = widget.paymentMethod!;
    }
    if (widget.transactionTime != null && widget.transactionTime!.isNotEmpty) {
      controller.transactionTime.value = widget.transactionTime!;
    }
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.45, curve: Curves.elasticOut),
      ),
    );

    _rippleAnimation = Tween<double>(begin: 0.85, end: 1.55).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.22, 0.72, curve: Curves.easeOut),
      ),
    );

    _rippleOpacity = Tween<double>(begin: 0.65, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.22, 0.72, curve: Curves.easeOut),
      ),
    );

    _checkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.38, 0.82, curve: Curves.easeInOutCubic),
      ),
    );

    _confettiScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.18, 0.65, curve: Curves.easeOutBack),
      ),
    );

    _confettiOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.12, 0.40, curve: Curves.easeIn),
      ),
    );

    _contentFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.48, 0.95, curve: Curves.easeOut),
      ),
    );

    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.48, 0.95, curve: Curves.easeOutCubic),
      ),
    );

    _mainController.forward().then((_) {
      if (mounted) {
        _pulseController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !(_isAttendance || _isBanner || _isSafeZone),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isBanner) {
          Get.offAllNamed(Routes.Home_Screen);
        } else if (!didPop && (_isAttendance || _isSafeZone)) {
          Navigator.of(context).pop(true);
        }
      },
      child: Scaffold(
      backgroundColor: _bgSoft,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double screenWidth = constraints.maxWidth;
            final bool isWideScreen = screenWidth > 600;

            Widget content = Column(
              children: [
                // Top close action bar
                _buildTopBar(context),

                // Scrollable body
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal:
                          (isWideScreen ? 24.w : 16.w).clamp(16.0, 32.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: 2.h),

                        // Confetti Celebration + Animated Checkmark Badge
                        _buildCelebrationHeader(),

                        SizedBox(height: 10.h),

                        // Animated Content below checkmark
                        FadeTransition(
                          opacity: _contentFade,
                          child: SlideTransition(
                            position: _contentSlide,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Title & Subtitle
                                Text(
                                  context.l10n.walkiePlan_successTitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 21.sp.clamp(18.0, 24.0),
                                    fontFamily: FontFamily.interBold,
                                    color: _textDark,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  _isBanner
                                      ? 'Your banner has been submitted for Admin approval.'
                                      : (_isAttendance
                                          ? 'Your Attendance subscription is now active.'
                                          : (_isSafeZone
                                              ? 'Your Safe Zone / Route subscription is now active.'
                                              : (isTeam
                                                  ? context.l10n.walkiePlan_successTeamActive
                                                  : context.l10n.walkiePlan_successIndividualActive))),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5.sp.clamp(11.0, 14.0),
                                    fontFamily: FontFamily.interMedium,
                                    color: const Color(0xFF525F7F),
                                  ),
                                ),

                                SizedBox(height: 14.h),

                                // Card 0: Real Payment Receipt & Transaction Details Card
                                _buildPaymentReceiptCard(context),

                                SizedBox(height: 12.h),

                                // Card 1: Active Plan Details Card
                                _buildPlanDetailsCard(),

                                SizedBox(height: 10.h),

                                // Card 2: What's Next Action Card
                                _buildWhatsNextCard(context),

                                SizedBox(height: 14.h),

                                // Stepper / Timeline
                                _buildTimelineStepper(),

                                SizedBox(height: 12.h),

                                // Info Note Box
                                _buildInfoNoteBox(),

                                SizedBox(height: 12.h),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Action Bar
                _buildBottomBar(context, isWideScreen),
              ],
            );

            if (isWideScreen) {
              return Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 520),
                  decoration: BoxDecoration(
                    color: _bgSoft,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: content,
                ),
              );
            }

            return content;
          },
        ),
      ),
    ),
    );
  }

  // ==========================================
  // TOP BAR (Close Button)
  // ==========================================
  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            onPressed: () {
              if (_isBanner) {
                Get.offAllNamed(Routes.Home_Screen);
              } else if (_isSafeZone) {
                Navigator.of(context).pop(true);
              } else if (isTeam) {
                _showNotNowBottomSheet(context);
              } else {
                controller.navigateToHome();
              }
            },
            icon: Icon(
              Icons.close_rounded,
              color: _textSecondary,
              size: 24.sp.clamp(20.0, 26.0),
            ),
            splashRadius: 20.r,
            tooltip: context.l10n.common_close,
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CELEBRATION HEADER (Confetti + Animated Purple Check)
  // ==========================================
  Widget _buildCelebrationHeader() {
    return AnimatedBuilder(
      animation: Listenable.merge([_mainController, _pulseController]),
      builder: (context, child) {
        final double checkProgress = _checkAnimation.value;
        final double scale = _scaleAnimation.value;
        final double rippleScale = _rippleAnimation.value;
        final double rippleAlpha = _rippleOpacity.value;
        final double confettiScale = _confettiScale.value;
        final double confettiAlpha = _confettiOpacity.value;
        final double pulseScale = _mainController.isCompleted
            ? (1.0 + (_pulseController.value * 0.05))
            : 1.0;

        return SizedBox(
          width: 220.w.clamp(190.0, 240.0),
          height: 114.h.clamp(102.0, 126.0),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Confetti particles popping out
              Positioned.fill(
                child: Opacity(
                  opacity: confettiAlpha.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: confettiScale,
                    child: CustomPaint(
                      painter: _ConfettiParticlesPainter(),
                    ),
                  ),
                ),
              ),

              // Expanding ripple wave on entrance
              if (rippleAlpha > 0.01)
                Transform.scale(
                  scale: rippleScale,
                  child: Container(
                    width: 70.w.clamp(62.0, 78.0),
                    height: 70.w.clamp(62.0, 78.0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _primaryPurple.withValues(alpha: rippleAlpha),
                        width: 2.8.w,
                      ),
                    ),
                  ),
                ),

              // Outer halo glow (with subtle breathing pulse)
              Transform.scale(
                scale: (scale * pulseScale).clamp(0.0, 1.5),
                child: Container(
                  width: 84.w.clamp(76.0, 94.0),
                  height: 84.w.clamp(76.0, 94.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _primaryPurple.withValues(alpha: 0.14),
                  ),
                ),
              ),

              // Inner Purple Checkmark Circle (bouncing in with spring curve)
              Transform.scale(
                scale: scale,
                child: Container(
                  width: 66.w.clamp(60.0, 72.0),
                  height: 66.w.clamp(60.0, 72.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6C5DF6), Color(0xFF4C3DEE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _primaryPurple.withValues(alpha: 0.38),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: Size(
                        38.w.clamp(34.0, 44.0),
                        38.w.clamp(34.0, 44.0),
                      ),
                      painter: _AnimatedCheckmarkPainter(
                        progress: checkProgress,
                        color: Colors.white,
                        strokeWidth: 4.8.w.clamp(4.0, 5.4),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // CARD 0: REAL PAYMENT RECEIPT & TRANSACTION DETAILS
  // ==========================================
  Widget _buildPaymentReceiptCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header: Receipt title & Gateway badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(
                        Icons.receipt_long_rounded,
                        color: const Color(0xFF059669),
                        size: 18.sp,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Flexible(
                      child: Text(
                        context.l10n.walkiePlan_successPaymentReceipt,
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontFamily: FontFamily.interBold,
                          color: _textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F3FE),
                  borderRadius: BorderRadius.circular(6.r),
                  border: Border.all(color: const Color(0xFFE0E7FF)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 11.sp,
                      color: _primaryPurple,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      context.l10n.walkiePlan_successRazorpayVerified,
                      style: TextStyle(
                        fontSize: 9.5.sp,
                        fontFamily: FontFamily.interBold,
                        color: _primaryPurple,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: const Divider(height: 1, color: Color(0xFFF1F5F9)),
          ),

          // Total Amount Paid Highlight
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.walkiePlan_successAmountPaid,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: FontFamily.interRegular,
                      color: _textSecondary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    controller.money(amountPaid > 0 ? amountPaid : 499),
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontFamily: FontFamily.interBold,
                      color: _textDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 13.sp,
                      color: const Color(0xFF16A34A),
                    ),
                    SizedBox(width: 4.w),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 100.w),
                      child: AutoFitText(
                        context.l10n.walkiePlan_successPaid,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontFamily: FontFamily.interBold,
                          color: const Color(0xFF16A34A),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 14.h),

          // Details grid container
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: const Color(0xFFEDF2F7)),
            ),
            child: Column(
              children: [
                // Row 1: Transaction / Payment ID
                _buildReceiptDetailRow(
                  label: context.l10n.walkiePlan_successPaymentId,
                  valueWidget: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          paymentId,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontFamily: FontFamily.interBold,
                            color: _primaryPurple,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      GestureDetector(
                        onTap: () => controller.copyPaymentId(),
                        child: Container(
                          padding: EdgeInsets.all(4.w),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4.r),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Icon(
                            Icons.copy_rounded,
                            size: 11.sp,
                            color: _primaryPurple,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 8.h),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                SizedBox(height: 8.h),

                // Row 2: Payment Method
                _buildReceiptDetailRow(
                  label: context.l10n.walkiePlan_successPaymentMode,
                  valueWidget: Text(
                    paymentMethod,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontFamily: FontFamily.interMedium,
                      color: _textDark,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),

                SizedBox(height: 8.h),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                SizedBox(height: 8.h),

                // Row 3: Date & Time
                _buildReceiptDetailRow(
                  label: context.l10n.walkiePlan_successDateTime,
                  valueWidget: Text(
                    formattedDateTime,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontFamily: FontFamily.interMedium,
                      color: _textDark,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),

                SizedBox(height: 8.h),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                SizedBox(height: 8.h),

                // Row 4: Status
                _buildReceiptDetailRow(
                  label: context.l10n.walkiePlan_successStatus,
                  valueWidget: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6.w,
                        height: 6.w,
                        decoration: const BoxDecoration(
                          color: Color(0xFF16A34A),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 5.w),
                      Text(
                        context.l10n.walkiePlan_successSuccessful,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontFamily: FontFamily.interBold,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 12.h),

          // Quick Share / Copy Receipt action
          GestureDetector(
            onTap: () {
              if (_isBanner) {
                HapticFeedback.lightImpact();
                final ord = widget.orderId;
                final receiptText =
                    "FG Tracker - Banner Ad Payment Receipt\n"
                    "Plan: $planTitle\n"
                    "Slide: Slide ${widget.bannerSlot ?? 1}\n"
                    "${widget.bannerTitle?.isNotEmpty == true ? 'Banner: ${widget.bannerTitle}\n' : ''}"
                    "Amount: ${controller.money(amountPaid)}\n"
                    "Payment ID: $paymentId\n"
                    "${ord != null && ord.isNotEmpty ? 'Order ID: $ord\n' : ''}"
                    "Date: $formattedDateTime\n"
                    "Payment Mode: $paymentMethod\n"
                    "Status: Pending Review";
                Clipboard.setData(ClipboardData(text: receiptText));
                _showCopiedSnackbar(context.l10n.walkiePlan_successReceiptCopied);
              } else if (_isAttendance) {
                HapticFeedback.lightImpact();
                final ord = widget.orderId;
                final receiptText =
                    "FG Tracker - Attendance Payment Receipt\n"
                    "Plan: $planTitle\n"
                    "Seats: $memberCount\n"
                    "Amount: ${controller.money(amountPaid)}\n"
                    "Payment ID: $paymentId\n"
                    "${ord != null && ord.isNotEmpty ? 'Order ID: $ord\n' : ''}"
                    "Date: $formattedDateTime\n"
                    "Payment Mode: $paymentMethod\n"
                    "Status: Completed";
                Clipboard.setData(ClipboardData(text: receiptText));
                _showCopiedSnackbar(context.l10n.walkiePlan_successReceiptCopied);
              } else if (_isSafeZone) {
                HapticFeedback.lightImpact();
                final ord = widget.orderId;
                final receiptText =
                    "FG Tracker - Safe Zone / Route Payment Receipt\n"
                    "Plan: $planTitle\n"
                    "${widget.bannerTitle?.isNotEmpty == true ? 'Protection: ${widget.bannerTitle}\n' : ''}"
                    "Seats: $memberCount\n"
                    "Amount: ${controller.money(amountPaid)}\n"
                    "Payment ID: $paymentId\n"
                    "${ord != null && ord.isNotEmpty ? 'Order ID: $ord\n' : ''}"
                    "Date: $formattedDateTime\n"
                    "Payment Mode: $paymentMethod\n"
                    "Status: Completed";
                Clipboard.setData(ClipboardData(text: receiptText));
                _showCopiedSnackbar(context.l10n.walkiePlan_successReceiptCopied);
              } else {
                controller.shareReceipt();
              }
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 8.h),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3FE),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.share_rounded,
                    size: 14.sp,
                    color: _primaryPurple,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    context.l10n.walkiePlan_successShareReceipt,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: FontFamily.interBold,
                      color: _primaryPurple,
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

  Widget _buildReceiptDetailRow({
    required String label,
    required Widget valueWidget,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              fontFamily: FontFamily.interRegular,
              color: _textSecondary,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Flexible(child: valueWidget),
      ],
    );
  }

  void _showCopiedSnackbar(String msg) {
    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
    Get.rawSnackbar(
      snackPosition: SnackPosition.TOP,
      backgroundColor: const Color(0xFF0F172A),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      messageText: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF4ADE80),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      duration: const Duration(seconds: 2),
    );
  }

  // ==========================================
  // CARD 1: PLAN SUMMARY PILL CARD
  // ==========================================
  Widget _buildPlanDetailsCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon Avatar
          Container(
            width: 42.w.clamp(38.0, 46.0),
            height: 42.w.clamp(38.0, 46.0),
            decoration: const BoxDecoration(
              color: _lightPillBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isBanner
                  ? Icons.campaign_rounded
                  : (_isAttendance
                      ? Icons.event_available_rounded
                      : (_isSafeZone
                          ? Icons.shield_outlined
                          : (isTeam
                              ? Icons.groups_rounded
                              : Icons.person_rounded))),
              color: _primaryPurple,
              size: 22.sp.clamp(19.0, 25.0),
            ),
          ),

          SizedBox(width: 14.w),

          // Plan Name & Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  (_isAttendance || _isBanner || _isSafeZone)
                      ? planTitle
                      : walkiePlanTitleText(planTitle, context.l10n),
                  style: TextStyle(
                    fontSize: 15.sp.clamp(13.5, 16.5),
                    fontFamily: FontFamily.interBold,
                    color: _textDark,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  _isBanner
                      ? 'Slide ${widget.bannerSlot ?? 1}${widget.bannerTitle?.isNotEmpty == true ? ' • ${widget.bannerTitle}' : ''}'
                      : (_isAttendance
                          ? context.l10n.common_membersCount(memberCount)
                          : (_isSafeZone
                              ? '${widget.bannerTitle?.isNotEmpty == true ? widget.bannerTitle : 'Safe Zone / Route'} • ${context.l10n.common_membersCount(memberCount)}'
                              : context.l10n.common_membersCount(
                                  isTeam ? memberCount : 1))),
                  style: TextStyle(
                    fontSize: 12.5.sp.clamp(11.0, 13.5),
                    fontFamily: FontFamily.interMedium,
                    color: const Color(0xFF334155),
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  _isBanner
                      ? 'Runs ${widget.validTill}'
                      : (_isAttendance
                          ? _attendanceValidTillText
                          : (_isSafeZone
                              ? (widget.validTill.isNotEmpty
                                  ? context.l10n.walkiePlan_successValidTill(
                                      widget.validTill)
                                  : 'Active Subscription')
                              : context.l10n.walkiePlan_successValidTill(
                                  validTill))),
                  style: TextStyle(
                    fontSize: 11.5.sp.clamp(10.5, 12.5),
                    fontFamily: FontFamily.interRegular,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Active Pill Badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: _isBanner ? const Color(0xFFFEF3C7) : _greenBadgeBg,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Text(
              _isBanner ? 'Pending Review' : context.l10n.walkiePlan_cardActive,
              style: TextStyle(
                fontSize: 11.sp.clamp(10.0, 12.5),
                fontFamily: FontFamily.interBold,
                color: _isBanner ? const Color(0xFFB45309) : _greenBadgeText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CARD 2: WHAT'S NEXT ACTION CARD
  // ==========================================
  Widget _buildWhatsNextCard(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (_isBanner) {
          Get.offAll(() => const MyBannersScreen());
        } else if (_isSafeZone) {
          Navigator.of(context).pop(true);
        } else if (isTeam) {
          _navigateToAssignMembers();
        } else {
          controller.navigateToHome();
        }
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F4FD),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: const Color(0xFFDFE6FB)),
          boxShadow: [
            BoxShadow(
              color: _primaryPurple.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Walkie Talkie Device Graphic (Attendance/Banner/SafeZone icon)
            (_isAttendance || _isBanner || _isSafeZone)
                ? Container(
                    width: 64.w.clamp(58.0, 72.0),
                    height: 64.w.clamp(58.0, 72.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFDFE6FB)),
                    ),
                    child: Icon(
                      _isBanner
                          ? Icons.campaign_rounded
                          : (_isSafeZone
                              ? Icons.shield_outlined
                              : Icons.group_add_rounded),
                      color: _primaryPurple,
                      size: 30.sp.clamp(26.0, 34.0),
                    ),
                  )
                : _buildMiniWalkieGraphic(),

            SizedBox(width: 12.w),

            // Card Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.walkiePlan_successWhatsNext,
                    style: TextStyle(
                      fontSize: 11.5.sp.clamp(10.5, 12.5),
                      fontFamily: FontFamily.interBold,
                      color: _primaryPurple,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    _isBanner
                        ? 'View in My Ads'
                        : (_isAttendance
                            ? 'Assign Attendance Access'
                            : (_isSafeZone
                                ? 'Go to Safety Dashboard'
                                : (isTeam
                                    ? context.l10n.walkiePlan_successAssignWalkieAccess
                                    : context.l10n.walkiePlan_successStartCommunicating))),
                    style: TextStyle(
                      fontSize: 14.5.sp.clamp(13.5, 16.0),
                      fontFamily: FontFamily.interBold,
                      color: _textDark,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    _isBanner
                        ? 'Track Admin approval status, impressions & clicks.'
                        : (_isAttendance
                            ? 'Choose which members can mark & manage attendance.'
                            : (_isSafeZone
                                ? 'Create Safe Zones or Safe Routes and start live monitoring.'
                                : (isTeam
                                    ? context.l10n.walkiePlan_successSelectMembersDesc
                                    : context.l10n.walkiePlan_successIndividualActiveDesc))),
                    style: TextStyle(
                      fontSize: 11.5.sp.clamp(10.5, 12.5),
                      fontFamily: FontFamily.interRegular,
                      color: _textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(width: 8.w),

            // Arrow Action Circle
            Container(
              width: 38.w.clamp(34.0, 42.0),
              height: 38.w.clamp(34.0, 42.0),
              decoration: BoxDecoration(
                color: _primaryPurple,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _primaryPurple.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 19.sp.clamp(17.0, 22.0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Mini Walkie Device Graphic with glowing halo
  Widget _buildMiniWalkieGraphic() {
    return SizedBox(
      width: 82.w.clamp(74.0, 94.0),
      height: 82.h.clamp(74.0, 94.0),
      child: BlendMask(
        blendMode: BlendMode.multiply,
        child: Assets.walkieTalkie.walkieWavesBadge.image(
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  // ==========================================
  // TIMELINE / STEPPER (1, 2, 3)
  // ==========================================
  Widget _buildTimelineStepper() {
    if (_isBanner) {
      return Column(
        children: [
          _buildTimelineStepItem(
            stepNumber: "1",
            title: 'Banner Submitted',
            subtitle: 'Your banner ad is queued for Admin review.',
            isCompletedOrActive: true,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "2",
            title: 'Admin Approval',
            subtitle: 'We will notify you once your banner is approved.',
            isCompletedOrActive: false,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "3",
            title: 'Ad Goes Live',
            subtitle: 'Displays on Home Slide ${widget.bannerSlot ?? 1}.',
            isCompletedOrActive: false,
            showConnector: false,
          ),
        ],
      );
    }
    if (_isAttendance) {
      return Column(
        children: [
          _buildTimelineStepItem(
            stepNumber: "1",
            title: 'Assign Attendance Access',
            subtitle: 'Choose which members receive attendance seats.',
            isCompletedOrActive: true,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "2",
            title: 'Mark Daily Attendance',
            subtitle: 'Assigned members can check in inside your groups.',
            isCompletedOrActive: false,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "3",
            title: 'Track & Export Reports',
            subtitle: 'Monitor attendance logs and download summaries.',
            isCompletedOrActive: false,
            showConnector: false,
          ),
        ],
      );
    }
    if (_isSafeZone) {
      return Column(
        children: [
          _buildTimelineStepItem(
            stepNumber: "1",
            title: 'Plan Activated',
            subtitle:
                'Your Safe Zone / Route protection plan is now active.',
            isCompletedOrActive: true,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "2",
            title: 'Create Safe Zone / Route',
            subtitle: 'Set up geo-fences or monitored routes for your group.',
            isCompletedOrActive: false,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "3",
            title: 'Live Monitoring',
            subtitle:
                'Receive instant alerts when members enter or leave.',
            isCompletedOrActive: false,
            showConnector: false,
          ),
        ],
      );
    }
    if (!isTeam) {
      return Column(
        children: [
          // Step 1
          _buildTimelineStepItem(
            stepNumber: "1",
            title: context.l10n.walkiePlan_successAccessActivated,
            subtitle: context.l10n.walkiePlan_successAccessActivatedDesc,
            isCompletedOrActive: true,
            showConnector: true,
          ),

          // Step 2
          _buildTimelineStepItem(
            stepNumber: "2",
            title: context.l10n.walkiePlan_successSelectChannel,
            subtitle: context.l10n.walkiePlan_successSelectChannelDesc,
            isCompletedOrActive: false,
            showConnector: true,
          ),

          // Step 3
          _buildTimelineStepItem(
            stepNumber: "3",
            title: context.l10n.walkiePlan_successStartCommunicating,
            subtitle: context.l10n.walkiePlan_successPushToTalkDesc,
            isCompletedOrActive: false,
            showConnector: false,
          ),
        ],
      );
    }

    return Column(
      children: [
        // Step 1
        _buildTimelineStepItem(
          stepNumber: "1",
          title: context.l10n.walkiePlan_successAssignWalkieAccess,
          subtitle: context.l10n.walkiePlan_successChooseMembersDesc,
          isCompletedOrActive: true,
          showConnector: true,
        ),

        // Step 2
        _buildTimelineStepItem(
          stepNumber: "2",
          title: context.l10n.walkiePlan_successSetUpTeam,
          subtitle: context.l10n.walkiePlan_successSetUpTeamDesc,
          isCompletedOrActive: false,
          showConnector: true,
        ),

        // Step 3
        _buildTimelineStepItem(
          stepNumber: "3",
          title: context.l10n.walkiePlan_successStartCommunicating,
          subtitle: context.l10n.walkiePlan_successTeamReady,
          isCompletedOrActive: false,
          showConnector: false,
        ),
      ],
    );
  }

  Widget _buildTimelineStepItem({
    required String stepNumber,
    required String title,
    required String subtitle,
    required bool isCompletedOrActive,
    required bool showConnector,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step Number Badge + Vertical Connector Line
        Column(
          children: [
            Container(
              width: 25.w.clamp(22.0, 28.0),
              height: 25.w.clamp(22.0, 28.0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompletedOrActive
                    ? _primaryPurple
                    : const Color(0xFFEEF2F6),
              ),
              child: Center(
                child: Text(
                  stepNumber,
                  style: TextStyle(
                    fontSize: 11.sp.clamp(10.0, 12.5),
                    fontFamily: FontFamily.interBold,
                    color: isCompletedOrActive
                        ? Colors.white
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ),
            if (showConnector)
              Container(
                width: 1.8.w,
                height: 15.h.clamp(12.0, 18.0),
                color: const Color(0xFFE2E8F0),
              ),
          ],
        ),

        SizedBox(width: 10.w),

        // Text
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5.sp.clamp(12.5, 14.5),
                  fontFamily: FontFamily.interBold,
                  color: _textDark,
                ),
              ),
              SizedBox(height: 1.5.h),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.sp.clamp(10.0, 12.0),
                  fontFamily: FontFamily.interRegular,
                  color: _textSecondary,
                  height: 1.25,
                ),
              ),
              if (showConnector) SizedBox(height: 6.h),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // INFO NOTE BOX
  // ==========================================
  Widget _buildInfoNoteBox() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3FE),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFE2E7FC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: _primaryPurple,
            size: 19.sp.clamp(17.0, 21.0),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              _isBanner
                  ? 'You can track approval status, impressions & clicks anytime in My Ads.'
                  : (_isAttendance
                      ? 'You can manage or reassign attendance seats anytime from Attendance Plans.'
                      : (_isSafeZone
                          ? 'You can manage your Safe Zones, Routes, and seats anytime from the Safety Dashboard.'
                          : (isTeam
                              ? context.l10n.walkiePlan_successManageAccessNote
                              : context.l10n.walkiePlan_successIndividualLinkedNote))),
              style: TextStyle(
                fontSize: 11.sp.clamp(10.0, 12.0),
                fontFamily: FontFamily.interMedium,
                color: const Color(0xFF475569),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // BOTTOM BAR (Assign Members + Maybe Later OR Visit Home Screen)
  // ==========================================
  Widget _buildBottomBar(BuildContext context, bool isWideScreen) {
    if (_isSafeZone) {
      return Column(
        children: [
          _buildTimelineStepItem(
            stepNumber: "1",
            title: 'Plan Activated',
            subtitle:
                'Your Safe Zone / Route protection plan is now active.',
            isCompletedOrActive: true,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "2",
            title: 'Create Safe Zone / Route',
            subtitle: 'Set up geo-fences or monitored routes for your group.',
            isCompletedOrActive: false,
            showConnector: true,
          ),
          _buildTimelineStepItem(
            stepNumber: "3",
            title: 'Live Monitoring',
            subtitle:
                'Receive instant alerts when members enter or leave.',
            isCompletedOrActive: false,
            showConnector: false,
          ),
        ],
      );
    }
    if (!isTeam) {
      // Individual Plan: Single "Visit Home Screen" Button
      return Container(
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 14.h),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 44.h.clamp(40.0, 48.0),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryPurple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              elevation: 0,
            ),
            onPressed: () => controller.navigateToHome(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  context.l10n.walkiePlan_successVisitHome,
                  style: TextStyle(
                    fontSize: 14.5.sp.clamp(13.0, 16.0),
                    fontFamily: FontFamily.interBold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 8.w),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 17.sp.clamp(15.0, 19.0),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Team Plan: Primary "Assign Members" + Secondary "Maybe Later"
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Primary "Assign Members" Button
          SizedBox(
            width: double.infinity,
            height: 44.h.clamp(40.0, 48.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryPurple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                elevation: 0,
              ),
              onPressed: _isBanner
                  ? () => Get.offAll(() => const MyBannersScreen())
                  : (_isSafeZone
                      ? () => Navigator.of(context).pop(true)
                      : () => _navigateToAssignMembers()),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isBanner
                        ? 'View in My Ads'
                        : (_isSafeZone
                            ? 'Go to Safety'
                            : context.l10n.walkiePlan_successAssignMembers),
                    style: TextStyle(
                      fontSize: 14.5.sp.clamp(13.0, 16.0),
                      fontFamily: FontFamily.interBold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 17.sp.clamp(15.0, 19.0),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 8.h),

          // Secondary "Maybe Later" / "Back to Home" Text Action
          GestureDetector(
            onTap: _isBanner
                ? () => Get.offAllNamed(Routes.Home_Screen)
                : (_isSafeZone
                    ? () => Navigator.of(context).pop(true)
                    : () => _showNotNowBottomSheet(context)),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 12.w),
              child: Text(
                _isBanner
                    ? 'Back to Home'
                    : (_isSafeZone
                        ? 'Done'
                        : context.l10n.walkiePlan_successMaybeLater),
                style: TextStyle(
                  fontSize: 13.5.sp.clamp(12.0, 14.5),
                  fontFamily: FontFamily.interBold,
                  color: _primaryPurple,
                  decoration: TextDecoration.underline,
                  decorationColor: _primaryPurple,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Navigate to Assign Members
  Future<void> _navigateToAssignMembers() async {
    if (_isAttendance) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AttendanceAssignMemberScreen(
            groupId: widget.groupId,
            subscriptionId: widget.subscriptionId,
            purchasedSeats: memberCount,
          ),
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
      return;
    }
    controller.navigateToAssignMembers();
  }

  // ==========================================
  // "NOT NOW?" BOTTOM SHEET (Image 2)
  // ==========================================
  void _showNotNowBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return LayoutBuilder(
          builder: (ctx, sheetConstraints) {
            final double sheetWidth = sheetConstraints.maxWidth;
            final bool isSheetWide = sheetWidth > 600;

            Widget sheetBody = Container(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 22.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                  // Top Drag Handle
                  Container(
                    width: 40.w.clamp(36.0, 46.0),
                    height: 4.h.clamp(3.5, 4.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),

                  SizedBox(height: 18.h),

                  // Clock / Timer Icon with Radiating Ticks
                  _buildRadiantClockGraphic(),

                  SizedBox(height: 16.h),

                  // Title
                  Text(
                    context.l10n.walkiePlan_successNotNow,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20.sp.clamp(18.0, 23.0),
                      fontFamily: FontFamily.interBold,
                      color: _textDark,
                    ),
                  ),

                  SizedBox(height: 8.h),

                  // Subtitle
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Text(
                      _isAttendance
                          ? 'You can assign attendance seats later from Attendance Plans anytime.'
                          : context.l10n.walkiePlan_successAssignLaterNote,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5.sp.clamp(11.5, 14.0),
                        fontFamily: FontFamily.interRegular,
                        color: _textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),

                  SizedBox(height: 18.h),

                  // Info Box
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F3FE),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: const Color(0xFFE2E7FC)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: _primaryPurple,
                          size: 20.sp.clamp(18.0, 22.0),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            _isAttendance
                                ? 'Your plan is active. Members will not have attendance access until you assign seats.'
                                : context.l10n.walkiePlan_successNoAccessUntilAssigned,
                            style: TextStyle(
                              fontSize: 11.5.sp.clamp(10.5, 12.5),
                              fontFamily: FontFamily.interRegular,
                              color: const Color(0xFF475569),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 20.h),

                  // Two Action Buttons: "Back" & "Continue to Home ->"
                  Row(
                    children: [
                      // Back Button
                      Expanded(
                        child: SizedBox(
                          height: 46.h.clamp(42.0, 50.0),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF1F3FE),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              context.l10n.common_back,
                              style: TextStyle(
                                fontSize: 14.sp.clamp(13.0, 15.5),
                                fontFamily: FontFamily.interBold,
                                color: _primaryPurple,
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(width: 12.w),

                      // Continue to Home Button
                      Expanded(
                        child: SizedBox(
                          height: 46.h.clamp(42.0, 50.0),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryPurple,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              if (_isAttendance) {
                                Navigator.of(context).pop(true);
                              } else {
                                controller.navigateToHome();
                              }
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      _isAttendance
                                          ? context.l10n.common_done
                                          : context.l10n.walkiePlan_successContinueHome,
                                      style: TextStyle(
                                        fontSize: 13.5.sp.clamp(12.0, 15.0),
                                        fontFamily: FontFamily.interBold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 16.sp.clamp(14.0, 18.0),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ),
              ),
            );

            if (isSheetWide) {
              return Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: sheetBody,
                ),
              );
            }

            return sheetBody;
          },
        );
      },
    );
  }

  // Radiant Clock Graphic with 4 tick marks around it
  Widget _buildRadiantClockGraphic() {
    return SizedBox(
      width: 110.w.clamp(96.0, 120.0),
      height: 60.h.clamp(52.0, 68.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Left Top Tick
          Positioned(
            left: 12.w,
            top: 10.h,
            child: Transform.rotate(
              angle: -math.pi / 5,
              child: Container(
                width: 9.w,
                height: 3.h,
                decoration: BoxDecoration(
                  color: _primaryPurple,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
          ),
          // Left Bottom Tick
          Positioned(
            left: 8.w,
            bottom: 15.h,
            child: Transform.rotate(
              angle: 0.05,
              child: Container(
                width: 10.w,
                height: 3.h,
                decoration: BoxDecoration(
                  color: _primaryPurple,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
          ),
          // Right Top Tick
          Positioned(
            right: 12.w,
            top: 10.h,
            child: Transform.rotate(
              angle: math.pi / 5,
              child: Container(
                width: 9.w,
                height: 3.h,
                decoration: BoxDecoration(
                  color: _primaryPurple,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
          ),
          // Right Bottom Tick
          Positioned(
            right: 8.w,
            bottom: 15.h,
            child: Transform.rotate(
              angle: -0.05,
              child: Container(
                width: 10.w,
                height: 3.h,
                decoration: BoxDecoration(
                  color: _primaryPurple,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
          ),

          // Central Clock Circle
          Container(
            width: 54.w.clamp(48.0, 60.0),
            height: 54.w.clamp(48.0, 60.0),
            decoration: const BoxDecoration(
              color: _lightPillBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                Icons.access_time_rounded,
                color: _primaryPurple,
                size: 26.sp.clamp(22.0, 28.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// CONFETTI PARTICLES CUSTOM PAINTER
// ==========================================
class _ConfettiParticlesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;

    final Paint purplePaint = Paint()
      ..color = const Color(0xFF6B5AF6)
      ..style = PaintingStyle.fill;

    final Paint greenPaint = Paint()
      ..color = const Color(0xFF22C55E)
      ..style = PaintingStyle.fill;

    final Paint yellowPaint = Paint()
      ..color = const Color(0xFFFACC15)
      ..style = PaintingStyle.fill;

    final Paint bluePaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..style = PaintingStyle.fill;

    final Paint pinkPaint = Paint()
      ..color = const Color(0xFFF472B6)
      ..style = PaintingStyle.fill;

    // Curved Ribbon Helper
    void drawCurvedRibbon(
      Canvas c,
      Offset start,
      Offset control,
      Offset end,
      double strokeWidth,
      Color color,
    ) {
      final Paint strokePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final Path p = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);

      c.drawPath(p, strokePaint);
    }

    // Diamond spark helper
    void drawDiamond(Canvas c, Offset center, double size, Paint p) {
      final Path path = Path()
        ..moveTo(center.dx, center.dy - size)
        ..lineTo(center.dx + size * 0.7, center.dy)
        ..lineTo(center.dx, center.dy + size)
        ..lineTo(center.dx - size * 0.7, center.dy)
        ..close();
      c.drawPath(path, p);
    }

    // TOP-LEFT PARTICLES
    // Purple squiggle top-left
    drawCurvedRibbon(
      canvas,
      Offset(cx - 35, cy - 42),
      Offset(cx - 30, cy - 54),
      Offset(cx - 24, cy - 48),
      3.2,
      const Color(0xFF6366F1),
    );

    // Green ribbon far-left
    drawCurvedRibbon(
      canvas,
      Offset(cx - 68, cy - 28),
      Offset(cx - 56, cy - 36),
      Offset(cx - 62, cy - 18),
      3.0,
      const Color(0xFF34D399),
    );

    // Coral / Pink dot top-left
    canvas.drawCircle(Offset(cx - 40, cy - 24), 3.0, pinkPaint);

    // Yellow diamond mid-left
    drawDiamond(canvas, Offset(cx - 50, cy - 10), 3.2, yellowPaint);

    // Yellow diamond lower-left
    drawDiamond(canvas, Offset(cx - 72, cy + 18), 3.2, yellowPaint);

    // Blue dot lower-left
    canvas.drawCircle(Offset(cx - 48, cy + 24), 2.8, bluePaint);

    // Green dot top-center
    canvas.drawCircle(Offset(cx + 32, cy - 44), 3.0, greenPaint);

    // Pink dot top-right
    canvas.drawCircle(Offset(cx + 48, cy - 34), 3.0, pinkPaint);

    // Purple dot far-right
    canvas.drawCircle(Offset(cx + 46, cy - 18), 2.8, purplePaint);

    // TOP-RIGHT PARTICLES
    // Purple curved squiggle top-right
    drawCurvedRibbon(
      canvas,
      Offset(cx + 66, cy - 30),
      Offset(cx + 72, cy - 20),
      Offset(cx + 64, cy - 14),
      3.2,
      const Color(0xFF818CF8),
    );

    // Yellow diamond top-right
    drawDiamond(canvas, Offset(cx + 36, cy - 14), 3.0, yellowPaint);

    // Green ribbon bottom-right
    drawCurvedRibbon(
      canvas,
      Offset(cx + 64, cy + 12),
      Offset(cx + 56, cy + 20),
      Offset(cx + 60, cy + 26),
      3.0,
      const Color(0xFF34D399),
    );

    // Yellow diamond bottom-right
    drawDiamond(canvas, Offset(cx + 40, cy + 22), 3.2, yellowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AnimatedCheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  const _AnimatedCheckmarkPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    // Normalized checkmark vertices matching the screenshot checkmark proportions
    final p1 = Offset(size.width * 0.27, size.height * 0.52);
    final p2 = Offset(size.width * 0.44, size.height * 0.70);
    final p3 = Offset(size.width * 0.75, size.height * 0.35);

    path.moveTo(p1.dx, p1.dy);
    path.lineTo(p2.dx, p2.dy);
    path.lineTo(p3.dx, p3.dy);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final totalLength = metric.length;
    final currentLength = totalLength * progress.clamp(0.0, 1.0);

    final extracted = metric.extractPath(0.0, currentLength);
    canvas.drawPath(extracted, paint);
  }

  @override
  bool shouldRepaint(covariant _AnimatedCheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

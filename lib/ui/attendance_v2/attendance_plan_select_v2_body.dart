import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'dart:io';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_page_dots.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_period_colors.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_swipe_card.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_total_bar.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/seat_stepper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// UI-only presentation body for Select Attendance Plan (swipe-card design).
/// All data and actions come from the parent; this widget only renders them.
class AttendancePlanSelectV2Body extends StatefulWidget {
  final bool loading;
  final String? error;
  final String currency;
  final List<AttendancePlanModel> plans;
  final AttendancePlanModel? selectedPlan;
  final int seats;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final void Function(AttendancePlanModel plan) onSelectPlan;
  final VoidCallback? onDecrementSeats;
  final VoidCallback? onIncrementSeats;
  final VoidCallback onContinue;
  final bool includeSafeZoneMode;
  final VoidCallback? onBackOverride;

  const AttendancePlanSelectV2Body({
    super.key,
    required this.loading,
    required this.error,
    required this.currency,
    required this.plans,
    required this.selectedPlan,
    required this.seats,
    required this.onRefresh,
    required this.onRetry,
    required this.onSelectPlan,
    required this.onDecrementSeats,
    required this.onIncrementSeats,
    required this.onContinue,
    this.includeSafeZoneMode = false,
    this.onBackOverride,
  });

  @override
  State<AttendancePlanSelectV2Body> createState() =>
      _AttendancePlanSelectV2BodyState();
}

class _AttendancePlanSelectV2BodyState
    extends State<AttendancePlanSelectV2Body> {
  static const double _viewportFraction = 0.72;
  static const Duration _pageDuration = Duration(milliseconds: 550);
  static const Curve _pageCurve = Cubic(.2, .8, .2, 1);

  /// Loop: the PageView gets [_loopCopies] × plans pages and starts in the
  /// middle, so the user can keep swiping left/right in a circle.
  /// Kept at 100 so itemExtent × itemCount stays within Flutter's
  /// precisionErrorTolerance (1e-10) when viewportFraction < 1.
  static const int _loopCopies = 100;

  PageController? _pageController;

  /// Raw PageView page currently centred (visual only).
  int _visualPage = 0;

  /// Raw target page while a tap-triggered animation runs; page-change
  /// events in between are ignored so intermediate plans are not selected.
  int? _animatingTo;

  int get _len => widget.plans.length;
  bool get _loop => _len > 1;
  int get _itemCount => _loop ? _len * _loopCopies : _len;

  /// Plan index for a raw page.
  int _planIndexOf(int rawPage) => _len == 0 ? 0 : rawPage % _len;

  /// Plan index of the centred card.
  int get _visualIndex => _planIndexOf(_visualPage);

  int get _selectedIndex {
    final sel = widget.selectedPlan;
    if (sel == null) return 0;
    final i = widget.plans.indexWhere((p) => p.id == sel.id);
    return i < 0 ? 0 : i;
  }

  /// Raw page in the middle of the loop for a plan index.
  int _homePage(int planIndex) =>
      _loop ? _len * (_loopCopies ~/ 2) + planIndex : planIndex;

  /// Nearest raw page (shortest way round the circle) showing [planIndex].
  int _nearestRawPage(int planIndex) {
    if (!_loop) return planIndex;
    var delta = planIndex - _visualIndex;
    if (delta > _len / 2) delta -= _len;
    if (delta < -_len / 2) delta += _len;
    return _visualPage + delta;
  }

  @override
  void initState() {
    super.initState();
    _ensureController();
  }

  void _ensureController() {
    if (_pageController != null || widget.plans.isEmpty) return;
    _visualPage = _homePage(_selectedIndex);
    _pageController = PageController(
      viewportFraction: _viewportFraction,
      initialPage: _visualPage,
    );
  }

  void _jumpAfterFrame(int rawPage) {
    final ctrl = _pageController;
    if (ctrl == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ctrl.hasClients) ctrl.jumpToPage(rawPage);
    });
  }

  @override
  void didUpdateWidget(covariant AttendancePlanSelectV2Body oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureController();
    final ctrl = _pageController;
    if (ctrl == null || _animatingTo != null || _len == 0) return;
    // Plan list size changed (refresh) → re-centre the loop.
    if (oldWidget.plans.length != _len) {
      _visualPage = _homePage(_selectedIndex);
      _jumpAfterFrame(_visualPage);
      return;
    }
    final target = _selectedIndex;
    if (target != _visualIndex) {
      _visualPage = _nearestRawPage(target);
      _jumpAfterFrame(_visualPage);
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _onPageChanged(int rawPage) {
    setState(() => _visualPage = rawPage);
    if (_animatingTo != null) return;
    widget.onSelectPlan(widget.plans[_planIndexOf(rawPage)]);
  }

  /// Dot tap: go the short way round to [planIndex].
  Future<void> _goToPlan(int planIndex) =>
      _goToRawPage(_nearestRawPage(planIndex));

  /// Card tap / dot tap: animate to [rawPage] and select its plan.
  Future<void> _goToRawPage(int rawPage) async {
    final ctrl = _pageController;
    if (ctrl == null || !ctrl.hasClients) return;
    widget.onSelectPlan(widget.plans[_planIndexOf(rawPage)]);
    if (rawPage == _visualPage) return;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim) {
      ctrl.jumpToPage(rawPage);
      setState(() => _visualPage = rawPage);
      return;
    }
    _animatingTo = rawPage;
    try {
      await ctrl.animateToPage(rawPage,
          duration: _pageDuration, curve: _pageCurve);
    } finally {
      _animatingTo = null;
      if (mounted) setState(() => _visualPage = rawPage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final selected = widget.selectedPlan;

    return Scaffold(
      backgroundColor: PlanSwipeColors.screenBg,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _ScreenEntrance(
              disableAnimations: disableAnim,
              child: Column(
                children: [
                  Expanded(
                    child: widget.loading
                        ? _buildSkeleton()
                        : widget.error != null
                            ? _withHeader(_buildErrorState())
                            : widget.plans.isEmpty
                                ? _withHeader(_buildEmptyState())
                                : _buildContent(disableAnim),
                  ),
                  if (!widget.loading &&
                      widget.error == null &&
                      selected != null)
                    _buildFooter(selected, disableAnim),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Header ─────────────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          AppBackButton(onTap: widget.onBackOverride),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.includeSafeZoneMode
                      ? context.l10n.att_attendancePlusSafeZone
                      : context.l10n.att_selectAttendancePlan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: planInter(
                      size: planFs(18, 16, 20), weight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.includeSafeZoneMode
                      ? context.l10n.att_safeZoneIncludedPricePerMember
                      : context.l10n.att_withoutSafeZonePricePerMember,
                  style: planInter(
                    size: planFs(11, 10, 13),
                    color: PlanSwipeColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _withHeader(Widget child) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(child: child),
      ],
    );
  }

  // ───────────────────────── Content ─────────────────────────

  Widget _buildContent(bool disableAnim) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Header ≈ 76, dots ≈ 52, seats card ≈ 110, card shadow room ≈ 40.
        final cardHeight =
            (constraints.maxHeight - 76 - 52 - 110 - 40).clamp(280.0, 330.0);
        final sliderHeight = cardHeight + 40;

        return RefreshIndicator(
          color: PlanSwipeColors.primary,
          onRefresh: widget.onRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader()),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: sliderHeight,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _itemCount,
                    onPageChanged: _onPageChanged,
                    clipBehavior: Clip.none,
                    itemBuilder: (context, i) {
                      final plan = widget.plans[_planIndexOf(i)];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(7, 6, 7, 34),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: PlanSwipeCard(
                            plan: plan,
                            isActive: i == _visualPage,
                            isSelected: widget.selectedPlan?.id == plan.id,
                            height: cardHeight,
                            onTap: () => _goToRawPage(i),
                            disableAnimations: disableAnim,
                            includeSafeZoneMode: widget.includeSafeZoneMode,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: PlanPageDots(
                  count: widget.plans.length,
                  activeIndex: _visualIndex,
                  activeColor: PlanPeriodPalette.of(
                    widget.plans[_visualIndex.clamp(0, widget.plans.length - 1)]
                        .billingInterval,
                  ).main,
                  semanticLabel: (i) {
                    final p = widget.plans[i];
                    return context.l10n.att_selectPlanSemantics(
                      p.name,
                      formatAttendanceCurrency(p.pricePerMember, p.currency),
                    );
                  },
                  onTapDot: _goToPlan,
                  disableAnimations: disableAnim,
                ),
              ),
              SliverToBoxAdapter(
                child: SeatStepperCard(
                  seats: widget.seats,
                  onDecrement: widget.onDecrementSeats,
                  onIncrement: widget.onIncrementSeats,
                  disableAnimations: disableAnim,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
        );
      },
    );
  }

  // ───────────────────────── Footer ─────────────────────────

  Widget _buildFooter(AttendancePlanModel plan, bool disableAnim) {
    final seats = widget.seats;
    final bool isIos = Platform.isIOS;
    final unitPrice = (!isIos &&
            widget.includeSafeZoneMode &&
            plan.safeZoneAddonEnabled)
        ? (plan.pricePerMember + plan.safeZoneAddonPrice)
        : plan.pricePerMember;
    final total = isIos ? unitPrice : (unitPrice * seats);
    final breakdown = isIos
        ? '${context.l10n.att_seatsCount(seats)}'
            '${widget.includeSafeZoneMode && plan.safeZoneAddonEnabled ? ' · ${context.l10n.att_safeZoneIncludedLabel}' : ''}'
        : '${formatAttendanceCurrency(unitPrice, plan.currency)} × '
            '${context.l10n.att_seatsCount(seats)}'
            '${widget.includeSafeZoneMode && plan.safeZoneAddonEnabled ? ' · ${context.l10n.att_safeZoneIncludedLabel}' : ''}';
    return PlanTotalBar(
      breakdown: breakdown,
      total: formatAttendanceCurrency(total, plan.currency),
      accent: PlanPeriodPalette.of(plan.billingInterval).main,
      onContinue: widget.onContinue,
      disableAnimations: disableAnim,
    );
  }

  // ───────────────────────── States ─────────────────────────

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildHeader(),
          Center(
            child: Container(
              width: 280,
              height: 300,
              decoration: BoxDecoration(
                color: PlanSwipeColors.surface,
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            height: 84,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: PlanSwipeColors.surface,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: PlanSwipeColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 40.sp,
                color: PlanSwipeColors.errorRed,
              ),
              SizedBox(height: 12.h),
              Text(
                widget.error!,
                textAlign: TextAlign.center,
                style: planInter(size: planFs(13, 12, 14)),
              ),
              SizedBox(height: 16.h),
              AttendanceV2PrimaryButton(
                label: context.l10n.common_retry,
                onPressed: widget.onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: PlanSwipeColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            context.l10n.att_noPlansConfiguredForCurrency(widget.currency),
            textAlign: TextAlign.center,
            style: planInter(
              size: planFs(13, 12, 14),
              color: PlanSwipeColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen enters with fade + 16 px slide-up (500 ms), once.
class _ScreenEntrance extends StatelessWidget {
  final bool disableAnimations;
  final Widget child;
  const _ScreenEntrance({required this.disableAnimations, required this.child});

  @override
  Widget build(BuildContext context) {
    if (disableAnimations) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

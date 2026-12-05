import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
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

  PageController? _pageController;

  /// Page currently centred in the slider (visual only).
  int _visualIndex = 0;

  /// Target page while a tap-triggered animation runs; page-change events
  /// in between are ignored so intermediate plans are not selected.
  int? _animatingTo;

  int get _selectedIndex {
    final sel = widget.selectedPlan;
    if (sel == null) return 0;
    final i = widget.plans.indexWhere((p) => p.id == sel.id);
    return i < 0 ? 0 : i;
  }

  @override
  void initState() {
    super.initState();
    _ensureController();
  }

  void _ensureController() {
    if (_pageController != null || widget.plans.isEmpty) return;
    _visualIndex = _selectedIndex;
    _pageController = PageController(
      viewportFraction: _viewportFraction,
      initialPage: _visualIndex,
    );
  }

  @override
  void didUpdateWidget(covariant AttendancePlanSelectV2Body oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureController();
    final ctrl = _pageController;
    if (ctrl == null || _animatingTo != null) return;
    final target = _selectedIndex;
    if (target != _visualIndex) {
      _visualIndex = target;
      if (ctrl.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ctrl.hasClients) ctrl.jumpToPage(target);
        });
      }
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    if (_animatingTo != null) {
      setState(() => _visualIndex = index);
      return;
    }
    setState(() => _visualIndex = index);
    widget.onSelectPlan(widget.plans[index]);
  }

  Future<void> _goToPage(int index) async {
    final ctrl = _pageController;
    if (ctrl == null || !ctrl.hasClients) return;
    if (index == _visualIndex) {
      widget.onSelectPlan(widget.plans[index]);
      return;
    }
    widget.onSelectPlan(widget.plans[index]);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim) {
      ctrl.jumpToPage(index);
      setState(() => _visualIndex = index);
      return;
    }
    _animatingTo = index;
    try {
      await ctrl.animateToPage(index,
          duration: _pageDuration, curve: _pageCurve);
    } finally {
      _animatingTo = null;
      if (mounted) setState(() => _visualIndex = index);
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
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: Material(
              color: PlanSwipeColors.surface,
              borderRadius: BorderRadius.circular(14),
              shadowColor: Colors.transparent,
              child: Ink(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: PlanSwipeColors.tinyShadow,
                  color: PlanSwipeColors.surface,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: PlanSwipeColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Attendance Plan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: planInter(size: 21.sp, weight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Price per member',
                  style: planInter(
                    size: 13.sp,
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
                    itemCount: widget.plans.length,
                    onPageChanged: _onPageChanged,
                    clipBehavior: Clip.none,
                    itemBuilder: (context, i) {
                      final plan = widget.plans[i];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(7, 6, 7, 34),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: PlanSwipeCard(
                            plan: plan,
                            isActive: i == _visualIndex,
                            isSelected: widget.selectedPlan?.id == plan.id,
                            height: cardHeight,
                            onTap: () => _goToPage(i),
                            disableAnimations: disableAnim,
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
                    return 'Select ${p.name} '
                        '${formatAttendanceCurrency(p.pricePerMember, p.currency)}';
                  },
                  onTapDot: _goToPage,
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
    final total = plan.pricePerMember * seats;
    final breakdown =
        '${formatAttendanceCurrency(plan.pricePerMember, plan.currency)} × '
        '$seats ${seats == 1 ? 'seat' : 'seats'}';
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
                style: planInter(size: 13.sp),
              ),
              SizedBox(height: 16.h),
              AttendanceV2PrimaryButton(
                label: 'Retry',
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
            'No Attendance plans configured for ${widget.currency}.',
            textAlign: TextAlign.center,
            style: planInter(
              size: 13.5.sp,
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

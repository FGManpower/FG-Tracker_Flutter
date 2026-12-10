import 'dart:async';

import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/PackagePricing/Controller/package_list_controller.dart';
import 'package:fgtracker/app/modules/PackagePricing/widgets/module_feature_list.dart';
import 'package:fgtracker/app/modules/PackagePricing/widgets/module_slider_card.dart';
import 'package:fgtracker/app/modules/PackagePricing/widgets/package_common_widgets.dart';
import 'package:fgtracker/app/modules/PackagePricing/widgets/slider_dots.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Packages & Pricing — animated card slider to pick a module and view its plans.
class PackageListView extends GetView<PackageListController> {
  const PackageListView({super.key});

  static const Color _screenBg = Color(0xFFF4F3FA);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _screenBg,
      appBar: _buildAppBar(context),
      body: SafeArea(
        top: false,
        child: Obx(() => _body(context)),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _screenBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: 54.h.clamp(50.0, 65.0),
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          Semantics(
            label: context.l10n.common_back,
            button: true,
            excludeSemantics: true,
            child: AppBackButton(onTap: () => Get.back()),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  context.l10n.package_title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17.sp.clamp(16.0, 19.0),
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF17142B),
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  context.l10n.package_subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5.sp.clamp(10.5, 13.0),
                    fontFamily: FontFamily.interRegular,
                    color: const Color(0xFF5E5A73),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final items = controller.packages;
    final error = controller.errorMessage.value;

    if (controller.isLoading.value && items.isEmpty) {
      return _skeleton();
    }

    if (items.isEmpty) {
      return PackageStatusView(
        message: error.isNotEmpty ? error : appL10n.package_noPackages,
        isEmpty: error.isEmpty,
        onRetry: () => controller.fetchPackages(),
      );
    }

    return _PackageSliderBody(
      items: items.toList(),
      trialOverview: controller.trialOverview.value,
      statusInfoFor: controller.statusInfoFor,
      onOpenModule: controller.openPackage,
    );
  }

  Widget _skeleton() {
    final placeholder = PackageItem.placeholder();

    return Skeletonizer(
      enabled: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          children: [
            SizedBox(
              height: 360,
              child: ModuleSliderCard(
                item: placeholder,
                isActive: true,
                height: 360,
                onTap: () {},
              ),
            ),
            const SizedBox(height: 16),
            ModuleFeatureList(
              activeItem: placeholder,
              accentColor: const Color(0xFF4F2BFF),
            ),
            const Spacer(),
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFF4F2BFF),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PackageSliderBody extends StatefulWidget {
  final List<PackageItem> items;
  final TrialOverviewModel? trialOverview;
  final ({String text, Color color}) Function(String moduleKey)? statusInfoFor;
  final ValueChanged<PackageItem> onOpenModule;

  const _PackageSliderBody({
    required this.items,
    this.trialOverview,
    this.statusInfoFor,
    required this.onOpenModule,
  });

  @override
  State<_PackageSliderBody> createState() => _PackageSliderBodyState();
}

class _PackageSliderBodyState extends State<_PackageSliderBody>
    with WidgetsBindingObserver {
  static const int _loopMultiplier = 1000;

  late final PageController _pageCtrl = PageController(
    viewportFraction: 0.77,
    initialPage: widget.items.length > 1
        ? widget.items.length * _loopMultiplier
        : 0,
  );

  late int _currentPage = widget.items.length > 1
      ? widget.items.length * _loopMultiplier
      : 0;

  int _activeIndex = 0;
  Timer? _autoPlayTimer;
  bool _userInteracted = false;
  bool _appVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAutoPlay();
  }

  @override
  void didUpdateWidget(covariant _PackageSliderBody oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_activeIndex >= widget.items.length) {
      _activeIndex = 0;
    }

    _syncAutoPlay();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appVisible = state == AppLifecycleState.resumed;
    _syncAutoPlay();
  }

  void _syncAutoPlay() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;

    final shouldRun = !_userInteracted &&
        !reduceMotion &&
        _appVisible &&
        routeCurrent &&
        widget.items.length > 1;

    if (!shouldRun) {
      _autoPlayTimer?.cancel();
      _autoPlayTimer = null;
      return;
    }

    if (_autoPlayTimer != null && _autoPlayTimer!.isActive) return;

    _autoPlayTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_pageCtrl.hasClients || _userInteracted) return;

      final routeActive = ModalRoute.of(context)?.isCurrent ?? true;

      if (!routeActive) return;

      _pageCtrl.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 550),
        curve: const Cubic(0.2, 0.8, 0.2, 1),
      );
    });
  }

  void _stopAutoPlayPermanently() {
    if (_userInteracted) return;

    _userInteracted = true;
    _autoPlayTimer?.cancel();
    _autoPlayTimer = null;
  }

  void _animateToRawPage(int rawPage) {
    _stopAutoPlayPermanently();

    if (!_pageCtrl.hasClients) return;

    _pageCtrl.animateToPage(
      rawPage,
      duration: const Duration(milliseconds: 550),
      curve: const Cubic(0.2, 0.8, 0.2, 1),
    );
  }

  void _animateToModuleIndex(int targetIndex) {
    final count = widget.items.length;

    if (count <= 1) return;

    final currentMod = _currentPage % count;
    int delta = targetIndex - currentMod;

    if (delta > count / 2) delta -= count;
    if (delta < -count / 2) delta += count;

    _animateToRawPage(_currentPage + delta);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoPlayTimer?.cancel();
    _pageCtrl.dispose();
    super.dispose();
  }

  Color _darken(Color color, [double amount = 0.14]) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = _activeIndex.clamp(0, widget.items.length - 1);
    final activeItem = widget.items[safeIndex];
    final activeTheme = ModuleSliderTheme.of(activeItem.moduleKey);
    final buttonDark = _darken(activeTheme.main, 0.14);

    final isEnabled = activeItem.isAvailable ||
        activeItem.moduleKey == PackageModuleKey.attendance ||
        activeItem.moduleKey == PackageModuleKey.bannerAds ||
        activeItem.moduleKey == PackageModuleKey.safeZoneRoute;

    final overview = widget.trialOverview;

    return Column(
      children: [
        if (overview != null &&
            (overview.hasAnyActiveTrial || overview.hasAnyEligibleTrial))
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 8.h),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
              decoration: BoxDecoration(
                color: overview.hasAnyActiveTrial
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: overview.hasAnyActiveTrial
                      ? const Color(0xFFA7F3D0)
                      : const Color(0xFFBFDBFE),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    overview.hasAnyActiveTrial
                        ? Icons.timer_outlined
                        : Icons.card_giftcard_rounded,
                    size: 18.sp,
                    color: overview.hasAnyActiveTrial
                        ? const Color(0xFF059669)
                        : const Color(0xFF2563EB),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      overview.hasAnyActiveTrial
                          ? 'Free Trial Active • Up to ${overview.maxRemainingDays} ${overview.maxRemainingDays == 1 ? 'day' : 'days'} left. Tap any module for details.'
                          : '7-Day Free Trial available! Tap any module below to view details & start your trial.',
                      style: TextStyle(
                        fontSize: 11.5.sp.clamp(11.0, 13.0),
                        fontWeight: FontWeight.w600,
                        color: overview.hasAnyActiveTrial
                            ? const Color(0xFF065F46)
                            : const Color(0xFF1E40AF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxHighlights = widget.items.fold<int>(
                0,
                    (previous, item) => item.highlights.length > previous
                    ? item.highlights.length
                    : previous,
              );

              final estimatedFeaturesHeight =
              maxHighlights == 0 ? 0.0 : (24.0 + maxHighlights * 38.0);

              final availableForCard = constraints.maxHeight -
                  6 -
                  32 -
                  estimatedFeaturesHeight -
                  36;

              final cardHeight = availableForCard.clamp(250.0, 420.0);

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    SizedBox(height: 4.h),
                    SizedBox(
                      height: cardHeight + 28,
                      child: NotificationListener<ScrollStartNotification>(
                        onNotification: (notification) {
                          if (notification.dragDetails != null) {
                            _stopAutoPlayPermanently();
                          }

                          return false;
                        },
                        child: PageView.builder(
                          controller: _pageCtrl,
                          clipBehavior: Clip.none,
                          itemCount: widget.items.length > 1
                              ? null
                              : widget.items.length,
                          onPageChanged: (rawIndex) {
                            setState(() {
                              _currentPage = rawIndex;
                              _activeIndex = rawIndex % widget.items.length;
                            });
                          },
                          itemBuilder: (_, rawIndex) {
                            final moduleIndex = rawIndex % widget.items.length;

                            final item = widget.items[moduleIndex];
                            final isActive = rawIndex == _currentPage;

                            return AnimatedBuilder(
                              animation: _pageCtrl,
                              builder: (context, child) {
                                double page = _currentPage.toDouble();

                                if (_pageCtrl.hasClients &&
                                    _pageCtrl.position.haveDimensions) {
                                  page = _pageCtrl.page ?? page;
                                }

                                final distance =
                                (page - rawIndex).abs().clamp(0.0, 1.0);

                                final progress =
                                Curves.easeOut.transform(1.0 - distance);

                                final scale = 0.86 + (0.14 * progress);
                                final opacity = 0.55 + (0.45 * progress);

                                return Transform.scale(
                                  scale: scale,
                                  alignment: Alignment.center,
                                  child: Opacity(
                                    opacity: opacity,
                                    child: child,
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  6,
                                  4,
                                  6,
                                  24,
                                ),
                                child: ModuleSliderCard(
                                  item: item,
                                  isActive: isActive,
                                  height: cardHeight,
                                  statusLabel: widget.statusInfoFor?.call(item.moduleKey).text,
                                  statusColor: widget.statusInfoFor?.call(item.moduleKey).color,
                                  onTap: () {
                                    if (isActive) {
                                      _stopAutoPlayPermanently();
                                      widget.onOpenModule(item);
                                    } else {
                                      _animateToRawPage(rawIndex);
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SliderDots(
                      items: widget.items,
                      activeIndex: safeIndex,
                      activeColor: activeTheme.main,
                      onDotTap: _animateToModuleIndex,
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
                      child: ModuleFeatureList(
                        activeItem: activeItem,
                        accentColor: activeTheme.main,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
            width: double.infinity,
            height: 54.h.clamp(50.0, 58.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [activeTheme.main, buttonDark],
              ),
              borderRadius: BorderRadius.circular(18.r),
              boxShadow: [
                BoxShadow(
                  color: activeTheme.main.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () {
                  _stopAutoPlayPermanently();
                  widget.onOpenModule(activeItem);
                },
                borderRadius: BorderRadius.circular(18.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  child: Row(
                    children: [
                      Container(
                        width: 36.w,
                        height: 36.w,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          _getModuleButtonIcon(activeItem.moduleKey),
                          size: 18.sp,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          isEnabled
                              ? context.l10n.package_viewPlans
                              : context.l10n.common_comingSoon,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.sp.clamp(14.0, 16.5),
                            fontFamily: FontFamily.interBold,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        width: 36.w,
                        height: 36.w,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 18.sp,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  IconData _getModuleButtonIcon(String moduleKey) {
    switch (moduleKey) {
      case PackageModuleKey.bannerAds:
        return Icons.ads_click_rounded;

      case PackageModuleKey.walkieTalkie:
        return Icons.mic_rounded;

      case PackageModuleKey.attendance:
        return Icons.fact_check_rounded;

      case PackageModuleKey.safeZoneRoute:
        return Icons.gpp_good_rounded;

      default:
        return Icons.auto_awesome_rounded;
    }
  }
}
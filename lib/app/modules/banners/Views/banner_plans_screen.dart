import 'dart:io';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/banners/Views/advertiser_kyc_screen.dart';
import 'package:fgtracker/app/modules/banners/Views/create_banner_ad_screen.dart';
import 'package:fgtracker/app/modules/banners/Views/my_banners_screen.dart';
import 'package:fgtracker/app/modules/banners/Widgets/banner_step_indicator.dart';
import 'package:fgtracker/app/modules/banners/Widgets/kyc_chat_widgets.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

class BannerPlansScreen extends StatefulWidget {
  final UserBannerAdModel? renewBanner;

  const BannerPlansScreen({super.key, this.renewBanner});

  @override
  State<BannerPlansScreen> createState() => _BannerPlansScreenState();
}

class _BannerPlansScreenState extends State<BannerPlansScreen> {
  bool _loading = true;
  bool _loadingPlans = false;
  String? _error;
  String?
      _selectedTargetScope; // null = choose Global / State / City / Pincode first
  List<BannerPlanModel> _allScopePlans = [];
  List<BannerPlanModel> _plans = [];
  BannerPlanModel? _selectedPlan;
  BannerKycStatusResponse? _kycStatus;
  bool _showVerifiedToast = false;

  String _pendingScope = 'city';
  PageController? _planPageCtrl;
  int _planPageIndex = 0;
  int _planCurrentPage = 0;
  static const int _kLoopMultiplier = 1000;

  @override
  void initState() {
    super.initState();
    if (widget.renewBanner != null) {
      final renewScope = widget.renewBanner!.targetScope.trim().toLowerCase();
      if (['all', 'state', 'city', 'pincode'].contains(renewScope)) {
        _selectedTargetScope = renewScope;
        _pendingScope = renewScope;
      }
    }
    _loadInitial();
  }

  @override
  void dispose() {
    _planPageCtrl?.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final kyc = await BannerRepo.getKycStatus();
      List<BannerPlanModel> allPlans = [];
      if (kyc.isVerified || widget.renewBanner != null) {
        allPlans = await BannerRepo.getPlans(
          advertiserType: kyc.profile?.advertiserType,
        );
      }
      if (mounted) {
        setState(() {
          _kycStatus = kyc;
          _allScopePlans = allPlans;
          _loading = false;
        });
      }
      if (_selectedTargetScope != null &&
          (kyc.isVerified || widget.renewBanner != null)) {
        await _loadPlansForScope(_selectedTargetScope!);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  String _effectivePlanScope(BannerPlanModel plan) {
    final raw = plan.targetScope.trim().toLowerCase();
    if (raw == 'state' || raw == 'city' || raw == 'pincode') {
      return raw;
    }
    if (plan.slotNumber != null) {
      final s = plan.slotNumber!;
      if (s <= 5) return 'all';
      if (s <= 8) return 'state';
      if (s <= 11) return 'city';
      return 'pincode';
    }
    return raw.isEmpty ? 'all' : raw;
  }

  Future<void> _loadPlansForScope(String scope) async {
    final target = scope.trim().toLowerCase();
    setState(() {
      _selectedTargetScope = target;
      _loadingPlans = true;
      _error = null;
      _plans = [];
      _selectedPlan = null;
    });
    try {
      final rawPlans = await BannerRepo.getPlans(
        advertiserType: _kycStatus?.profile?.advertiserType,
        targetScope: target,
      );
      final seenIds = <int>{};
      var plans = rawPlans.where((p) {
        if (!seenIds.add(p.id)) return false;
        return _effectivePlanScope(p) == target;
      }).toList()
        ..sort((a, b) {
          final priceCmp = a.pricing.baseAmount.compareTo(b.pricing.baseAmount);
          if (priceCmp != 0) return priceCmp;
          return a.durationDays.compareTo(b.durationDays);
        });
      if (Platform.isIOS && plans.isNotEmpty) {
        final idByPlanId = <int, String>{};
        for (final p in plans) {
          idByPlanId[p.id] = AppleIapService.instance.resolveBannerProductId(
            targetScope: _effectivePlanScope(p),
            durationDays: p.durationDays,
          );
        }
        final storeProducts =
            await AppleIapService.instance.fetchProducts(idByPlanId.values.toSet());
        if (storeProducts.isNotEmpty) {
          plans = plans.map((p) {
            final prod = storeProducts[idByPlanId[p.id]];
            if (prod == null) return p;
            return p.copyWithStorePrice(prod.rawPrice, prod.currencyCode);
          }).toList();
        }
      }
      if (kDebugMode) {
        debugPrint(
          '[BannerPlans] scope=$target raw=${rawPlans.length} filtered=${plans.length} ids=${plans.map((e) => '${e.id}:${e.targetScope}:${e.durationDays}d').toList()}',
        );
      }
      if (mounted) {
        _planPageCtrl?.dispose();
        _planPageCtrl = null;
        setState(() {
          _plans = plans;
          _planCurrentPage = 0;
          _planPageIndex = 0;
          if (plans.isNotEmpty) {
            final renewPlanId = widget.renewBanner?.planId;
            final matchIdx = renewPlanId != null
                ? plans.indexWhere((p) => p.id == renewPlanId)
                : -1;
            if (matchIdx >= 0) {
              _selectedPlan = plans[matchIdx];
              _planPageIndex = matchIdx;
            } else {
              _selectedPlan = plans.first;
            }
          }
          _loadingPlans = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loadingPlans = false;
        });
      }
    }
  }

  Future<void> _loadPlans() async {
    if (_selectedTargetScope == null) {
      await _loadInitial();
    } else {
      await _loadPlansForScope(_selectedTargetScope!);
    }
  }

  Future<void> _openKycChat() async {
    if (_kycStatus == null) return;
    final wasVerified = _kycStatus!.isVerified;
    final ok = await Get.to(
      () => AdvertiserKycScreen(initialStatus: _kycStatus!),
    );
    if (!mounted) return;
    if (ok == true) {
      setState(() => _showVerifiedToast = true);
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _showVerifiedToast = false);
      });
    }
    await _loadPlans();
    if (!wasVerified &&
        (_kycStatus?.isVerified ?? false) &&
        ok != true &&
        mounted) {
      setState(() => _showVerifiedToast = true);
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _showVerifiedToast = false);
      });
    }
  }

  void _onSelectSlot() {
    if (_selectedPlan == null) return;
    Get.to(
      () => CreateBannerAdScreen(
        plan: _selectedPlan!,
        renewBanner: widget.renewBanner,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRenew = widget.renewBanner != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_selectedTargetScope != null) {
          setState(() {
            _selectedTargetScope = null;
            _plans = [];
            _selectedPlan = null;
          });
          return;
        }
        Get.back();
      },
      child: Scaffold(
        backgroundColor: AppColors.primarySecondaryBackground,
        appBar: _buildAppBar(isRenew),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Container(
                color: AppColors.primarySecondaryBackground,
                padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
                child: BannerStepIndicator(
                  currentStep: _selectedTargetScope == null ? 1 : 2,
                  isRenew: isRenew,
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: (_loading || _loadingPlans)
                        ? _buildSkeleton()
                        : _error != null
                            ? _buildStatusView(
                                icon: Icons.error_outline_rounded,
                                message: _error!,
                                buttonLabel: context.l10n.common_retry,
                                onPressed: _loadPlans,
                              )
                            : (_kycStatus != null &&
                                    !_kycStatus!.isVerified &&
                                    widget.renewBanner == null)
                                ? _buildUnverifiedView()
                                : _selectedTargetScope == null
                                    ? _buildScopeSelectorView()
                                    : _plans.isEmpty
                                        ? ListView(
                                            padding: EdgeInsets.fromLTRB(
                                                16.w, 10.h, 16.w, 12.h),
                                            children: [
                                              _buildSelectedScopeBanner(),
                                              SizedBox(height: 36.h),
                                              _buildStatusView(
                                                icon: Icons.campaign_outlined,
                                                message: context.l10n
                                                    .banner_noPlansAvailable,
                                                buttonLabel:
                                                    context.l10n.track_refresh,
                                                onPressed: _loadPlans,
                                              ),
                                            ],
                                          )
                                        : RefreshIndicator(
                                            color: AppColors.primaryDarkblue,
                                            onRefresh: _loadPlans,
                                            child: _buildPlansSwipeView(),
                                          ),
                  ),
                ),
              ),
              if (_showVerifiedToast)
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: KycChatPalette.darkInk,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      context.l10n.banner_verifiedViaChat,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontFamily: FontFamily.interSemiBold,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              if (!_loading &&
                  _error == null &&
                  _kycStatus != null &&
                  !_kycStatus!.isVerified &&
                  widget.renewBanner == null)
                _buildVerifyBottomBar()
              else if (!_loading &&
                  !_loadingPlans &&
                  _error == null &&
                  _selectedTargetScope != null &&
                  _plans.isNotEmpty)
                _buildStickyBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isRenew) {
    return AppBar(
      backgroundColor: ToggleThemeData.darkPurple,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: ToggleThemeData.joinGroupGradient,
        ),
      ),
      elevation: 4,
      centerTitle: false,
      scrolledUnderElevation: 4,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: 64.h.clamp(58.0, 72.0),
      automaticallyImplyLeading: false,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(onTap: () {
        if (_selectedTargetScope != null) {
          setState(() {
            _selectedTargetScope = null;
            _plans = [];
            _selectedPlan = null;
          });
          return;
        }
        Get.back();
      }),
      titleSpacing: 4.w,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isRenew
                ? context.l10n.banner_renewBannerAd
                : context.l10n.banner_bannerAdPlans,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17.5.sp.clamp(16.0, 18.5),
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            isRenew
                ? context.l10n.banner_selectPlanToRenew
                : context.l10n.banner_chooseDurationSlide,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5.sp.clamp(10.0, 11.5),
              fontFamily: FontFamily.interRegular,
              color: AppColors.white.withValues(alpha: 0.80),
            ),
          ),
        ],
      ),
      actions: [
        if (_kycStatus?.isVerified == true)
          Padding(
            padding: EdgeInsets.only(right: isRenew ? 12.w : 6.w),
            child: Tooltip(
              message: context.l10n.banner_verifiedAdvertiserTitle,
              child: Container(
                width: 38.r,
                height: 38.r,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.verified_rounded,
                  size: 24.sp,
                  color: const Color(0xFF6EE7B7),
                ),
              ),
            ),
          ),
        if (!isRenew)
          Padding(
            padding: EdgeInsets.only(right: 12.w),
            child: GestureDetector(
              onTap: () => Get.to(() => const MyBannersScreen()),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.layers_outlined,
                      size: 13.5.sp,
                      color: ToggleThemeData.darkPurple,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      context.l10n.banner_myShort,
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: ToggleThemeData.darkPurple,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _scopeTitle(String scope) {
    switch (scope) {
      case 'state':
        return 'State-Wise';
      case 'city':
        return 'City-Wise';
      case 'pincode':
        return 'Pincode-Wise';
      default:
        return 'Global';
    }
  }

  String _scopeSubtitle(String scope) {
    switch (scope) {
      case 'state':
        return 'Slides 6–8 • Target users across selected state(s)';
      case 'city':
        return 'Slides 9–11 • Target users in selected city/cities';
      case 'pincode':
        return 'Slides 12–14 • Hyper-local targeting by pincode(s)';
      default:
        return 'Slides 1–5 • Shown to all users worldwide';
    }
  }

  IconData _scopeIcon(String scope) {
    switch (scope) {
      case 'state':
        return Icons.map_outlined;
      case 'city':
        return Icons.location_city_rounded;
      case 'pincode':
        return Icons.pin_drop_outlined;
      default:
        return Icons.public_rounded;
    }
  }

  String _scopeSlidesPill(String scope) {
    switch (scope) {
      case 'city':
        return 'Slides 9–11';
      case 'state':
        return 'Slides 6–8';
      case 'pincode':
        return 'Slides 12–14';
      default:
        return 'Slides 1–5';
    }
  }

  Widget _buildSwipeDots({
    required int count,
    required int activeIndex,
    required Color activeColor,
    required ValueChanged<int> onDotTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final isActive = i == activeIndex;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onDotTap(i),
            child: SizedBox(
              width: isActive ? 36 : 28,
              height: 28,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: const Cubic(0.2, 0.8, 0.2, 1),
                  width: isActive ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isActive ? activeColor : const Color(0xFFD6D2E6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  String _scopeGridTitle(String scope) {
    switch (scope) {
      case 'state':
        return 'State';
      case 'city':
        return 'City';
      case 'pincode':
        return 'Pincode';
      default:
        return 'Global';
    }
  }

  String _scopeGridSubtitle(String scope) {
    switch (scope) {
      case 'state':
        return 'Users in one state';
      case 'city':
        return 'Users in one city';
      case 'pincode':
        return 'Users in one area';
      default:
        return 'All app users';
    }
  }

  BannerPlanModel? _lowestPlanForScope(String scope) {
    final target = scope.trim().toLowerCase();
    final matching = _allScopePlans
        .where((p) => _effectivePlanScope(p) == target)
        .toList()
      ..sort((a, b) {
        final cmp = a.pricing.baseAmount.compareTo(b.pricing.baseAmount);
        if (cmp != 0) return cmp;
        return a.durationDays.compareTo(b.durationDays);
      });
    return matching.isNotEmpty ? matching.first : null;
  }

  String _scopeShortPrice(String scope) {
    final minPlan = _lowestPlanForScope(scope);
    if (minPlan != null) {
      return minPlan.pricing.formatAmount(minPlan.pricing.totalAmount);
    }
    return 'No plans';
  }

  String _scopeShortDuration(String scope) {
    final minPlan = _lowestPlanForScope(scope);
    if (minPlan != null) {
      return '/${minPlan.durationDays} days';
    }
    return '';
  }

  ({Color accent, Color iconBg, Color cardBg, Color pillBg}) _scopeGridColors(
      String scope) {
    switch (scope) {
      case 'state':
        return (
          accent: const Color(0xFF0E7490),
          iconBg: const Color(0xFFE0F2FE),
          cardBg: const Color(0xFFF0F9FF),
          pillBg: const Color(0xFFE0F2FE),
        );
      case 'city':
        return (
          accent: const Color(0xFFB43C0A),
          iconBg: const Color(0xFFB43C0A),
          cardBg: const Color(0xFFFDF3EE),
          pillBg: const Color(0xFFFBE6DA),
        );
      case 'pincode':
        return (
          accent: const Color(0xFFBE185D),
          iconBg: const Color(0xFFFCE7F3),
          cardBg: const Color(0xFFFDF2F8),
          pillBg: const Color(0xFFFCE7F3),
        );
      default:
        return (
          accent: const Color(0xFF5338EE),
          iconBg: const Color(0xFFEDE9FE),
          cardBg: const Color(0xFFF5F3FF),
          pillBg: const Color(0xFFEDE9FE),
        );
    }
  }

  Widget _buildScopeSelectorView() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
            children: [
              Text(
                'Choose target area',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: AppColors.authTextNavy,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                'Pick who sees your banner. Smaller area = lower price.',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interRegular,
                  color: AppColors.primarySecondaryElementText,
                ),
              ),
              SizedBox(height: 14.h),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _buildScopeGridCard('all')),
                    SizedBox(width: 10.w),
                    Expanded(child: _buildScopeGridCard('state')),
                  ],
                ),
              ),
              SizedBox(height: 10.h),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _buildScopeGridCard('city')),
                    SizedBox(width: 10.w),
                    Expanded(child: _buildScopeGridCard('pincode')),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF7DC),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFF6E39C)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 16.sp,
                      color: const Color(0xFFB45309),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'Global shows to everyone. State, City and Pincode show only to users in that place.',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          height: 1.35,
                          fontFamily: FontFamily.interMedium,
                          color: const Color(0xFF78350F),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.primaryBackground,
            boxShadow: [
              BoxShadow(
                color: AppColors.authTextNavy.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_scopeGridTitle(_pendingScope)} · from',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontFamily: FontFamily.interMedium,
                            color: AppColors.primarySecondaryElementText,
                          ),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          '${_scopeShortPrice(_pendingScope)}+',
                          style: TextStyle(
                            fontSize: 20.sp,
                            fontFamily: FontFamily.interBold,
                            fontWeight: FontWeight.w800,
                            color: AppColors.authTextNavy,
                          ),
                        ),
                        Text(
                          (_lowestPlanForScope(_pendingScope)?.pricing.gstPercent ?? 18) > 0
                              ? 'incl. ${(_lowestPlanForScope(_pendingScope)?.pricing.gstPercent ?? 18).toStringAsFixed(0)}% GST'
                              : '0% GST',
                          style: TextStyle(
                            fontSize: 10.5.sp,
                            fontFamily: FontFamily.interRegular,
                            color: AppColors.primarySecondaryElementText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ToggleThemeData.darkPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(horizontal: 24.w),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                      onPressed: () => _loadPlansForScope(_pendingScope),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Next',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          const Icon(Icons.arrow_forward_rounded, size: 17),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScopeGridCard(String scope) {
    final isSelected = _pendingScope == scope;
    final palette = _scopeGridColors(scope);
    final bool solidIconBox = isSelected || scope == 'city';

    return GestureDetector(
      onTap: () => setState(() => _pendingScope = scope),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(13.w),
        decoration: BoxDecoration(
          color: isSelected ? palette.cardBg : AppColors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: isSelected ? palette.accent : AppColors.textbordercolor,
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? palette.accent.withValues(alpha: 0.12)
                  : AppColors.authTextNavy.withValues(alpha: 0.03),
              blurRadius: isSelected ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: solidIconBox ? palette.accent : palette.iconBg,
                    borderRadius: BorderRadius.circular(11.r),
                  ),
                  child: Icon(
                    _scopeIcon(scope),
                    size: 20.sp,
                    color: solidIconBox ? Colors.white : palette.accent,
                  ),
                ),
                const Spacer(),
                if (isSelected)
                  Container(
                    width: 22.w,
                    height: 22.w,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 14.sp,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              _scopeGridTitle(scope),
              style: TextStyle(
                fontSize: 15.sp,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: AppColors.authTextNavy,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              _scopeGridSubtitle(scope),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontFamily: FontFamily.interRegular,
                color: AppColors.primarySecondaryElementText,
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: palette.pillBg,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                _scopeSlidesPill(scope),
                style: TextStyle(
                  fontSize: 10.sp,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: palette.accent,
                ),
              ),
            ),
            SizedBox(height: 10.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'from ',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontFamily: FontFamily.interRegular,
                        color: AppColors.primarySecondaryElementText,
                      ),
                    ),
                    TextSpan(
                      text: _scopeShortPrice(scope),
                      style: TextStyle(
                        fontSize: 15.5.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w800,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                    TextSpan(
                      text: _scopeShortDuration(scope),
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontFamily: FontFamily.interRegular,
                        color: AppColors.primarySecondaryElementText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const List<({Color main, Color dark})> _planCardPalettes = [
    (main: Color(0xFF4F2BFF), dark: Color(0xFF2E1A9E)),
    (main: Color(0xFF1D6FE0), dark: Color(0xFF14529E)),
    (main: Color(0xFF12805C), dark: Color(0xFF0B5A40)),
    (main: Color(0xFFC2410C), dark: Color(0xFF8A2D08)),
    (main: Color(0xFFBE185D), dark: Color(0xFF831843)),
  ];

  ({Color main, Color dark}) _planPalette(int index) =>
      _planCardPalettes[index % _planCardPalettes.length];

  Widget _buildPlansSwipeView() {
    final lowestPerDay = _plans.isNotEmpty
        ? _plans
            .map((pl) => pl.pricing.baseAmount / pl.durationDays)
            .reduce((a, b) => a < b ? a : b)
        : double.infinity;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 460;
        final double targetViewport = isWide ? 0.58 : 0.72;
        if (_planPageCtrl == null ||
            (_planPageCtrl!.viewportFraction - targetViewport).abs() > 0.01) {
          _planPageCtrl?.dispose();
          final initialRaw = _plans.length > 1
              ? _plans.length * _kLoopMultiplier + _planPageIndex
              : 0;
          _planCurrentPage = initialRaw;
          _planPageCtrl = PageController(
            viewportFraction: targetViewport,
            initialPage: initialRaw,
          );
        }
        final pageCtrl = _planPageCtrl!;
        final safeIndex = _planPageIndex.clamp(0, _plans.length - 1);
        final double availableCardHeight =
            (constraints.maxHeight * 0.48).clamp(220.0, 275.0);

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.only(top: 4.h, bottom: 10.h),
          child: ConstrainedBox(
            constraints:
                BoxConstraints(minHeight: constraints.maxHeight - 14.h),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 8.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_plans.length} ${_scopeTitle(_selectedTargetScope ?? 'all')} Plan${_plans.length == 1 ? '' : 's'} (Low to High)',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF5E5A73),
                        ),
                      ),
                      Text(
                        '${safeIndex + 1} / ${_plans.length}',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: FontFamily.interBold,
                          fontWeight: FontWeight.w700,
                          color: _planPalette(safeIndex).main,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: availableCardHeight + 16,
                  child: ClipRect(
                    child: PageView.builder(
                      key: ValueKey(
                        'deck_${_selectedTargetScope}_${_plans.map((p) => p.id).join("_")}',
                      ),
                      controller: pageCtrl,
                      clipBehavior: Clip.none,
                      itemCount: _plans.length > 1 ? null : _plans.length,
                      onPageChanged: (rawIndex) {
                        final idx = rawIndex % _plans.length;
                        setState(() {
                          _planCurrentPage = rawIndex;
                          _planPageIndex = idx;
                          _selectedPlan = _plans[idx];
                        });
                      },
                      itemBuilder: (_, rawIndex) {
                        final index = rawIndex % _plans.length;
                        final plan = _plans[index];
                        final cardTheme = _planPalette(index);
                        final isActive = rawIndex == _planCurrentPage;
                        final perDay =
                            plan.pricing.baseAmount / plan.durationDays;
                        final isBestValue =
                            (perDay - lowestPerDay).abs() < 0.01;
                        return AnimatedBuilder(
                          animation: pageCtrl,
                          builder: (context, child) {
                            double page = _planCurrentPage.toDouble();
                            if (pageCtrl.hasClients &&
                                pageCtrl.position.haveDimensions) {
                              page = pageCtrl.page ?? page;
                            }
                            final distance =
                                (page - rawIndex).abs().clamp(0.0, 1.0);
                            final progress =
                                Curves.easeOut.transform(1.0 - distance);
                            final scale = 0.90 + (0.10 * progress);
                            final opacity = 0.55 + (0.45 * progress);
                            return Transform.scale(
                              scale: scale,
                              alignment: Alignment.center,
                              child: Opacity(opacity: opacity, child: child),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(7, 2, 7, 14),
                            child: _buildSwipePlanCard(
                              plan: plan,
                              theme: cardTheme,
                              isActive: isActive,
                              isBestValue: isBestValue,
                              onTap: () {
                                setState(() {
                                  _planCurrentPage = rawIndex;
                                  _planPageIndex = index;
                                  _selectedPlan = plan;
                                });
                                if (!isActive && pageCtrl.hasClients) {
                                  pageCtrl.animateToPage(
                                    rawIndex,
                                    duration: const Duration(milliseconds: 550),
                                    curve: const Cubic(0.2, 0.8, 0.2, 1),
                                  );
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                _buildSwipeDots(
                  count: _plans.length,
                  activeIndex: safeIndex,
                  activeColor: _planPalette(safeIndex).main,
                  onDotTap: (i) {
                    final targetRaw = _plans.length > 1
                        ? _planCurrentPage -
                            (_planCurrentPage % _plans.length) +
                            i
                        : i;
                    setState(() {
                      _planCurrentPage = targetRaw;
                      _planPageIndex = i;
                      _selectedPlan = _plans[i];
                    });
                    if (pageCtrl.hasClients) {
                      pageCtrl.animateToPage(
                        targetRaw,
                        duration: const Duration(milliseconds: 420),
                        curve: const Cubic(0.2, 0.8, 0.2, 1),
                      );
                    }
                  },
                ),
                SizedBox(height: 10.h),
                if (_plans.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18.w),
                    child: _buildPlanPointsSection(
                      _plans[safeIndex],
                      _planPalette(safeIndex).main,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlanPointsSection(BannerPlanModel plan, Color accentColor) {
    final p = plan.pricing;
    final scope = plan.targetScope;
    final String slidePoint;
    if (plan.slotNumber != null) {
      final s = plan.slotNumber!;
      final tierLabel = s <= 5
          ? context.l10n.banner_scopeGlobal
          : (s <= 8
              ? context.l10n.banner_scopeStateWise
              : (s <= 11
                  ? context.l10n.banner_scopeCityWise
                  : context.l10n.banner_scopePincodeWise));
      slidePoint = context.l10n.banner_slideWithTier(s, tierLabel);
    } else {
      slidePoint = '${_scopeTitle(scope)} • ${_scopeSlidesPill(scope)}';
    }

    final String reachPoint = scope == 'all'
        ? 'Shown to all app users worldwide'
        : 'Target up to ${plan.maxLocations} ${scope == 'state' ? (plan.maxLocations == 1 ? 'state' : 'states') : (scope == 'city' ? (plan.maxLocations == 1 ? 'city' : 'cities') : (plan.maxLocations == 1 ? 'pincode' : 'pincodes'))}';

    final points = <String>[
      '$slidePoint • $reachPoint',
      p.gstPercent > 0
          ? 'Total ${p.formatAmount(p.totalAmount)} (incl. ${p.gstPercent.toStringAsFixed(0)}% GST)'
          : context.l10n.banner_pricesExcludeGst(
              p.gstPercent.toStringAsFixed(0),
            ),
      '${plan.durationDays} Days live home-screen banner display',
      if (plan.description != null && plan.description!.trim().isNotEmpty)
        plan.description!.trim(),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.pkg_whatYouGet,
          style: TextStyle(
            fontSize: 11.sp.clamp(10.5, 12.0),
            letterSpacing: 0.48,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF5E5A73),
          ),
        ),
        SizedBox(height: 6.h),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOut,
          child: Column(
            key: ValueKey(plan.id),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: points.asMap().entries.map((entry) {
              final isLast = entry.key == points.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 5.h),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 11.w,
                    vertical: 7.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22.w.clamp(20.0, 24.0),
                        height: 22.w.clamp(20.0, 24.0),
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 13.sp.clamp(12.0, 15.0),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 12.5.sp.clamp(11.5, 14.0),
                            fontFamily: FontFamily.interSemiBold,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF17142B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSwipePlanCard({
    required BannerPlanModel plan,
    required ({Color main, Color dark}) theme,
    required bool isActive,
    required bool isBestValue,
    required VoidCallback onTap,
  }) {
    final isSelected = _selectedPlan?.id == plan.id;
    final p = plan.pricing;
    final perDay = p.baseAmount / plan.durationDays;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: const Cubic(0.2, 0.8, 0.2, 1),
      decoration: BoxDecoration(
        color: theme.dark,
        borderRadius: BorderRadius.circular(28),
        boxShadow: isActive
            ? const [
                BoxShadow(
                  color: Color.fromRGBO(23, 20, 43, 0.22),
                  blurRadius: 40,
                  offset: Offset(0, 18),
                ),
              ]
            : const [],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    color: theme.main,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 5.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${plan.durationDays} ${context.l10n.banner_daysUpper}',
                            style: TextStyle(
                              fontSize: 11.sp,
                              letterSpacing: 0.6,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (isBestValue) ...[
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: KycChatPalette.successBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 11,
                                  color: KycChatPalette.successText,
                                ),
                                SizedBox(width: 2.w),
                                Text(
                                  context.l10n.banner_bestValue,
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontFamily: FontFamily.interBold,
                                    fontWeight: FontWeight.w700,
                                    color: KycChatPalette.successText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (isSelected)
                          Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: theme.dark,
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      plan.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.sp.clamp(15.0, 18.0).toDouble(),
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.90),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            p.formatAmount(p.baseAmount),
                            style: const TextStyle(
                              fontSize: 44,
                              height: 1.05,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            context.l10n.banner_perDayPrice(
                              p.formatAmount(perDay),
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontFamily: FontFamily.interMedium,
                              color: Colors.white.withValues(alpha: 0.85),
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
      ),
    );
  }

  Widget _buildSelectedScopeBanner() {
    final scope = _selectedTargetScope ?? 'all';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: ToggleThemeData.darkPurple.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: ToggleThemeData.darkPurple.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(_scopeIcon(scope),
              color: ToggleThemeData.darkPurple, size: 20.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_scopeTitle(scope)} Plans',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextNavy,
                  ),
                ),
                Text(
                  _scopeSubtitle(scope),
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AppColors.primarySecondaryElementText,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _selectedTargetScope = null;
              _plans = [];
              _selectedPlan = null;
            }),
            child: Text(
              'Change',
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: ToggleThemeData.darkPurple,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar() {
    final p = _selectedPlan?.pricing;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        boxShadow: [
          BoxShadow(
            color: AppColors.authTextNavy.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.banner_totalPayable,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontFamily: FontFamily.interRegular,
                        color: AppColors.primarySecondaryElementText,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      p != null ? p.formatAmount(p.totalAmount) : '—',
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w800,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                    if (p != null && p.gstPercent > 0)
                      Text(
                        context.l10n
                            .banner_inclGst(p.formatAmount(p.gstAmount)),
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          fontFamily: FontFamily.interRegular,
                          color: AppColors.primarySecondaryElementText,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: KycChatPalette.primaryGradient,
                    borderRadius: BorderRadius.circular(24.r),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                    ),
                    onPressed: _onSelectSlot,
                    child: Text(
                      p != null && _selectedPlan != null
                          ? context.l10n.banner_bookPlanWithPrice(
                              _selectedPlan!.name,
                              p.formatAmount(p.totalAmount),
                            )
                          : context.l10n.banner_selectSlot,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5.sp.clamp(12.5, 15.0),
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
        children: [
          Container(
            height: 38.h,
            decoration: BoxDecoration(
              color: AppColors.authIconBgCircle,
              borderRadius: BorderRadius.circular(10.r),
            ),
          ),
          SizedBox(height: 10.h),
          ...List.generate(
            3,
            (i) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Container(
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: AppColors.primaryBackground,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: AppColors.textbordercolor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 22.w,
                      height: 22.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.textbordercolor, width: 1.5),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('14 Days Plan',
                              style: TextStyle(fontSize: 15.sp)),
                          SizedBox(height: 3.h),
                          Text('Any slide 1–5',
                              style: TextStyle(fontSize: 12.sp)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('₹499.00', style: TextStyle(fontSize: 16.sp)),
                        SizedBox(height: 2.h),
                        Text('₹36/day', style: TextStyle(fontSize: 11.sp)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnverifiedView() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
      children: [
        const BannerVerifyPromptCard(),
        if (_plans.isNotEmpty) ...[
          SizedBox(height: 12.h),
          ..._plans.map(
            (plan) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: GestureDetector(
                onTap: _openKycChat,
                child: Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: KycChatPalette.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.banner_planNameAndDays(
                                plan.name,
                                plan.durationDays,
                              ),
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                                color: KycChatPalette.darkInk,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              plan.targetScope == 'all'
                                  ? context.l10n.banner_allGroups
                                  : context.l10n.banner_locationWise,
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontFamily: FontFamily.interRegular,
                                color: KycChatPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1EFF7),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: KycChatPalette.muted,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              context.l10n.banner_locked,
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                fontFamily: FontFamily.interSemiBold,
                                fontWeight: FontWeight.w600,
                                color: KycChatPalette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVerifyBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primaryBackground,
        border: Border(top: BorderSide(color: KycChatPalette.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              gradient: KycChatPalette.primaryGradient,
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24.r),
                ),
              ),
              onPressed: _openKycChat,
              child: Text(
                context.l10n.banner_verifyInChat,
                style: TextStyle(
                  fontSize: 14.5.sp.clamp(13.5, 16.0),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusView({
    required IconData icon,
    required String message,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Container(
          padding: EdgeInsets.all(24.w),
          decoration: BoxDecoration(
            color: AppColors.primaryBackground,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.textbordercolor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52.w,
                height: 52.w,
                decoration: const BoxDecoration(
                  color: AppColors.authIconBgCircle,
                  shape: BoxShape.circle,
                ),
                child:
                    Icon(icon, size: 26.sp, color: AppColors.primaryDarkblue),
              ),
              SizedBox(height: 14.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5.sp,
                  fontFamily: FontFamily.interMedium,
                  color: AppColors.primarySecondaryElementText,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 16.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryDarkblue,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  minimumSize: Size(120.w, 42.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                onPressed: onPressed,
                child: Text(
                  buttonLabel,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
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

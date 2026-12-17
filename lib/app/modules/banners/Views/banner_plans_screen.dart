import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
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
  String? _selectedTargetScope; // null = choose Global / State / City / Pincode first
  List<BannerPlanModel> _plans = [];
  BannerPlanModel? _selectedPlan;
  BannerKycStatusResponse? _kycStatus;
  bool _showVerifiedToast = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final kyc = await BannerRepo.getKycStatus();
      if (mounted) {
        setState(() {
          _kycStatus = kyc;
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

  Future<void> _loadPlansForScope(String scope) async {
    setState(() {
      _selectedTargetScope = scope;
      _loadingPlans = true;
      _error = null;
      _plans = [];
      _selectedPlan = null;
    });
    try {
      final plans = await BannerRepo.getPlans(
        advertiserType: _kycStatus?.profile?.advertiserType,
        targetScope: scope,
      );
      if (mounted) {
        setState(() {
          _plans = plans;
          if (plans.isNotEmpty) _selectedPlan = plans.first;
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
              child: BannerStepIndicator(currentStep: 1, isRenew: isRenew),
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
                                              message: context
                                                  .l10n.banner_noPlansAvailable,
                                              buttonLabel:
                                                  context.l10n.track_refresh,
                                              onPressed: _loadPlans,
                                            ),
                                          ],
                                        )
                                      : RefreshIndicator(
                                          color: AppColors.primaryDarkblue,
                                          onRefresh: _loadPlans,
                                          child: ListView(
                                            physics:
                                                const AlwaysScrollableScrollPhysics(
                                              parent: BouncingScrollPhysics(),
                                            ),
                                            padding: EdgeInsets.fromLTRB(
                                                16.w, 10.h, 16.w, 12.h),
                                            children: [
                                              _buildSelectedScopeBanner(),
                                              SizedBox(height: 10.h),
                                              _buildInfoRow(),
                                              SizedBox(height: 10.h),
                                              ..._plans.asMap().entries.map((e) {
                                                final isLast =
                                                    e.key == _plans.length - 1;
                                                return Column(
                                                  children: [
                                                    _buildPlanCard(e.value),
                                                    if (!isLast)
                                                      SizedBox(height: 10.h),
                                                  ],
                                                );
                                              }),
                                              SizedBox(height: 8.h),
                                              Text(
                                                context.l10n
                                                    .banner_pricesExcludeGst(
                                                  _selectedPlan
                                                          ?.pricing.gstPercent
                                                          .toStringAsFixed(0) ??
                                                      '18',
                                                ),
                                                style: TextStyle(
                                                  fontSize: 12.sp,
                                                  fontFamily:
                                                      FontFamily.interRegular,
                                                  color: AppColors
                                                      .primarySecondaryElementText,
                                                ),
                                              ),
                                            ],
                                          ),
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
  Widget _buildInfoRow() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            KycChatPalette.selectedPlanBg,
            AppColors.authIconBgCircle.withValues(alpha: 0.65),
          ],
        ),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.primaryDarkblue.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28.w,
            height: 28.w,
            decoration: BoxDecoration(
              color: AppColors.primaryDarkblue.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 15.sp,
              color: AppColors.primaryDarkblue,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              context.l10n.banner_longerPlansSaveMore,
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
                color: AppColors.authTextNavy,
              ),
            ),
          ),
        ],
      ),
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

  Widget _buildScopeSelectorView() {
    const scopes = ['all', 'state', 'city', 'pincode'];
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
      children: [
        Text(
          'Where do you want to show your ad?',
          style: TextStyle(
            fontSize: 16.sp,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: AppColors.authTextNavy,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          'Choose a target reach first to view its Day & Month-wise plans.',
          style: TextStyle(
            fontSize: 12.5.sp,
            fontFamily: FontFamily.interRegular,
            color: AppColors.primarySecondaryElementText,
          ),
        ),
        SizedBox(height: 14.h),
        ...scopes.map((scope) {
          return Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: InkWell(
              borderRadius: BorderRadius.circular(14.r),
              onTap: () => _loadPlansForScope(scope),
              child: Container(
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: AppColors.textbordercolor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44.w,
                      height: 44.w,
                      decoration: BoxDecoration(
                        color:
                            ToggleThemeData.darkPurple.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        _scopeIcon(scope),
                        color: ToggleThemeData.darkPurple,
                        size: 22.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _scopeTitle(scope),
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: AppColors.authTextNavy,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            _scopeSubtitle(scope),
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontFamily: FontFamily.interRegular,
                              color: AppColors.primarySecondaryElementText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16.sp,
                      color: AppColors.primarySecondaryElementText,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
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
          Icon(_scopeIcon(scope), color: ToggleThemeData.darkPurple, size: 20.sp),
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

  Widget _buildPlanCard(BannerPlanModel plan) {
    final isSelected = _selectedPlan?.id == plan.id;
    final p = plan.pricing;
    final perDay = p.baseAmount / plan.durationDays;
    String slideText;
    IconData scopeIcon;
    if (plan.slotNumber != null) {
      final s = plan.slotNumber!;
      final tierLabel = s <= 5
          ? context.l10n.banner_scopeGlobal
          : (s <= 8
              ? context.l10n.banner_scopeStateWise
              : (s <= 11
                  ? context.l10n.banner_scopeCityWise
                  : context.l10n.banner_scopePincodeWise));
      slideText = context.l10n.banner_slideWithTier(s, tierLabel);
      scopeIcon = s <= 5 ? Icons.public_rounded : Icons.location_on_outlined;
    } else {
      switch (plan.targetScope) {
        case 'state':
          slideText = context.l10n.banner_stateWiseSlides;
          scopeIcon = Icons.location_on_outlined;
          break;
        case 'city':
          slideText = context.l10n.banner_cityWiseSlides;
          scopeIcon = Icons.location_city_rounded;
          break;
        case 'pincode':
          slideText = context.l10n.banner_pincodeWiseSlides;
          scopeIcon = Icons.pin_drop_outlined;
          break;
        default:
          slideText = context.l10n.banner_globalSlides;
          scopeIcon = Icons.public_rounded;
      }
    }

    // "Best value" = lowest per-day cost among all plans
    final lowestPerDay = _plans.isNotEmpty
        ? _plans
            .map((pl) => pl.pricing.baseAmount / pl.durationDays)
            .reduce((a, b) => a < b ? a : b)
        : double.infinity;
    final isBestValue = (perDay - lowestPerDay).abs() < 0.01;

    return GestureDetector(
      onTap: () => setState(() => _selectedPlan = plan),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: isSelected
              ? KycChatPalette.selectedPlanBg
              : AppColors.primaryBackground,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color:
                isSelected ? KycChatPalette.primary : AppColors.textbordercolor,
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.primaryDarkblue.withValues(alpha: 0.14)
                  : AppColors.authTextNavy.withValues(alpha: 0.04),
              blurRadius: isSelected ? 14 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Duration badge
            Container(
              width: 46.w.clamp(42.0, 52.0),
              height: 46.w.clamp(42.0, 52.0),
              decoration: BoxDecoration(
                gradient: isSelected ? KycChatPalette.primaryGradient : null,
                color: isSelected ? null : KycChatPalette.lavenderBg,
                borderRadius: BorderRadius.circular(12.r),
                border: isSelected
                    ? null
                    : Border.all(color: KycChatPalette.cardBorder),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${plan.durationDays}',
                    style: TextStyle(
                      fontSize: 15.sp,
                      height: 1.05,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : AppColors.authTextNavy,
                    ),
                  ),
                  Text(
                    context.l10n.banner_daysUpper,
                    style: TextStyle(
                      fontSize: 8.5.sp,
                      letterSpacing: 0.5,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.85)
                          : KycChatPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            // Plan info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 4.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        plan.name,
                        style: TextStyle(
                          fontSize: 14.5.sp,
                          fontFamily: FontFamily.interBold,
                          fontWeight: FontWeight.w700,
                          color: AppColors.authTextNavy,
                        ),
                      ),
                      if (isBestValue)
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 7.w, vertical: 2.5.h),
                          decoration: BoxDecoration(
                            color: KycChatPalette.successBg,
                            borderRadius: BorderRadius.circular(20.r),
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
                                  fontFamily: FontFamily.interSemiBold,
                                  fontWeight: FontWeight.w700,
                                  color: KycChatPalette.successText,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 5.h),
                  Row(
                    children: [
                      Icon(
                        scopeIcon,
                        size: 13.sp,
                        color: AppColors.primaryDarkblue,
                      ),
                      SizedBox(width: 4.w),
                      Expanded(
                        child: Text(
                          slideText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontFamily: FontFamily.interMedium,
                            color: KycChatPalette.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            // Price block
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  p.formatAmount(p.baseAmount),
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w800,
                    color: AppColors.authTextNavy,
                  ),
                ),
                SizedBox(height: 3.h),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.8)
                        : KycChatPalette.lavenderBg,
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    context.l10n.banner_perDayPrice(p.formatAmount(perDay)),
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDarkblue,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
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
                        context.l10n.banner_inclGst(p.formatAmount(p.gstAmount)),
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

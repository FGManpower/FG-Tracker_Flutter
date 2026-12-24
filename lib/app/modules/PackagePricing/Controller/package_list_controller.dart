import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/package_api_error.dart';
import 'package:fgtracker/app/Data/Repositories/package_pricing_repo.dart';
import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_trial_details_screen.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_plans_screen.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/global_widget/plan_status_badge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
/// Packages & Pricing: one card per module, all from GET /api/packages.
/// Walkie-Talkie opens its existing plan screen; the rest are "Coming soon".
class PackageListController extends GetxController {
  /// Injected in tests; defaults to the real API
  final Future<PackageListResponse> Function() _load;

  PackageListController({Future<PackageListResponse> Function()? loader})
      : _load = loader ?? PackagePricingRepo.getPackages;

  final RxList<PackageItem> packages = <PackageItem>[].obs;
  final RxBool isLoading = false.obs;
  final Rx<TrialOverviewModel?> trialOverview = Rx<TrialOverviewModel?>(null);

  /// Friendly text for the error state ('' = no error)
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<HomeController>()) {
      final cached = Get.find<HomeController>().initializeModel.value?.data?.trialOverview;
      if (cached != null) {
        trialOverview.value = cached;
      }
    }
    fetchPackages();
  }

  /// [silent] keeps the current list on screen (pull-to-refresh, return
  /// from a purchase) instead of showing the skeleton.
  Future<void> fetchPackages({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = '';
    try {
      final results = await Future.wait([
        _load(),
        TrialOverviewRepo.getTrialOverview().catchError((_) =>
            trialOverview.value ??
            TrialOverviewModel(
              trialDays: 7,
              hasAnyActiveTrial: false,
              hasAnyEligibleTrial: false,
              activeTrialCount: 0,
              maxRemainingDays: 0,
              shouldShowTrialOverview: false,
              modules: const [],
            )),
      ]);
      final res = results[0] as PackageListResponse;
      final overview = results[1] as TrialOverviewModel;
      if (overview.modules.isNotEmpty) {
        trialOverview.value = overview;
      }
      final list = res.packages
          .where((p) =>
              p.moduleKey.isNotEmpty &&
              // Live Tracking commented out on Packages & Pricing screen
              p.moduleKey != PackageModuleKey.liveTracking)
          .toList();
      if (!list.any((p) => p.moduleKey == PackageModuleKey.bannerAds)) {
        list.add(
          PackageItem(
            moduleKey: PackageModuleKey.bannerAds,
            title: appL10n.package_bannerAdsTitle,
            tagline: appL10n.package_bannerAdsTagline,
            themeColor: '#4F46E5',
            badge: appL10n.package_bannerAdsBadge,
            isAvailable: true,
            highlights: [
              appL10n.package_bannerAdsHighlight1,
              appL10n.package_bannerAdsHighlight2,
              appL10n.package_bannerAdsHighlight3,
            ],
            sortOrder: 0,
          ),
        );
      }
      list.sort((a, b) {
        final byPriority = _sequencePriority(a.moduleKey)
            .compareTo(_sequencePriority(b.moduleKey));
        return byPriority != 0
            ? byPriority
            : a.sortOrder.compareTo(b.sortOrder);
      });
      packages.assignAll(list);
    } catch (e) {
      final message = _friendly(e);
      if (kDebugMode) AppLog.d('[PackageList] fetch failed: $e');
      if (packages.isEmpty) {
        errorMessage.value = message;
      } else {
        Utils().fluttertoast(message);
      }
    } finally {
      isLoading.value = false;
    }
  }

  static int _sequencePriority(String moduleKey) => switch (moduleKey) {
        PackageModuleKey.bannerAds => 0,
        PackageModuleKey.walkieTalkie => 1,
        PackageModuleKey.attendance => 2,
        _ => 3,
      };

  static String _friendly(Object e) => e is PackageApiException
      ? e.userMessage
      : appL10n.common_somethingWentWrong;

  ({String text, Color color}) statusInfoFor(String moduleKey) {
    final overview = trialOverview.value;
    final homeController =
        Get.isRegistered<HomeController>() ? Get.find<HomeController>() : null;

    if (moduleKey == PackageModuleKey.bannerAds) {
      final info = AppPlanStatusInfo.resolve();
      return (text: info.label, color: info.color);
    }

    if (moduleKey == PackageModuleKey.walkieTalkie) {
      final walkieTrial = overview?.moduleByKey('walkie');
      final bool isLiveSubscribed =
          (homeController?.isWalkieSubscribed ?? false) ||
              (walkieTrial?.hasActiveSubscription ?? false) ||
              (walkieTrial?.status == 'subscribed');
      final bool isSubExpired =
          homeController?.isWalkieSubscriptionExpired ?? false;
      final bool isTrialExpired = (walkieTrial?.isTrialExpired ?? false) ||
          (homeController?.isWalkieTrialExpired ?? false);

      final info = AppPlanStatusInfo.resolve(
        hasActiveSubscription: isLiveSubscribed,
        isTrialActive: walkieTrial?.isTrialActive == true,
        isExpired: isSubExpired || isTrialExpired,
        canStartTrial: walkieTrial?.canStartTrial == true,
        isStarterAvailable: walkieTrial?.isStarterEligible == true,
        starterLabel: walkieTrial?.starterOffer.badgeLabel,
        daysRemaining: walkieTrial?.daysRemaining ?? 0,
      );
      return (text: info.label, color: info.color);
    }

    if (overview == null) {
      final info = AppPlanStatusInfo.resolve(isStarterAvailable: true);
      return (text: info.label, color: info.color);
    }

    if (moduleKey == PackageModuleKey.attendance) {
      return _statusFromModule(overview.moduleByKey('attendance'));
    }

    if (moduleKey == PackageModuleKey.safeZoneRoute) {
      final sz = overview.moduleByKey('safe_zone');
      final sr = overview.moduleByKey('safe_route');
      final bool safeInitSubscribed = homeController
              ?.initializeModel.value?.data?.safeRoute?['hasActiveSubscription'] ==
          true;
      final hasActiveSub = safeInitSubscribed ||
          (sz?.hasActiveSubscription == true) ||
          (sr?.hasActiveSubscription == true);
      final isTrialActive =
          (sz?.isTrialActive == true) || (sr?.isTrialActive == true);
      final days = [
        if (sz?.isTrialActive == true) sz!.daysRemaining,
        if (sr?.isTrialActive == true) sr!.daysRemaining,
      ].fold<int>(0, (a, b) => a > b ? a : b);
      final isExpired =
          (sz?.isTrialExpired == true) || (sr?.isTrialExpired == true);
      final canStartTrial =
          (sz?.canStartTrial == true) || (sr?.canStartTrial == true);
      final starterItem = (sz?.isStarterEligible == true)
          ? sz
          : ((sr?.isStarterEligible == true) ? sr : null);

      final info = AppPlanStatusInfo.resolve(
        hasActiveSubscription: hasActiveSub,
        isTrialActive: isTrialActive,
        isExpired: isExpired,
        canStartTrial: canStartTrial,
        isStarterAvailable: starterItem != null,
        starterLabel: starterItem?.starterOffer.badgeLabel,
        daysRemaining: days,
      );
      return (text: info.label, color: info.color);
    }

    final info = AppPlanStatusInfo.resolve();
    return (text: info.label, color: info.color);
  }

  ({String text, Color color}) _statusFromModule(TrialModuleItem? item) {
    if (item == null) {
      final info = AppPlanStatusInfo.resolve(isStarterAvailable: true);
      return (text: info.label, color: info.color);
    }
    final info = AppPlanStatusInfo.resolve(
      hasActiveSubscription:
          item.hasActiveSubscription || item.status == 'subscribed',
      isTrialActive: item.isTrialActive,
      isExpired: item.isTrialExpired,
      canStartTrial: item.canStartTrial,
      isStarterAvailable: item.isStarterEligible,
      starterLabel: item.starterOffer.badgeLabel,
      daysRemaining: item.daysRemaining,
    );
    return (text: info.label, color: info.color);
  }

  Future<void> openPackage(PackageItem item) async {
    if (item.moduleKey == PackageModuleKey.walkieTalkie) {
      final homeCtrl =
          Get.isRegistered<HomeController>() ? Get.find<HomeController>() : null;
      final live = await homeCtrl?.ensureLiveWalkieAccess() ?? false;
      final selfSubscribed =
          live && (homeCtrl?.isWalkieSelfSubscribed ?? false);
      await Get.toNamed(selfSubscribed
          ? Routes.WalkieGroupSelect
          : Routes.walkieTalkieTrialDetails);
      await fetchPackages(silent: true);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchInitializeData();
      }
      return;
    }

    if (item.moduleKey == PackageModuleKey.bannerAds) {
      await Get.to(() => const BannerPlansScreen());
      await fetchPackages(silent: true);
      return;
    }

    if (item.moduleKey == PackageModuleKey.attendance) {
      await Get.to(() => const AttendanceTrialDetailsScreen());
      await fetchPackages(silent: true);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchInitializeData();
      }
      return;
    }

    if (item.moduleKey == PackageModuleKey.safeZoneRoute) {
      await Get.toNamed(Routes.SafetyDashboard);
      await fetchPackages(silent: true);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchInitializeData();
      }
      return;
    }

    if (!item.isAvailable) {
      Utils().fluttertoast(appL10n.package_plansComingSoon(item.title));
      return;
    }

    Utils().fluttertoast(appL10n.package_plansComingSoon(item.title));
  }
}

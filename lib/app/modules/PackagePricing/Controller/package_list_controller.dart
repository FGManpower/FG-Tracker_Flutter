import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/package_api_error.dart';
import 'package:fgtracker/app/Data/Repositories/package_pricing_repo.dart';
import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_plans_screen.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_plans_screen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/foundation.dart';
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

  /// Friendly text for the error state ('' = no error)
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchPackages();
  }

  /// [silent] keeps the current list on screen (pull-to-refresh, return
  /// from a purchase) instead of showing the skeleton.
  Future<void> fetchPackages({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = '';
    try {
      final res = await _load();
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

  Future<void> openPackage(PackageItem item) async {
    if (item.moduleKey == PackageModuleKey.walkieTalkie) {
      await Get.toNamed(Routes.walkieTalkiePlanScreen);
      fetchPackages(silent: true);
      return;
    }

    if (item.moduleKey == PackageModuleKey.bannerAds) {
      await Get.to(() => const BannerPlansScreen());
      fetchPackages(silent: true);
      return;
    }

    if (item.moduleKey == PackageModuleKey.attendance) {
      await Get.to(() => const AttendancePlansScreen());
      fetchPackages(silent: true);
      return;
    }

    if (item.moduleKey == PackageModuleKey.safeZoneRoute) {
      await Get.toNamed(Routes.SafetyDashboard);
      fetchPackages(silent: true);
      return;
    }

    if (!item.isAvailable) {
      Utils().fluttertoast(appL10n.package_plansComingSoon(item.title));
      return;
    }

    Utils().fluttertoast(appL10n.package_plansComingSoon(item.title));
  }
}

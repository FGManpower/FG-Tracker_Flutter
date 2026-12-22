import 'dart:async';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/deep_Link/uniservices.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/InitializeRepo.dart';
import 'package:fgtracker/app/Data/Repositories/Profile_Repo.dart';
import 'package:fgtracker/app/Data/Repositories/TrackRepo.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Data/Services/app_cache.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Dashboard_Service.dart';
import 'package:fgtracker/app/Model/ProfileRes.dart';
import 'package:fgtracker/app/Model/group_count_detail.dart';
import 'package:fgtracker/app/Model/initialize_model.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/Model/live_location_model.dart';
import 'package:fgtracker/app/Data/Services/GroupCountService.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Messages/Controller/chat_list_controller.dart';
import 'package:fgtracker/app/modules/Track/Controller/LocationService.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:fgtracker/app/Model/group_member_model.dart';
import 'package:fgtracker/app/Data/Services/notification_marker_service.dart';
import '../../../Model/banner_model.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
class HomeController extends GetxController {
  HomeController({this.deferInitialLoad = false});

  final bool deferInitialLoad;
  bool _initialLoadTriggered = false;
  bool _chatAndDeepLinksTriggered = false;

  static bool pendingNewUserPackageOverview = false;
  static bool hasShownPackageOverviewThisSession = false;

  RxBool ProfileData_loading = false.obs;
  RxString Respone_Error = ''.obs;
  Rx<UserData> userData = UserData().obs;

  StreamSubscription<dynamic>? _groupCountSubscription;
  RxList<BannerData> bannerList = <BannerData>[].obs;
  RxString InitializeResponeMessage = ''.obs;
  RxBool isLoadingBanners = true.obs;
  final RxList<LiveLocationModel> liveLocations = <LiveLocationModel>[].obs;
  final Rx<LatLng?> currentLocation = Rx<LatLng?>(null);
  RxString selectedRadius = '2'.obs;

  final Rx<InitializeModel?> initializeModel = Rx<InitializeModel?>(null);
  final RxBool isInitializing = false.obs;

  static const String _prefWalkieSubtitle = 'cached_walkie_subtitle';
  static const String _prefWalkieIsSubscribed = 'cached_walkie_is_subscribed';
  static const String _prefWalkieIsSubExpired = 'cached_walkie_is_sub_expired';
  static const String _prefWalkieIsTrialExpired = 'cached_walkie_is_trial_expired';
  static const String _prefWalkieCanUse = 'cached_walkie_can_use';

  /// ACCESS decisions: live server value only (doc 07 "never cache"). The
  /// old fallback to a cached `cached_walkie_can_use` let a phone that had
  /// a plan once open the channel list while `/initialize` had not answered
  /// (e.g. offline / plan just expired). No answer yet = no access.
  bool get canUseWalkie =>
      initializeModel.value?.data?.walkie?.access?.canUseWalkie ?? false;

  bool get isWalkieSubscribed =>
      initializeModel.value?.data?.walkie?.isSubscribed ?? false;

  bool get isWalkieSelfSubscribed =>
      initializeModel.value?.data?.walkie?.isSelfSubscribed(
        Global.storageServices.get(PrefConst.userId)?.toString(),
      ) ??
      false;

  /// Display only (premium badge on the card): may use the last value.
  bool get isWalkieSubscribedForDisplay =>
      initializeModel.value?.data?.walkie?.isSubscribed ??
      (Global.storageServices.getBoolSync(_prefWalkieIsSubscribed) ?? false);

  /// Before an access decision: makes sure the live `/initialize` answer is
  /// here (waits for it, max 10 s). Returns false when it is not.
  Future<bool> ensureLiveWalkieAccess() async {
    if (initializeModel.value?.data?.walkie != null) return true;
    try {
      await fetchInitializeData().timeout(const Duration(seconds: 10));
    } catch (_) {}
    return initializeModel.value?.data?.walkie != null;
  }

  bool get isWalkieSubscriptionExpired =>
      initializeModel.value?.data?.walkie?.isSubscriptionExpired ??
      (Global.storageServices.getBoolSync(_prefWalkieIsSubExpired) ?? false);

  bool get isWalkieTrialExpired =>
      initializeModel.value?.data?.walkie?.isTrialExpired ??
      (Global.storageServices.getBoolSync(_prefWalkieIsTrialExpired) ?? false);

  bool get isWalkieTrialActive =>
      initializeModel.value?.data?.walkie?.isTrialActive ?? false;

  String get walkieSubtitle {
    if (initializeModel.value?.data?.walkie != null) {
      return initializeModel.value!.data!.walkie!.statusSubtitle;
    }
    final cached = Global.storageServices.get(_prefWalkieSubtitle);
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    return "1 hr free";
  }

  StreamSubscription<Position>? _positionStreamSubscription;

  @override
  void onInit() {
    super.onInit();
    _hydrateCachedUserData();
    if (!deferInitialLoad) {
      init();
    }
  }

  /// Starts Home dashboard initialization once after the route transition settles.
  void startDeferredInit({bool includeChatAndLinks = true}) {
    if (_initialLoadTriggered) {
      if (includeChatAndLinks) {
        initChatAndDeepLinks();
      }
      return;
    }
    _initialLoadTriggered = true;
    _initInternal(includeChatAndLinks: includeChatAndLinks);
  }

  /// Initializes the session-wide chat store and pending deep links off the
  /// first-frame critical path.
  void initChatAndDeepLinks() {
    if (_chatAndDeepLinksTriggered) return;
    final userId = Global.storageServices.get(PrefConst.userId);
    if (userId != null && userId.toString().isNotEmpty) {
      _chatAndDeepLinksTriggered = true;
      Get.put(ChatListController());
      Future.microtask(() => UniServices.consumePendingLink());
    }
  }

  String? _cleanProfileValue(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower == 'null' || lower == 'unknown') return null;
    return trimmed;
  }

  void _hydrateCachedUserData() {
    try {
      final storage = Global.storageServices;
      final mem = ProfileRepo.cachedUserData;
      final cachedName = _cleanProfileValue(storage.get(PrefConst.userName));
      final cachedImage =
          _cleanProfileValue(storage.get(PrefConst.profileImage));
      final cachedPhone = _cleanProfileValue(storage.get(PrefConst.userPhone));
      final cachedEmail = _cleanProfileValue(storage.get(PrefConst.userEmail));
      final cachedId =
          int.tryParse(storage.get(PrefConst.userId)?.toString() ?? '');

      final current = userData.value;
      final resolvedName = _cleanProfileValue(current.name) ??
          _cleanProfileValue(mem?.name) ??
          cachedName;
      final resolvedImage = _cleanProfileValue(current.profileImage) ??
          _cleanProfileValue(mem?.profileImage) ??
          cachedImage;
      final resolvedPhone = _cleanProfileValue(current.mobileNo) ??
          _cleanProfileValue(mem?.mobileNo) ??
          cachedPhone;
      final resolvedEmail = _cleanProfileValue(current.email) ??
          _cleanProfileValue(mem?.email) ??
          cachedEmail;
      final resolvedId = current.userId ?? mem?.userId ?? cachedId;

      if (resolvedName != null ||
          resolvedImage != null ||
          resolvedPhone != null ||
          resolvedEmail != null ||
          resolvedId != null) {
        userData.value = UserData(
          userId: resolvedId,
          name: resolvedName,
          profileImage: resolvedImage,
          mobileNo: resolvedPhone,
          email: resolvedEmail,
          gender: current.gender ?? mem?.gender,
          isOnline: current.isOnline ?? mem?.isOnline,
          lastSeen: current.lastSeen ?? mem?.lastSeen,
          locationSharing: current.locationSharing ?? mem?.locationSharing,
        );
      }
    } catch (_) {}
  }

  void _persistCachedUserData(UserData data) {
    try {
      final storage = Global.storageServices;
      final cleanName = _cleanProfileValue(data.name);
      final cleanImage = _cleanProfileValue(data.profileImage);
      final cleanPhone = _cleanProfileValue(data.mobileNo);
      final cleanEmail = _cleanProfileValue(data.email);

      if (cleanName != null) {
        storage.setString(PrefConst.userName, cleanName);
      }
      if (cleanImage != null) {
        storage.setString(PrefConst.profileImage, cleanImage);
      }
      if (cleanPhone != null) {
        storage.setString(PrefConst.userPhone, cleanPhone);
      }
      if (cleanEmail != null) {
        storage.setString(PrefConst.userEmail, cleanEmail);
      }
      if (data.userId != null) {
        storage.setString(PrefConst.userId, data.userId.toString());
      }
    } catch (_) {}
  }

  init() => _initInternal(includeChatAndLinks: true);

  void _initInternal({bool includeChatAndLinks = true}) {
    final token = Global.storageServices.getaccesstoken();
    final userId = Global.storageServices.get(PrefConst.userId);
    final isRegistered =
    Global.storageServices.get(PrefConst.isRegistered);

    AppLog.d('========== HOME INIT DEBUG ==========');
    AppLog.d('TOKEN EXISTS: ${token != null && token.isNotEmpty}');
    AppLog.d('USER ID: $userId');
    AppLog.d('IS REGISTERED: $isRegistered');
    AppLog.d('=====================================');

    _initialLoadTriggered = true;
    _hydrateCachedUserData();
    fetchInitializeData();
    fetchBanners();
    getProfileData();

    SocketDashboardService.instance.init();
    SocketDashboardService.instance.requestGroupCount();
    SocketService.instance.requestGroupCount();

    if (includeChatAndLinks) {
      initChatAndDeepLinks();
    }
  }

  Future<void> getProfileData({bool allowRetry = true}) async {
    try {
      ProfileData_loading.value = true;
      final profileData = await ProfileRepo.getProfileData();
      if (profileData.status == true && profileData.data != null) {
        userData.value = profileData.data!;
        _persistCachedUserData(profileData.data!);
        Respone_Error.value = '';
      } else if (allowRetry && _cleanProfileValue(userData.value.name) == null) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (!isClosed && _cleanProfileValue(userData.value.name) == null) {
            getProfileData(allowRetry: false);
          }
        });
      }
    } catch (e) {
      Respone_Error.value = e.toString();
      if (allowRetry && _cleanProfileValue(userData.value.name) == null) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (!isClosed && _cleanProfileValue(userData.value.name) == null) {
            getProfileData(allowRetry: false);
          }
        });
      }
    } finally {
      ProfileData_loading.value = false;
    }
  }

  String? _cachedGeoPincode;
  String? _cachedGeoLocality;
  String? _cachedGeoCity;
  String? _cachedGeoState;

  static const String _prefGeoPincode = 'cached_geo_pincode';
  static const String _prefGeoLocality = 'cached_geo_locality';
  static const String _prefGeoCity = 'cached_geo_city';
  static const String _prefGeoState = 'cached_geo_state';

  void _loadCachedGeoFromPrefs() {
    if (_cachedGeoPincode != null ||
        _cachedGeoLocality != null ||
        _cachedGeoCity != null ||
        _cachedGeoState != null) {
      return;
    }
    try {
      final storage = Global.storageServices;
      _cachedGeoPincode = _cleanProfileValue(storage.get(_prefGeoPincode));
      _cachedGeoLocality = _cleanProfileValue(storage.get(_prefGeoLocality));
      _cachedGeoCity = _cleanProfileValue(storage.get(_prefGeoCity));
      _cachedGeoState = _cleanProfileValue(storage.get(_prefGeoState));
    } catch (_) {}
  }

  Future<void> _resolveViewerGeoOnce() async {
    _loadCachedGeoFromPrefs();
    if (_cachedGeoPincode != null ||
        _cachedGeoLocality != null ||
        _cachedGeoCity != null ||
        _cachedGeoState != null) {
      return;
    }
    try {
      double? lat = currentLocation.value?.latitude;
      double? lng = currentLocation.value?.longitude;
      if (lat == null || lng == null) {
        final pos = await Geolocator.getLastKnownPosition()
            .timeout(const Duration(milliseconds: 800), onTimeout: () => null);
        lat = pos?.latitude;
        lng = pos?.longitude;
      }
      if (lat == null || lng == null) return;

      final placemarks = await placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(milliseconds: 1200));
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        _cachedGeoPincode = p.postalCode?.trim();
        _cachedGeoLocality = p.subLocality?.trim();
        _cachedGeoCity = (p.locality ?? p.subAdministrativeArea)?.trim();
        _cachedGeoState = p.administrativeArea?.trim();
        final storage = Global.storageServices;
        if (_cachedGeoPincode != null && _cachedGeoPincode!.isNotEmpty) {
          storage.setString(_prefGeoPincode, _cachedGeoPincode!);
        }
        if (_cachedGeoLocality != null && _cachedGeoLocality!.isNotEmpty) {
          storage.setString(_prefGeoLocality, _cachedGeoLocality!);
        }
        if (_cachedGeoCity != null && _cachedGeoCity!.isNotEmpty) {
          storage.setString(_prefGeoCity, _cachedGeoCity!);
        }
        if (_cachedGeoState != null && _cachedGeoState!.isNotEmpty) {
          storage.setString(_prefGeoState, _cachedGeoState!);
        }
      }
    } catch (_) {
      // Fall back cleanly to Pan-India banners if location/geocoding is unavailable
    }
  }

  Future<void> fetchBanners() async {
    final perf = AppCachePerf('banners')..mark('open');
    try {
      // Saved banners first (doc 07): no skeleton on a cold start.
      if (bannerList.isEmpty) {
        final cached = await AppCache.readAs(
            AppCache.banners, (m) => BannerData.fromJson(m));
        if (cached.isNotEmpty && bannerList.isEmpty) {
          bannerList.assignAll(cached);
          perf.mark('cache shown', extra: '${cached.length} banners');
        }
      }
      isLoadingBanners.value = bannerList.isEmpty;

      await _resolveViewerGeoOnce();

      var result = await BannerRepo.getBanner(
        pincode: _cachedGeoPincode,
        locality: _cachedGeoLocality,
        city: _cachedGeoCity,
        state: _cachedGeoState,
      ).timeout(const Duration(seconds: 10));
      if (result.success == true) {
        isLoadingBanners(false);
        final list = (result.data ?? []).take(14).toList();
        bannerList.value = list;
        perf.mark('API done', extra: '${list.length} banners');
        if (list.isEmpty) {
          unawaited(AppCache.clearArea(AppCache.banners)); // server: none
        } else {
          unawaited(AppCache.write(
              AppCache.banners, [for (final b in list) b.toJson()]));
        }
      } else {
        isLoadingBanners(false); // cached banners (if any) stay
      }
    } catch (e) {
      isLoadingBanners(false); // cached banners (if any) stay
    }
  }

  Future<void> fetchInitializeData() async {
    try {
      isInitializing.value = true;
      final result = await InitializeRepo.getInitializeData();
      if (result.status == true) {
        initializeModel.value = result;
        InitializeResponeMessage.value = "";

        if (result.data?.walkie != null) {
          final w = result.data!.walkie!;
          Global.storageServices.setString(_prefWalkieSubtitle, w.statusSubtitle);
          Global.storageServices.setBool(_prefWalkieIsSubscribed, w.isSubscribed);
          Global.storageServices.setBool(_prefWalkieIsSubExpired, w.isSubscriptionExpired);
          Global.storageServices.setBool(_prefWalkieIsTrialExpired, w.isTrialExpired);
          // Access is never cached any more; drop the old key.
          Global.storageServices.remove(_prefWalkieCanUse);
        }

        if (result.data?.dashboardCounts != null) {
          GroupCountService.instance.updateFromSocket(result.data?.dashboardCounts);
        }

        HomeController.pendingNewUserPackageOverview = false;

        if (result.data?.notificationMarkers != null) {
          NotificationMarkerService.instance
              .updateFromModel(result.data?.notificationMarkers);
        } else if (result.data != null) {
          NotificationMarkerService.instance
              .updateFromMap(result.data?.toJson());
        }

        if (!NotificationMarkerService.instance.hasSafeZoneMarker.value &&
            result.data?.safeRoute is Map) {
          final sr = result.data!.safeRoute as Map;
          if (NotificationMarkers.parseMarkerBool(
              sr['hasPendingRequest'] ?? sr['pendingRequestsCount'])) {
            NotificationMarkerService.instance.setSafeZoneMarker(true);
          }
        }

        // Non-destructive fallback: if marker is still false, check result.data?.chat
        if (!NotificationMarkerService.instance.hasChattingMarker.value && result.data != null) {
          final dynamic chatPayload = result.data?.chat;
          if (chatPayload != null && NotificationMarkers.parseMarkerBool(chatPayload)) {
            NotificationMarkerService.instance.hasChattingMarker.value = true;
          } else {
            final dynamic notifPayload = result.data?.notifications;
            if (notifPayload is Map && NotificationMarkers.parseMarkerBool(notifPayload['chat'] ?? notifPayload['chatting'])) {
              NotificationMarkerService.instance.hasChattingMarker.value = true;
            }
          }
        }
      }
    } catch (e, stackTrace) {
      AppLog.d('========== INITIALIZE API ERROR ==========');
      AppLog.d('ERROR: $e');
      AppLog.d('STACK TRACE: $stackTrace');
      AppLog.d('==========================================');

      InitializeResponeMessage.value = e.toString();
    }finally {
      isInitializing.value = false;
    }
  }

  @override
  void onClose() {
    _groupCountSubscription?.cancel();
    _positionStreamSubscription?.cancel();

    super.onClose();
  }
}

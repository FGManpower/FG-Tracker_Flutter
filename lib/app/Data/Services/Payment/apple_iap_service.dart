import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_wrappers.dart';

/// Unified Apple In-App Purchase (StoreKit) service for all 5 paid modules:
/// walkie, attendance, safe, banner, and otp_charge.
class AppleIapService {
  AppleIapService._();
  static final AppleIapService instance = AppleIapService._();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final Map<String, ProductDetails> _productCache = {};

  ProductDetails? getCachedProduct(String productId) => _productCache[productId];

  // Pending purchase completion context
  Completer<Map<String, dynamic>>? _pendingPurchaseCompleter;
  String? _activeProductId;
  String? _activeModule;
  String? _activeClientOrderId;
  Map<String, dynamic> _activeVerifyPayload = const {};
  bool _isOtpChargeFlow = false;

  // Restore purchases collector
  Completer<List<Map<String, dynamic>>>? _restoreCompleter;
  final List<Map<String, dynamic>> _restoredBuffer = [];
  Timer? _restoreDebounce;

  static const Set<String> allKnownProductIds = {
    'com.fg.tracker.walkie.individual.monthly',
    'com.fg.tracker.walkie.individual.quarterly',
    'com.fg.tracker.walkie.individual.yearly',
    'com.fg.tracker.walkie.team.monthly.seat',
    'com.fg.tracker.walkie.team.quarterly.seat',
    'com.fg.tracker.walkie.team.yearly.seat',
    'com.fg.fgtracker.attendance.weekly',
    'com.fg.fgtracker.attendance.monthly',
    'com.fg.fgtracker.attendance.quarterly',
    'com.fg.fgtracker.attendance.halfyearly',
    'com.fg.fgtracker.attendance.yearly',
    'com.fg.fgtracker.attendance.weekly.safezone',
    'com.fg.fgtracker.attendance.monthly.safezone',
    'com.fg.fgtracker.attendance.quarterly.safezone',
    'com.fg.fgtracker.attendance.halfyearly.safezone',
    'com.fg.fgtracker.attendance.yearly.safezone',
    'com.fg.fgtracker.attendance.safezone.monthly',
    'com.fg.fgtracker.attendance.seats.5',
    'com.fg.fgtracker.attendance.seats.10',
    'com.fg.fgtracker.safezone.single.monthly',
    'com.fg.fgtracker.safezone.single.quarterly',
    'com.fg.fgtracker.safezone.single.yearly',
    'com.fg.fgtracker.safezone.team.monthly',
    'com.fg.fgtracker.safezone.team.yearly',
    'com.fg.fgtracker.saferoute.single.monthly',
    'com.fg.fgtracker.saferoute.single.quarterly',
    'com.fg.fgtracker.saferoute.single.yearly',
    'com.fg.fgtracker.saferoute.team.monthly',
    'com.fg.fgtracker.saferoute.team.yearly',
    'com.fg.fgtracker.safecombo.single.monthly',
    'com.fg.fgtracker.safecombo.single.quarterly',
    'com.fg.fgtracker.safecombo.single.yearly',
    'com.fg.fgtracker.safecombo.team.monthly',
    'com.fg.fgtracker.safecombo.team.quarterly',
    'com.fg.fgtracker.safecombo.team.yearly',
    'com.fg.fgtracker.banner.ad',
    'com.fg.fgtracker.otp.charge',
  };

  void ensureListening() {
    if (_subscription != null || !Platform.isIOS) return;
    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: (Object err) {
        _pendingPurchaseCompleter?.completeError(err);
        _pendingPurchaseCompleter = null;
      },
    );
  }

  String resolveWalkieProductId({
    required String planType,
    required String billingInterval,
  }) {
    final lower = planType.toLowerCase();
    final isTeam = lower.contains('team') || lower.contains('group');
    final interval = _normalizeInterval(billingInterval);
    return isTeam
        ? 'com.fg.tracker.walkie.team.$interval.seat'
        : 'com.fg.tracker.walkie.individual.$interval';
  }

  String resolveBannerProductId({
    required String targetScope,
    required int durationDays,
  }) {
    final scope = targetScope.toLowerCase().trim();
    final is7Days = durationDays <= 10;
    if (scope == 'pincode') {
      return is7Days
          ? 'com.fg.fgtracker.banner.pincode.7d'
          : 'com.fg.fgtracker.banner.pincode';
    }
    if (scope == 'city') {
      return is7Days
          ? 'com.fg.fgtracker.banner.city'
          : 'com.fg.fgtracker.banner.cities';
    }
    if (scope == 'state') {
      return is7Days
          ? 'com.fg.fgtracker.banner.state.7d'
          : 'com.fg.fgtracker.banner.state.1m';
    }
    return is7Days
        ? 'com.fg.fgtracker.banner.all.7d'
        : 'com.fg.fgtracker.banner.all.1m';
  }

  String resolveAttendanceProductId({
    required String billingInterval,
    int durationMonths = 1,
    String orderPurpose = 'new_subscription',
    bool includeSafeZone = false,
    int purchasedSeats = 1,
  }) {
    if (orderPurpose == 'topup_safezone') {
      return 'com.fg.fgtracker.attendance.safezone.monthly';
    }
    final lower = billingInterval.toLowerCase();
    final String base;
    if (lower.contains('day') || lower.contains('week')) {
      base = 'com.fg.fgtracker.attendance.weekly';
    } else if (durationMonths == 6 || lower.contains('half')) {
      base = 'com.fg.fgtracker.attendance.halfyearly';
    } else {
      final interval = _normalizeInterval(billingInterval);
      if (interval == 'quarterly') {
        base = 'com.fg.fgtracker.attendance.quarterly';
      } else if (interval == 'yearly') {
        base = 'com.fg.fgtracker.attendance.yearly';
      } else {
        base = 'com.fg.fgtracker.attendance.monthly';
      }
    }
    return includeSafeZone ? '$base.safezone' : base;
  }

  String resolveSafeProductId({
    required String featureType,
    required String planType,
    required String billingInterval,
  }) {
    final lowerFeat = featureType.toLowerCase();
    final feature = lowerFeat.contains('combo')
        ? 'safecombo'
        : (lowerFeat.contains('route') ? 'saferoute' : 'safezone');
    final type = (planType.toLowerCase().contains('team') ||
            planType.toLowerCase().contains('group'))
        ? 'team'
        : 'single';
    final interval = _normalizeInterval(billingInterval);
    return 'com.fg.fgtracker.$feature.$type.$interval';
  }

  String _normalizeInterval(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('year') || lower.contains('annual')) return 'yearly';
    if (lower.contains('quarter') || lower.contains('3')) return 'quarterly';
    return 'monthly';
  }

  Future<ProductDetails?> fetchProduct(String productId) async {
    if (!Platform.isIOS) return null;
    ensureListening();
    final available = await _iap.isAvailable();
    if (!available) {
      throw Exception('Apple In-App Purchase is not available on this device.');
    }

    ProductDetailsResponse? resp;
    for (var attempt = 0; attempt < 2; attempt++) {
      resp = await _iap.queryProductDetails({productId});
      if (resp.error == null) break;
      if (attempt == 0) {
        await Future.delayed(const Duration(milliseconds: 600));
      }
    }

    if (resp!.error != null) {
      throw Exception(
        '${resp.error!.message} (Check Sandbox/App Store sign-in & Paid Apps Agreement)',
      );
    }
    if (resp.productDetails.isEmpty) {
      return null;
    }
    final first = resp.productDetails.first;
    _productCache[first.id] = first;
    return first;
  }

  /// Batch-fetches StoreKit ProductDetails for multiple product IDs and caches them.
  Future<Map<String, ProductDetails>> fetchProducts(Set<String> productIds) async {
    if (!Platform.isIOS || productIds.isEmpty) return const {};
    ensureListening();
    final missing = productIds.where((id) => !_productCache.containsKey(id)).toSet();
    if (missing.isNotEmpty) {
      try {
        final available = await _iap.isAvailable();
        if (available) {
          final resp = await _iap.queryProductDetails(missing);
          if (resp.error == null) {
            for (final p in resp.productDetails) {
              _productCache[p.id] = p;
            }
          }
        }
      } catch (_) {}
    }
    final result = <String, ProductDetails>{};
    for (final id in productIds) {
      final p = _productCache[id];
      if (p != null) result[id] = p;
    }
    return result;
  }

  /// Launches Apple IAP checkout and verifies the completed transaction on the Node.js backend.
  Future<Map<String, dynamic>> purchaseAndVerify({
    required String productId,
    required String module,
    bool consumable = false,
    int quantity = 1,
    bool isOtpCharge = false,
    Map<String, dynamic> verifyPayload = const {},
  }) async {
    if (!Platform.isIOS) {
      throw Exception('Apple IAP is only supported on iOS.');
    }
    if (_pendingPurchaseCompleter != null &&
        !_pendingPurchaseCompleter!.isCompleted) {
      throw Exception('Another purchase is already in progress.');
    }

    ensureListening();
    final product = await fetchProduct(productId);
    if (product == null) {
      throw Exception(
        'Product "$productId" is not configured in App Store Connect / StoreKit.',
      );
    }

    final completer = Completer<Map<String, dynamic>>();
    _pendingPurchaseCompleter = completer;
    _activeProductId = productId;
    _activeModule = module;
    _isOtpChargeFlow = isOtpCharge;
    _activeVerifyPayload = verifyPayload;
    _activeClientOrderId = null;

    if (!isOtpCharge) {
      try {
        final initResp = await HttpUtil().Authpost(
          Urls.appleIapInitiate,
          data: {
            'module': module,
            'productId': productId,
            ...verifyPayload,
          },
        );
        final initData = initResp is Map ? initResp['data'] : null;
        if (initData is Map && initData['orderId'] != null) {
          _activeClientOrderId = initData['orderId'].toString();
        }
      } catch (_) {
        // Non-blocking: verification will still create the record if initiate fails
      }
    }

    await _clearPendingTransactionsForProduct(productId);

    // Persist verification payload so interrupted/killed purchases can still verify on restart (BNR-01)
    if (!isOtpCharge) {
      await _savePendingPayload(
        productId: productId,
        module: module,
        clientOrderId: _activeClientOrderId,
        verifyPayload: verifyPayload,
      );
    }

    final appUserToken = _buildApplicationUserName();
    final safeQty = quantity < 1 ? 1 : quantity;
    if (consumable && safeQty > 99) {
      throw Exception(
        'Maximum 99 units are allowed per Apple In-App Purchase transaction.',
      );
    }
    final PurchaseParam param = (consumable && safeQty > 1)
        ? AppStorePurchaseParam(
            productDetails: product,
            quantity: safeQty,
            applicationUserName: appUserToken,
          )
        : PurchaseParam(
            productDetails: product,
            applicationUserName: appUserToken,
          );

    bool started;
    try {
      started = consumable
          ? await _iap.buyConsumable(purchaseParam: param, autoConsume: true)
          : await _iap.buyNonConsumable(purchaseParam: param);
    } on PlatformException catch (e) {
      if (e.code == 'storekit_duplicate_product_object') {
        await _clearPendingTransactionsForProduct(productId);
        await Future<void>.delayed(const Duration(milliseconds: 250));
        started = consumable
            ? await _iap.buyConsumable(purchaseParam: param, autoConsume: true)
            : await _iap.buyNonConsumable(purchaseParam: param);
      } else {
        await _markInitiatedFailed(e.message ?? e.code);
        _pendingPurchaseCompleter = null;
        rethrow;
      }
    } catch (e) {
      await _markInitiatedFailed(e.toString());
      _pendingPurchaseCompleter = null;
      rethrow;
    }

    if (!started) {
      await _markInitiatedFailed('Could not start Apple In-App Purchase.');
      _pendingPurchaseCompleter = null;
      throw Exception('Could not start Apple In-App Purchase.');
    }

    return completer.future;
  }

  String? _buildApplicationUserName() {
    try {
      final rawId = Global.storageServices.get(PrefConst.userId)?.toString().trim();
      if (rawId == null || rawId.isEmpty) return null;
      final numeric = int.tryParse(rawId);
      if (numeric == null || numeric <= 0) return rawId;
      // Deterministic UUID format for StoreKit applicationUserName / appAccountToken
      final hex = numeric.toRadixString(16).padLeft(12, '0');
      return '00000000-0000-4000-8000-$hex';
    } catch (_) {
      return null;
    }
  }

  /// Finishes any stuck StoreKit transactions for [productId] so StoreKit does
  /// not throw `storekit_duplicate_product_object` on subsequent attempts.
  Future<void> _clearPendingTransactionsForProduct(String productId) async {
    if (!Platform.isIOS) return;
    try {
      final queue = SKPaymentQueueWrapper();
      final transactions = await queue.transactions();
      for (final tx in transactions) {
        if (tx.payment.productIdentifier == productId &&
            tx.transactionState != SKPaymentTransactionStateWrapper.purchasing) {
          try {
            await queue.finishTransaction(tx);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> _markInitiatedFailed(String reason) async {
    final orderId = _activeClientOrderId;
    final mod = _activeModule;
    _activeClientOrderId = null;
    if (orderId == null || orderId.isEmpty || mod == null || _isOtpChargeFlow) {
      return;
    }
    try {
      await HttpUtil().Authpost(
        Urls.appleIapFail,
        data: {
          'module': mod,
          'orderId': orderId,
          'reason': reason,
        },
      );
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> restorePurchases() async {
    if (!Platform.isIOS) return const [];
    ensureListening();
    final available = await _iap.isAvailable();
    if (!available) {
      throw Exception('Apple In-App Purchase is not available on this device.');
    }

    _restoredBuffer.clear();
    final completer = Completer<List<Map<String, dynamic>>>();
    _restoreCompleter = completer;
    await _iap.restorePurchases();

    // If StoreKit emits nothing within 3 seconds, complete with empty list
    _restoreDebounce?.cancel();
    _restoreDebounce = Timer(const Duration(seconds: 3), () async {
      await _flushRestoreBuffer();
    });

    return completer.future;
  }

  Future<void> _flushRestoreBuffer() async {
    final completer = _restoreCompleter;
    if (completer == null || completer.isCompleted) return;
    _restoreCompleter = null;
    if (_restoredBuffer.isEmpty) {
      completer.complete(const []);
      return;
    }
    try {
      final response = await HttpUtil().Authpost(
        Urls.appleIapRestore,
        data: {'transactions': List<Map<String, dynamic>>.from(_restoredBuffer)},
      );
      final restored = (response['data']?['restored'] as List?) ?? const [];
      completer.complete(
        restored.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
    } catch (e) {
      completer.completeError(e);
    }
  }

  Future<void> _onPurchaseUpdated(List<PurchaseDetails> list) async {
    for (final details in list) {
      if (details.status == PurchaseStatus.pending) {
        continue;
      }

      if (details.status == PurchaseStatus.error) {
        if (details.pendingCompletePurchase) {
          await _iap.completePurchase(details);
        }
        if (_pendingPurchaseCompleter != null &&
            !_pendingPurchaseCompleter!.isCompleted &&
            details.productID == _activeProductId) {
          final code = details.error?.code ?? '';
          final rawMsg = details.error?.message ?? 'Apple purchase failed.';
          final msg = code.isNotEmpty ? '[$code] $rawMsg' : rawMsg;
          await _markInitiatedFailed(msg);
          _pendingPurchaseCompleter!.completeError(Exception(msg));
          _pendingPurchaseCompleter = null;
        }
        continue;
      }

      if (details.status == PurchaseStatus.canceled) {
        if (details.pendingCompletePurchase) {
          await _iap.completePurchase(details);
        }
        if (_pendingPurchaseCompleter != null &&
            !_pendingPurchaseCompleter!.isCompleted &&
            details.productID == _activeProductId) {
          await _markInitiatedFailed('Purchase cancelled');
          _pendingPurchaseCompleter!.completeError(
            Exception('Purchase cancelled'),
          );
          _pendingPurchaseCompleter = null;
        }
        continue;
      }

      if (details.status == PurchaseStatus.purchased ||
          details.status == PurchaseStatus.restored) {
        final txId = details.purchaseID ??
            'apple_tx_${DateTime.now().millisecondsSinceEpoch}';
        final verificationData =
            details.verificationData.serverVerificationData;

        // Handle explicit Restore Purchases flow
        if (details.status == PurchaseStatus.restored &&
            _restoreCompleter != null &&
            !_restoreCompleter!.isCompleted) {
          _restoredBuffer.add({
            'productId': details.productID,
            'transactionId': txId,
            'verificationData': verificationData,
          });
          if (details.pendingCompletePurchase) {
            await _iap.completePurchase(details);
          }
          _restoreDebounce?.cancel();
          _restoreDebounce = Timer(const Duration(milliseconds: 800), () async {
            await _flushRestoreBuffer();
          });
          continue;
        }

        // Handle active purchase verification
        if (_pendingPurchaseCompleter != null &&
            !_pendingPurchaseCompleter!.isCompleted &&
            details.productID == _activeProductId) {
          try {
            final Map<String, dynamic> body = {
              'module': _activeModule,
              'productId': details.productID,
              'transactionId': txId,
              'verificationData': verificationData,
              if (_activeClientOrderId != null)
                'clientOrderId': _activeClientOrderId,
              ..._activeVerifyPayload,
            };

            final dynamic resp = _isOtpChargeFlow
                ? await HttpUtil().post(Urls.appleIapVerifyOtp, data: body)
                : await HttpUtil().Authpost(Urls.appleIapVerify, data: body);

            if (resp is Map && resp['status'] == false) {
              throw Exception(
                resp['message']?.toString() ??
                    'Apple payment verification failed.',
              );
            }

            if (details.pendingCompletePurchase) {
              await _iap.completePurchase(details);
            }
            await _clearPendingPayload(details.productID);
            _pendingPurchaseCompleter!.complete(
              Map<String, dynamic>.from((resp as Map?) ?? const {}),
            );
            _pendingPurchaseCompleter = null;
          } catch (e) {
            _pendingPurchaseCompleter!.completeError(e);
            _pendingPurchaseCompleter = null;
          }
        } else if (details.pendingCompletePurchase) {
          await _recoverUnfinishedPurchase(details, txId, verificationData);
        }
      }
    }
  }

  static String _pendingKeyForProduct(String productId) =>
      'apple_iap_pending_${productId.trim()}';

  Future<void> _savePendingPayload({
    required String productId,
    required String module,
    String? clientOrderId,
    required Map<String, dynamic> verifyPayload,
  }) async {
    try {
      final encoded = jsonEncode({
        'module': module,
        if (clientOrderId != null) 'clientOrderId': clientOrderId,
        'verifyPayload': verifyPayload,
      });
      await Global.storageServices.setString(_pendingKeyForProduct(productId), encoded);
    } catch (_) {}
  }

  Future<void> _clearPendingPayload(String productId) async {
    try {
      await Global.storageServices.remove(_pendingKeyForProduct(productId));
    } catch (_) {}
  }

  Map<String, dynamic>? _readPendingPayload(String productId) {
    try {
      final raw = Global.storageServices.get(_pendingKeyForProduct(productId));
      if (raw is String && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  String? _inferModuleFromProductId(String productId) {
    final lower = productId.toLowerCase();
    if (lower.contains('otp')) return null; // OTP requires pre-login token
    if (lower.contains('walkie')) return 'walkie';
    if (lower.contains('attendance')) return 'attendance';
    if (lower.contains('safe')) return 'safe';
    if (lower.contains('banner')) return 'banner';
    return null;
  }

  Future<void> _recoverUnfinishedPurchase(
    PurchaseDetails details,
    String txId,
    String verificationData,
  ) async {
    final saved = _readPendingPayload(details.productID);
    final mod = saved?['module']?.toString() ?? _inferModuleFromProductId(details.productID);
    if (mod == null) {
      await _iap.completePurchase(details);
      return;
    }
    final savedVerify = saved?['verifyPayload'] is Map
        ? Map<String, dynamic>.from(saved!['verifyPayload'] as Map)
        : const <String, dynamic>{};
    if (mod == 'banner' && !savedVerify.containsKey('bannerId')) {
      // Cannot verify a banner purchase without bannerId; leave unfinished or avoid blind failure
      return;
    }
    try {
      final dynamic resp = await HttpUtil().Authpost(
        Urls.appleIapVerify,
        data: {
          'module': mod,
          'productId': details.productID,
          'transactionId': txId,
          'verificationData': verificationData,
          if (saved?['clientOrderId'] != null)
            'clientOrderId': saved!['clientOrderId'],
          ...savedVerify,
        },
      );
      if (resp is Map && resp['status'] != false) {
        await _iap.completePurchase(details);
        await _clearPendingPayload(details.productID);
      }
    } catch (_) {
      // Leave pendingCompletePurchase unfinished so StoreKit replays it when back online
    }
  }
}

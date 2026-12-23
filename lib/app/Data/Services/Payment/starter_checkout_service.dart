import 'dart:async';
import 'dart:io';

import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';

/// Unified starter checkout helper for Android (Razorpay Subscriptions Auto-Renew)
/// and iOS (App Store Introductory Offer on Monthly Single-Seat product).
class StarterCheckoutService {
  StarterCheckoutService._();
  static final StarterCheckoutService instance = StarterCheckoutService._();

  Future<Map<String, dynamic>> startFirstMonthStarter({
    required String module,
    required StarterOfferModel offer,
    int? groupId,
  }) async {
    if (Platform.isIOS) {
      final productId = offer.appleProductId ?? _defaultAppleProductId(module);
      final backendModule = _appleBackendModule(module);
      return AppleIapService.instance.purchaseAndVerify(
        productId: productId,
        module: backendModule,
        verifyPayload: {
          if (offer.renewalPlan != null && offer.renewalPlan!.id > 0)
            'planId': offer.renewalPlan!.id,
          if (groupId != null) 'groupId': groupId,
          'purchasedSeats': 1,
        },
      );
    }

    // Android / Web: Razorpay Subscription (₹2 INR / $1 USD Month 1 -> auto-renew Month 2+)
    final order = await TrialOverviewRepo.createStarterSubscription(
      module: module,
      groupId: groupId,
    );

    final keyId = order['keyId']?.toString() ?? '';
    final subId = order['subscriptionId']?.toString() ?? '';
    if (keyId.isEmpty || subId.isEmpty) {
      throw Exception('Unable to initialize Razorpay subscription.');
    }

    final customer = order['customer'] is Map
        ? Map<String, dynamic>.from(order['customer'])
        : <String, dynamic>{};

    final completer = Completer<Map<String, dynamic>>();
    final gateway = createPlatformRazorpayGateway();

    gateway.init(
      onSuccess: (PlatformPaymentSuccess resp) async {
        gateway.clear();
        try {
          final verified = await TrialOverviewRepo.verifyStarterSubscription(
            module: module,
            razorpayPaymentId: resp.paymentId ?? '',
            razorpaySubscriptionId: subId,
            razorpaySignature: resp.signature ?? '',
          );
          if (!completer.isCompleted) {
            completer.complete(verified);
          }
        } catch (e) {
          if (!completer.isCompleted) {
            completer.completeError(e);
          }
        }
      },
      onError: (PlatformPaymentFailure err) {
        gateway.clear();
        if (!completer.isCompleted) {
          completer.completeError(
            Exception(_cleanRazorpayError(err.message, err.code)),
          );
        }
      },
    );

    gateway.open({
      'key': keyId,
      'subscription_id': subId,
      'name': 'FG Tracker',
      'description': 'First Month Starter (${offer.formattedPrice})',
      'prefill': {
        'name': customer['name'] ?? '',
        'email': customer['email'] ?? '',
        'contact': customer['contact'] ?? '',
      },
      'theme': {'color': '#4F46E5'},
    });

    return completer.future;
  }

  String _cleanRazorpayError(String? msg, int? code) {
    final cleaned = (msg ?? '').trim();
    if (cleaned.isEmpty ||
        cleaned.toLowerCase() == 'undefined' ||
        cleaned.toLowerCase() == 'null') {
      if (code == 2) return 'Payment cancelled.';
      if (code == 0) return 'Network error during payment. Please try again.';
      return 'Payment failed. Please try again.';
    }
    return cleaned;
  }

  String _appleBackendModule(String module) {
    if (module == 'safe_zone' || module == 'safe_route') return 'safe';
    return module;
  }

  String _defaultAppleProductId(String module) {
    switch (module) {
      case 'walkie':
        return 'com.fg.fgtracker.walkie.individual.monthly';
      case 'attendance':
        return 'com.fg.fgtracker.attendance.monthly';
      case 'safe_zone':
        return 'com.fg.fgtracker.safezone.single.monthly';
      case 'safe_route':
        return 'com.fg.fgtracker.saferoute.single.monthly';
      default:
        return 'com.fg.fgtracker.walkie.individual.monthly';
    }
  }
}

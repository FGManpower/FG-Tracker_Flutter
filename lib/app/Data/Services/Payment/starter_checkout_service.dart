import 'dart:async';
import 'dart:io';

import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_failed_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/formatters.dart';

/// Unified starter checkout helper for Android (Razorpay Subscriptions Auto-Renew)
/// and iOS (App Store Introductory Offer on Monthly Single-Seat product).
class StarterCheckoutService {
  StarterCheckoutService._();
  static final StarterCheckoutService instance = StarterCheckoutService._();

  bool _inProgress = false;
  OverlayEntry? _loadingOverlay;

  void _showLoadingOverlay(BuildContext? context, String message) {
    _dismissLoadingOverlay();
    if (context == null || !context.mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _loadingOverlay = OverlayEntry(
      builder: (_) => Material(
        color: Colors.black.withValues(alpha: 0.32),
        child: PopScope(
          canPop: false,
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    color: AppColors.primaryDarkblue,
                    strokeWidth: 2.8,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.authTextNavy,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_loadingOverlay!);
  }

  void _dismissLoadingOverlay() {
    try {
      _loadingOverlay?.remove();
    } catch (_) {}
    _loadingOverlay = null;
  }

  Future<Map<String, dynamic>?> startFirstMonthStarter({
    required String module,
    required StarterOfferModel offer,
    int? groupId,
    BuildContext? context,
  }) async {
    if (_inProgress) return null;
    _inProgress = true;
    final source = _screenSource(module);
    final planTitle = '1st Month Starter (${offer.formattedPrice})';
    final nowFormatted = appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    bool shouldRetry = false;

    try {
      if (Platform.isIOS) {
        _showLoadingOverlay(context, 'Starting Apple In-App Purchase...');
        final productId = offer.appleProductId ?? _defaultAppleProductId(module);
        final backendModule = _appleBackendModule(module);
        Map<String, dynamic> res;
        try {
          res = await AppleIapService.instance.purchaseAndVerify(
            productId: productId,
            module: backendModule,
            verifyPayload: {
              if (offer.renewalPlan != null && offer.renewalPlan!.id > 0)
                'planId': offer.renewalPlan!.id,
              if (groupId != null) 'groupId': groupId,
              'purchasedSeats': 1,
            },
          );
        } finally {
          _dismissLoadingOverlay();
        }

        final data = res['data'] is Map ? Map<String, dynamic>.from(res['data']) : res;
        final txId = data['transactionId']?.toString() ?? '';
        final sub = data['subscription'] is Map
            ? Map<String, dynamic>.from(data['subscription'])
            : null;
        final chargedAmount = (data['amountPaid'] as num?) ?? offer.price;
        final chargedCurrency = data['currency']?.toString() ?? offer.currency;
        if (context != null && context.mounted) {
          await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => WalkieTalkiePurchaseSuccessScreen(
                source: source,
                isTeam: false,
                planTitle: planTitle,
                memberCount: 1,
                validTill: sub?['expiresAt']?.toString() ?? '',
                paymentId: txId,
                orderId: txId,
                amountPaid: chargedAmount,
                paymentMethod: 'Apple IAP',
                transactionTime: nowFormatted,
                currency: chargedCurrency,
                groupId: groupId,
              ),
            ),
          );
        }
        return data;
      }

      // Android / Web: Razorpay Subscription
      _showLoadingOverlay(context, 'Preparing payment...');
      Map<String, dynamic> order;
      try {
        order = await TrialOverviewRepo.createStarterSubscription(
          module: module,
          groupId: groupId,
        );
      } finally {
        _dismissLoadingOverlay();
      }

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
          _showLoadingOverlay(context, 'Verifying payment...');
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
          } finally {
            _dismissLoadingOverlay();
          }
        },
        onError: (PlatformPaymentFailure err) async {
          gateway.clear();
          _dismissLoadingOverlay();
          final reason = _cleanRazorpayError(err.message, err.code);
          await TrialOverviewRepo.failStarterSubscription(
            module: module,
            razorpaySubscriptionId: subId,
            reason: reason,
          );
          if (!completer.isCompleted) {
            completer.completeError(_StarterPaymentCancelledOrFailed(reason, subId));
          }
        },
      );

      gateway.open({
        'key': keyId,
        'subscription_id': subId,
        'name': 'FG Tracker',
        'description': planTitle,
        'prefill': {
          'name': customer['name'] ?? '',
          'email': customer['email'] ?? '',
          'contact': customer['contact'] ?? '',
        },
        'theme': {'color': '#4F46E5'},
      });

      final verified = await completer.future;
      final sub = verified['subscription'] is Map
          ? Map<String, dynamic>.from(verified['subscription'])
          : null;
      final subIdInt = (sub?['id'] as num?)?.toInt();

      if (context != null && context.mounted) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => WalkieTalkiePurchaseSuccessScreen(
              source: source,
              isTeam: false,
              planTitle: planTitle,
              memberCount: 1,
              validTill: sub?['expiresAt']?.toString() ?? '',
              paymentId: verified['paymentId']?.toString(),
              orderId: subId,
              amountPaid: offer.price,
              paymentMethod: 'Razorpay',
              transactionTime: nowFormatted,
              currency: offer.currency,
              groupId: groupId,
              subscriptionId: subIdInt,
            ),
          ),
        );
      }
      return verified;
    } on _StarterPaymentCancelledOrFailed catch (err) {
      _dismissLoadingOverlay();
      if (context != null && context.mounted) {
        final retry = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => WalkieTalkiePaymentFailedScreen(
              source: source,
              isTeam: false,
              planTitle: planTitle,
              durationName: '1 Month',
              memberCount: 1,
              amountPaid: offer.price,
              transactionTime: nowFormatted,
              errorMessage: err.reason,
              orderId: err.orderId,
              currency: offer.currency,
            ),
          ),
        );
        shouldRetry = retry == true;
      }
    } catch (e) {
      _dismissLoadingOverlay();
      if (context != null && context.mounted) {
        final retry = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => WalkieTalkiePaymentFailedScreen(
              source: source,
              isTeam: false,
              planTitle: planTitle,
              durationName: '1 Month',
              memberCount: 1,
              amountPaid: offer.price,
              transactionTime: nowFormatted,
              errorMessage: e.toString().replaceFirst(RegExp(r'^Exception:\s*'), ''),
              currency: offer.currency,
            ),
          ),
        );
        shouldRetry = retry == true;
      }
    } finally {
      _dismissLoadingOverlay();
      _inProgress = false;
    }

    if (shouldRetry && context != null && context.mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (context.mounted) {
        return startFirstMonthStarter(
          module: module,
          offer: offer,
          groupId: groupId,
          context: context,
        );
      }
    }
    return null;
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

  String _screenSource(String module) {
    if (module == 'safe_zone' || module == 'safe_route' || module == 'combo') {
      return 'safe_zone';
    }
    if (module == 'attendance') return 'attendance';
    return 'walkie';
  }

  String _appleBackendModule(String module) {
    if (module == 'safe_zone' || module == 'safe_route' || module == 'combo') {
      return 'safe';
    }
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
      case 'combo':
        return 'com.fg.fgtracker.safecombo.single.monthly';
      default:
        return 'com.fg.fgtracker.walkie.individual.monthly';
    }
  }
}

class _StarterPaymentCancelledOrFailed implements Exception {
  final String reason;
  final String orderId;
  const _StarterPaymentCancelledOrFailed(this.reason, this.orderId);
}

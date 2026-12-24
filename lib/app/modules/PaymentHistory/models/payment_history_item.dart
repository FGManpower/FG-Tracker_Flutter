import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/Model/walkie_talkie_trial_details_model.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/l10n/l10n.dart';

/// Reference colours from the Payment History design specification.
class PaymentHistoryColors {
  PaymentHistoryColors._();

  static const Color primary = Color(0xFF4A2EEA);
  static const Color headerStart = Color(0xFF3420C9);
  static const Color headerEnd = Color(0xFF5B3DF2);
  static const Color buttonStart = Color(0xFF5B3DF5);
  static const Color buttonEnd = Color(0xFF3F25D8);

  static const Color background = Color(0xFFF4F1FA);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFECE9F4);
  static const Color divider = Color(0xFFF1EEF8);

  static const Color textDark = Color(0xFF1B1830);
  static const Color textSecondary = Color(0xFF77738C);

  static const Color paid = Color(0xFF0F7B4A);
  static const Color paidBg = Color(0xFFE3F4EB);
  static const Color failed = Color(0xFFB42318);
  static const Color failedBg = Color(0xFFFEE4E2);
  static const Color refunded = Color(0xFF1D4ED8);
  static const Color refundedBg = Color(0xFFE6F0FF);
  static const Color pending = Color(0xFF8A5A00);
  static const Color pendingBg = Color(0xFFFEF3C7);

  static const Color summaryBg = Color(0xFFEDE9FF);
  static const Color calendarRangeBg = Color(0xFFE4DEFC);
}

enum PaymentPlanType {
  banner,
  attendance,
  walkieTalkie,
  safeZone,
  safeRoute,
}

extension PaymentPlanTypeX on PaymentPlanType {
  String get label {
    switch (this) {
      case PaymentPlanType.banner:
        return appL10n.payHistory_planBanner;
      case PaymentPlanType.attendance:
        return appL10n.payHistory_planAttendance;
      case PaymentPlanType.walkieTalkie:
        return appL10n.payHistory_planWalkieTalkie;
      case PaymentPlanType.safeZone:
        return appL10n.payHistory_planSafeZone;
      case PaymentPlanType.safeRoute:
        return appL10n.payHistory_planSafeRoute;
    }
  }

  Color get tileBg {
    switch (this) {
      case PaymentPlanType.banner:
        return const Color(0xFFFFF0E6);
      case PaymentPlanType.attendance:
        return const Color(0xFFE3F4EB);
      case PaymentPlanType.walkieTalkie:
        return const Color(0xFFE6F0FF);
      case PaymentPlanType.safeZone:
        return const Color(0xFFF1E9FF);
      case PaymentPlanType.safeRoute:
        return const Color(0xFFE9E8FF);
    }
  }

  Color get tileFg {
    switch (this) {
      case PaymentPlanType.banner:
        return const Color(0xFFC2410C);
      case PaymentPlanType.attendance:
        return const Color(0xFF0F7B4A);
      case PaymentPlanType.walkieTalkie:
        return const Color(0xFF1D4ED8);
      case PaymentPlanType.safeZone:
        return const Color(0xFF6D28D9);
      case PaymentPlanType.safeRoute:
        return const Color(0xFF3730A3);
    }
  }
}

enum PaymentStatus {
  paid,
  failed,
  refunded,
  pending,
}

extension PaymentStatusX on PaymentStatus {
  String get label {
    switch (this) {
      case PaymentStatus.paid:
        return appL10n.payHistory_statusPaid;
      case PaymentStatus.failed:
        return appL10n.payHistory_statusFailed;
      case PaymentStatus.refunded:
        return appL10n.payHistory_statusRefunded;
      case PaymentStatus.pending:
        return appL10n.payHistory_statusPending;
    }
  }

  Color get color {
    switch (this) {
      case PaymentStatus.paid:
        return PaymentHistoryColors.paid;
      case PaymentStatus.failed:
        return PaymentHistoryColors.failed;
      case PaymentStatus.refunded:
        return PaymentHistoryColors.refunded;
      case PaymentStatus.pending:
        return PaymentHistoryColors.pending;
    }
  }

  Color get bgColor {
    switch (this) {
      case PaymentStatus.paid:
        return PaymentHistoryColors.paidBg;
      case PaymentStatus.failed:
        return PaymentHistoryColors.failedBg;
      case PaymentStatus.refunded:
        return PaymentHistoryColors.refundedBg;
      case PaymentStatus.pending:
        return PaymentHistoryColors.pendingBg;
    }
  }
}

enum PaymentSortOption {
  newestFirst,
  oldestFirst,
  amountHighToLow,
  amountLowToHigh,
}

extension PaymentSortOptionX on PaymentSortOption {
  String get label {
    switch (this) {
      case PaymentSortOption.newestFirst:
        return appL10n.payHistory_sortNewestFirst;
      case PaymentSortOption.oldestFirst:
        return appL10n.payHistory_sortOldestFirst;
      case PaymentSortOption.amountHighToLow:
        return appL10n.payHistory_sortAmountHighToLow;
      case PaymentSortOption.amountLowToHigh:
        return appL10n.payHistory_sortAmountLowToHigh;
    }
  }

  String get pillLabel {
    switch (this) {
      case PaymentSortOption.newestFirst:
        return appL10n.payHistory_sortPillNewest;
      case PaymentSortOption.oldestFirst:
        return appL10n.payHistory_sortPillOldest;
      case PaymentSortOption.amountHighToLow:
        return appL10n.payHistory_sortPillHighLow;
      case PaymentSortOption.amountLowToHigh:
        return appL10n.payHistory_sortPillLowHigh;
    }
  }
}

enum PaymentDatePreset {
  last7Days,
  last30Days,
  last3Months,
  thisYear,
  customRange,
}

extension PaymentDatePresetX on PaymentDatePreset {
  String get label {
    switch (this) {
      case PaymentDatePreset.last7Days:
        return appL10n.payHistory_dateLast7Days;
      case PaymentDatePreset.last30Days:
        return appL10n.payHistory_dateLast30Days;
      case PaymentDatePreset.last3Months:
        return appL10n.payHistory_dateLast3Months;
      case PaymentDatePreset.thisYear:
        return appL10n.payHistory_dateThisYear;
      case PaymentDatePreset.customRange:
        return appL10n.payHistory_dateCustomRange;
    }
  }
}

class PaymentDetailField {
  final String label;
  final String value;
  final bool isDiscount;

  const PaymentDetailField({
    required this.label,
    required this.value,
    this.isDiscount = false,
  });
}

/// UI-only display model aggregating existing payment/subscription responses.
class PaymentHistoryItem {
  final String id;
  final PaymentPlanType planType;
  final String title;
  final String planDisplayName;
  final DateTime? date;
  final double? amount;
  final String currency;
  final PaymentStatus status;
  final String? paidVia;
  final String? paymentId;
  final String? subtitleMeta;
  final List<PaymentDetailField> previewFields;
  final List<PaymentDetailField> detailFields;

  const PaymentHistoryItem({
    required this.id,
    required this.planType,
    required this.title,
    required this.planDisplayName,
    this.date,
    this.amount,
    this.currency = 'INR',
    required this.status,
    this.paidVia,
    this.paymentId,
    this.subtitleMeta,
    this.previewFields = const [],
    this.detailFields = const [],
  });

  String get formattedAmount => formatAmount(amount, currency);

  static String currencySymbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'INR':
        return '₹';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      default:
        return '$currency ';
    }
  }

  static String formatAmount(double? amount, String currency) {
    if (amount == null) return '—';
    return '${currencySymbol(currency)}${amount.toStringAsFixed(2)}';
  }

  static String formatShortDate(DateTime? d) {
    if (d == null) return '—';
    return DateFormat('dd MMM').format(d);
  }

  static String formatDateTime(DateTime? d) {
    if (d == null) return '—';
    return DateFormat('dd MMM yyyy, h:mm a').format(d);
  }

  static String formatRowSubtitleDateTime(DateTime? d) {
    if (d == null) return '—';
    return '${DateFormat('dd MMM').format(d)} · ${DateFormat('h:mm a').format(d)}';
  }

  String get rowSubtitle {
    final dt = formatRowSubtitleDateTime(date);
    final parts = <String>[
      if (dt != '—') dt,
      if (paidVia != null && paidVia!.trim().isNotEmpty)
        paidVia!.trim()
      else if (subtitleMeta != null && subtitleMeta!.trim().isNotEmpty)
        subtitleMeta!.trim(),
    ];
    return parts.isEmpty ? '—' : parts.join(' · ');
  }

  static PaymentStatus _parseStatus(String? raw) {
    final s = (raw ?? '').trim().toLowerCase();
    if (s == 'paid' ||
        s == 'active' ||
        s == 'success' ||
        s == 'completed' ||
        s == 'captured') {
      return PaymentStatus.paid;
    }
    if (s == 'failed' || s == 'error' || s == 'cancelled' || s == 'canceled') {
      return PaymentStatus.failed;
    }
    if (s == 'refunded' || s == 'refund') {
      return PaymentStatus.refunded;
    }
    return PaymentStatus.pending;
  }

  static DateTime? _parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim())?.toLocal();
  }

  static String _formatRange(DateTime? start, DateTime? end) {
    if (start == null && end == null) return '—';
    if (start != null && end != null) {
      if (start.month == end.month && start.year == end.year) {
        return '${DateFormat('dd').format(start)} – ${DateFormat('dd MMM').format(end)}';
      }
      return '${DateFormat('dd MMM').format(start)} – ${DateFormat('dd MMM').format(end)}';
    }
    return formatShortDate(start ?? end);
  }

  static String _capitalize(String value) {
    final t = value.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }

  factory PaymentHistoryItem.fromBanner(UserBannerAdModel b) {
    final starts = _parseDate(b.startsAt);
    final expires = _parseDate(b.expiresAt);
    final durationLabel = b.planDurationDays != null
        ? appL10n.payHistory_daysCount(b.planDurationDays!)
        : (b.planName ?? appL10n.payHistory_planBanner);
    final slotText = appL10n.payHistory_slideNumber(b.slotNumber.toString());
    final title = '${appL10n.payHistory_planBanner} · $durationLabel · $slotText';
    final runs = _formatRange(starts, expires);
    final currency = (b.currency ?? 'INR').toUpperCase();
    final status = _parseStatus(b.paymentStatus ?? b.status);

    return PaymentHistoryItem(
      id: 'banner_${b.id}',
      planType: PaymentPlanType.banner,
      title: title,
      planDisplayName: '${appL10n.payHistory_planBanner} · $durationLabel',
      date: starts ?? expires,
      amount: b.totalPaid,
      currency: currency,
      status: status,
      subtitleMeta: slotText,
      previewFields: [
        PaymentDetailField(label: appL10n.payHistory_fieldSlot, value: slotText),
        PaymentDetailField(label: appL10n.payHistory_fieldRuns, value: runs),
        PaymentDetailField(label: appL10n.payHistory_fieldAdTitle, value: b.title),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
      ],
      detailFields: [
        PaymentDetailField(
          label: appL10n.payHistory_fieldPlan,
          value: '${appL10n.payHistory_planBanner} · $durationLabel',
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldSlot, value: slotText),
        PaymentDetailField(label: appL10n.payHistory_fieldRuns, value: runs),
        PaymentDetailField(
          label: appL10n.payHistory_fieldPlanPrice,
          value: formatAmount(b.totalPaid, currency),
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
        PaymentDetailField(label: appL10n.payHistory_fieldPaymentId, value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromAttendance(
    AttendanceOwnedSubscriptionModel sub,
  ) {
    final starts = _parseDate(sub.startsAt);
    final expires = _parseDate(sub.expiresAt);
    final interval = _capitalize(sub.billingInterval);
    final seatsText = appL10n.payHistory_seatsCount(sub.purchasedSeats);
    final validText = _formatRange(starts, expires);
    final total = sub.pricePerMember > 0
        ? sub.pricePerMember * sub.purchasedSeats
        : null;
    final currency = sub.currency.toUpperCase();

    return PaymentHistoryItem(
      id: 'attendance_${sub.id}',
      planType: PaymentPlanType.attendance,
      title: '${appL10n.payHistory_planAttendance} · $interval · $seatsText',
      planDisplayName: '${sub.planName} · $interval',
      date: starts ?? expires,
      amount: total,
      currency: currency,
      status: _parseStatus(sub.status),
      subtitleMeta: seatsText,
      previewFields: [
        PaymentDetailField(label: appL10n.payHistory_fieldGroup, value: sub.groupName),
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsText),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
      ],
      detailFields: [
        PaymentDetailField(
            label: appL10n.payHistory_fieldPlan, value: '${sub.planName} · $interval'),
        PaymentDetailField(label: appL10n.payHistory_fieldGroup, value: sub.groupName),
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsText),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(
          label: appL10n.payHistory_fieldPlanPrice,
          value: formatAmount(total, currency),
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
        PaymentDetailField(label: appL10n.payHistory_fieldPaymentId, value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromWalkieIndividual(
    WalkieIndividualSubscriptionDetails sub,
  ) {
    final interval = _capitalize(sub.billingInterval);
    final validText = _formatRange(sub.startsAt, sub.expiresAt);
    final currency = sub.currency.toUpperCase();

    return PaymentHistoryItem(
      id: 'walkie_ind_${sub.subscriptionId}',
      planType: PaymentPlanType.walkieTalkie,
      title: '${appL10n.payHistory_planWalkieTalkie} · $interval',
      planDisplayName: '${sub.planName} · $interval',
      date: sub.startsAt ?? sub.expiresAt,
      amount: sub.price,
      currency: currency,
      status: _parseStatus(sub.status),
      subtitleMeta: appL10n.payHistory_typeIndividual,
      previewFields: [
        PaymentDetailField(
          label: appL10n.payHistory_fieldType,
          value: appL10n.payHistory_typeIndividual,
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(label: appL10n.payHistory_fieldBilling, value: interval),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
      ],
      detailFields: [
        PaymentDetailField(
            label: appL10n.payHistory_fieldPlan, value: '${sub.planName} · $interval'),
        PaymentDetailField(
          label: appL10n.payHistory_fieldType,
          value: appL10n.payHistory_typeIndividual,
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(
          label: appL10n.payHistory_fieldPlanPrice,
          value: formatAmount(sub.price, currency),
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
        PaymentDetailField(label: appL10n.payHistory_fieldPaymentId, value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromWalkieTeam(
    WalkieTeamSubscriptionDetails sub,
  ) {
    final interval = _capitalize(sub.billingInterval);
    final seatsText = appL10n.payHistory_seatsCount(sub.purchasedSeats);
    final validText = _formatRange(sub.startsAt, sub.expiresAt);
    final currency = sub.currency.toUpperCase();

    return PaymentHistoryItem(
      id: 'walkie_team_${sub.subscriptionId}',
      planType: PaymentPlanType.walkieTalkie,
      title: '${appL10n.payHistory_planWalkieTalkieTeam} · $interval',
      planDisplayName: '${sub.planName} · $interval',
      date: sub.purchasedAt ?? sub.startsAt ?? sub.expiresAt,
      amount: sub.price,
      currency: currency,
      status: _parseStatus(sub.status),
      subtitleMeta: seatsText,
      previewFields: [
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsText),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(label: appL10n.payHistory_fieldBilling, value: interval),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
      ],
      detailFields: [
        PaymentDetailField(
            label: appL10n.payHistory_fieldPlan, value: '${sub.planName} · $interval'),
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsText),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(
          label: appL10n.payHistory_fieldPlanPrice,
          value: formatAmount(sub.price, currency),
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
        PaymentDetailField(label: appL10n.payHistory_fieldPaymentId, value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromSafeSubscription(SafeSubscriptionModel sub) {
    final isRoute = sub.featureType == 'safe_route';
    final planType =
        isRoute ? PaymentPlanType.safeRoute : PaymentPlanType.safeZone;
    final prefix = isRoute
        ? appL10n.payHistory_planSafeRoute
        : appL10n.payHistory_planSafeZone;
    final typeLabel = _capitalize(sub.planType);
    final seatsText = appL10n.payHistory_seatsCount(sub.purchasedSeats);
    final validText = _formatRange(sub.startsAt, sub.expiresAt);
    final titleName = (sub.planName != null && sub.planName!.trim().isNotEmpty)
        ? sub.planName!.trim()
        : '$prefix $typeLabel';

    return PaymentHistoryItem(
      id: 'safe_${sub.id}',
      planType: planType,
      title: titleName,
      planDisplayName: titleName,
      date: sub.startsAt ?? sub.expiresAt,
      amount: null,
      currency: 'INR',
      status: _parseStatus(sub.status),
      subtitleMeta: seatsText,
      previewFields: [
        PaymentDetailField(label: appL10n.payHistory_fieldType, value: typeLabel),
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsText),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
      ],
      detailFields: [
        PaymentDetailField(label: appL10n.payHistory_fieldPlan, value: titleName),
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsText),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validText),
        PaymentDetailField(label: appL10n.payHistory_fieldPlanPrice, value: '—'),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: '—'),
        PaymentDetailField(label: appL10n.payHistory_fieldPaymentId, value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromApiJson(Map<String, dynamic> json) {
    final module = (json['module'] ?? '').toString().toLowerCase();
    final PaymentPlanType planType;
    switch (module) {
      case 'banner':
        planType = PaymentPlanType.banner;
        break;
      case 'attendance':
        planType = PaymentPlanType.attendance;
        break;
      case 'walkie_talkie':
        planType = PaymentPlanType.walkieTalkie;
        break;
      case 'safe_route':
        planType = PaymentPlanType.safeRoute;
        break;
      case 'safe_zone':
      default:
        planType = PaymentPlanType.safeZone;
        break;
    }

    final statusStr = (json['status'] ?? 'pending').toString().toLowerCase();
    final PaymentStatus status;
    switch (statusStr) {
      case 'paid':
      case 'captured':
      case 'success':
        status = PaymentStatus.paid;
        break;
      case 'failed':
        status = PaymentStatus.failed;
        break;
      case 'refunded':
        status = PaymentStatus.refunded;
        break;
      default:
        status = PaymentStatus.pending;
        break;
    }

    final currency = (json['currency'] ?? 'INR').toString().toUpperCase();
    final amount = _toDouble(json['amount']);
    final planPrice = _toDouble(json['planPrice']);
    final discountAmount = _toDouble(json['discountAmount']) ?? 0;
    final gstPercent = _toDouble(json['gstPercent']) ?? 0;
    final gstAmount = _toDouble(json['gstAmount']) ?? 0;
    final couponCode = json['couponCode']?.toString();
    final paidVia = json['paidVia']?.toString() ?? 'Razorpay';
    final paymentId = json['paymentId']?.toString() ?? json['orderId']?.toString();
    final date = _parseDate(json['transactionAt'] ?? json['paidAt'] ?? json['createdAt']);
    final details = (json['details'] is Map)
        ? Map<String, dynamic>.from(json['details'] as Map)
        : <String, dynamic>{};

    final title = (json['title'] ?? planType.label).toString();
    final planDisplayName = (json['planName'] ?? title).toString();

    final previewFields = <PaymentDetailField>[];
    final detailFields = <PaymentDetailField>[
      PaymentDetailField(
        label: appL10n.payHistory_fieldPlan,
        value: '${planType.label} · $planDisplayName',
      ),
    ];

    if (planType == PaymentPlanType.banner) {
      final slotLabel = details['slotLabel']?.toString() ??
          (details['slotNumber'] != null
              ? appL10n.payHistory_slotNumber(details['slotNumber'].toString())
              : '—');
      final runs = details['runs']?.toString() ?? '—';
      final couponText = (couponCode != null && couponCode.isNotEmpty)
          ? (discountAmount > 0
              ? '$couponCode (-${formatAmount(discountAmount, currency)})'
              : couponCode)
          : '—';

      previewFields.addAll([
        PaymentDetailField(label: appL10n.payHistory_fieldSlot, value: slotLabel),
        PaymentDetailField(label: appL10n.payHistory_fieldRuns, value: runs),
        PaymentDetailField(
          label: appL10n.payHistory_fieldCoupon,
          value: couponText,
          isDiscount: discountAmount > 0,
        ),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: paidVia),
      ]);

      detailFields.addAll([
        PaymentDetailField(label: appL10n.payHistory_fieldSlot, value: slotLabel),
        PaymentDetailField(label: appL10n.payHistory_fieldRuns, value: runs),
      ]);
    } else {
      final parsedSeats = details['seats'] != null
          ? int.tryParse(details['seats'].toString())
          : null;
      final seatsLabel = details['seatsLabel']?.toString() ??
          (parsedSeats != null
              ? appL10n.payHistory_seatsCount(parsedSeats)
              : (details['seats'] != null ? '${details['seats']}' : '—'));
      final validity = details['validity']?.toString() ?? '—';
      final groupName = details['groupName']?.toString();

      previewFields.addAll([
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsLabel),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validity),
        if (groupName != null && groupName.isNotEmpty)
          PaymentDetailField(label: appL10n.payHistory_fieldGroup, value: groupName)
        else if (couponCode != null && couponCode.isNotEmpty)
          PaymentDetailField(
            label: appL10n.payHistory_fieldCoupon,
            value: discountAmount > 0
                ? '$couponCode (-${formatAmount(discountAmount, currency)})'
                : couponCode,
            isDiscount: discountAmount > 0,
          )
        else
          PaymentDetailField(
            label: appL10n.payHistory_fieldPlan,
            value: planDisplayName,
          ),
        PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: paidVia),
      ]);

      detailFields.addAll([
        PaymentDetailField(label: appL10n.payHistory_fieldSeats, value: seatsLabel),
        PaymentDetailField(label: appL10n.payHistory_fieldValid, value: validity),
        if (groupName != null && groupName.isNotEmpty)
          PaymentDetailField(label: appL10n.payHistory_fieldGroup, value: groupName),
      ]);
    }

    detailFields.add(
      PaymentDetailField(
        label: appL10n.payHistory_fieldPlanPrice,
        value: formatAmount(planPrice ?? amount, currency),
      ),
    );
    if (discountAmount > 0) {
      final suffix = (couponCode != null && couponCode.isNotEmpty) ? ' ($couponCode)' : '';
      detailFields.add(
        PaymentDetailField(
          label: '${appL10n.payHistory_fieldCoupon}$suffix',
          value: '-${formatAmount(discountAmount, currency)}',
          isDiscount: true,
        ),
      );
    }
    detailFields.addAll([
      PaymentDetailField(
        label: appL10n.payHistory_fieldGst(gstPercent.toStringAsFixed(0)),
        value: formatAmount(gstAmount, currency),
      ),
      PaymentDetailField(label: appL10n.payHistory_fieldPaidVia, value: paidVia),
      PaymentDetailField(
        label: appL10n.payHistory_fieldPaymentId,
        value: paymentId ?? '—',
      ),
    ]);

    final subtitleMeta = planType == PaymentPlanType.banner
        ? paidVia
        : (details['seatsLabel']?.toString() ?? paidVia);

    return PaymentHistoryItem(
      id: (json['id'] ?? '').toString(),
      planType: planType,
      title: title,
      planDisplayName: planDisplayName,
      date: date,
      amount: amount,
      currency: currency,
      status: status,
      paidVia: paidVia,
      paymentId: paymentId,
      subtitleMeta: subtitleMeta,
      previewFields: previewFields,
      detailFields: detailFields,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

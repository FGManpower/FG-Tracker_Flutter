import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/Model/walkie_talkie_trial_details_model.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';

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
        return 'Banner';
      case PaymentPlanType.attendance:
        return 'Attendance';
      case PaymentPlanType.walkieTalkie:
        return 'Walkie-Talkie';
      case PaymentPlanType.safeZone:
        return 'Safe Zone';
      case PaymentPlanType.safeRoute:
        return 'Safe Route';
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
        return 'Paid';
      case PaymentStatus.failed:
        return 'Failed';
      case PaymentStatus.refunded:
        return 'Refunded';
      case PaymentStatus.pending:
        return 'Pending';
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
        return 'Newest first';
      case PaymentSortOption.oldestFirst:
        return 'Oldest first';
      case PaymentSortOption.amountHighToLow:
        return 'Amount: high to low';
      case PaymentSortOption.amountLowToHigh:
        return 'Amount: low to high';
    }
  }

  String get pillLabel {
    switch (this) {
      case PaymentSortOption.newestFirst:
        return 'Newest';
      case PaymentSortOption.oldestFirst:
        return 'Oldest';
      case PaymentSortOption.amountHighToLow:
        return 'High–Low';
      case PaymentSortOption.amountLowToHigh:
        return 'Low–High';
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
        return 'Last 7 days';
      case PaymentDatePreset.last30Days:
        return 'Last 30 days';
      case PaymentDatePreset.last3Months:
        return 'Last 3 months';
      case PaymentDatePreset.thisYear:
        return 'This year';
      case PaymentDatePreset.customRange:
        return 'Custom range';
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
        ? '${b.planDurationDays} days'
        : (b.planName ?? 'Banner');
    final title = 'Banner · $durationLabel · Slide ${b.slotNumber}';
    final runs = _formatRange(starts, expires);
    final currency = (b.currency ?? 'INR').toUpperCase();
    final status = _parseStatus(b.paymentStatus ?? b.status);
    final slotText = 'Slide ${b.slotNumber}';

    return PaymentHistoryItem(
      id: 'banner_${b.id}',
      planType: PaymentPlanType.banner,
      title: title,
      planDisplayName: 'Banner · $durationLabel',
      date: starts ?? expires,
      amount: b.totalPaid,
      currency: currency,
      status: status,
      subtitleMeta: slotText,
      previewFields: [
        PaymentDetailField(label: 'Slot', value: slotText),
        PaymentDetailField(label: 'Runs', value: runs),
        PaymentDetailField(label: 'Ad Title', value: b.title),
        const PaymentDetailField(label: 'Paid via', value: '—'),
      ],
      detailFields: [
        PaymentDetailField(label: 'Plan', value: 'Banner · $durationLabel'),
        PaymentDetailField(label: 'Slot', value: slotText),
        PaymentDetailField(label: 'Runs', value: runs),
        PaymentDetailField(
          label: 'Plan price',
          value: formatAmount(b.totalPaid, currency),
        ),
        const PaymentDetailField(label: 'Paid via', value: '—'),
        const PaymentDetailField(label: 'Payment ID', value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromAttendance(
    AttendanceOwnedSubscriptionModel sub,
  ) {
    final starts = _parseDate(sub.startsAt);
    final expires = _parseDate(sub.expiresAt);
    final interval = _capitalize(sub.billingInterval);
    final seatsText =
        '${sub.purchasedSeats} ${sub.purchasedSeats == 1 ? 'seat' : 'seats'}';
    final validText = _formatRange(starts, expires);
    final total = sub.pricePerMember > 0
        ? sub.pricePerMember * sub.purchasedSeats
        : null;
    final currency = sub.currency.toUpperCase();

    return PaymentHistoryItem(
      id: 'attendance_${sub.id}',
      planType: PaymentPlanType.attendance,
      title: 'Attendance · $interval · $seatsText',
      planDisplayName: '${sub.planName} · $interval',
      date: starts ?? expires,
      amount: total,
      currency: currency,
      status: _parseStatus(sub.status),
      subtitleMeta: seatsText,
      previewFields: [
        PaymentDetailField(label: 'Group', value: sub.groupName),
        PaymentDetailField(label: 'Seats', value: seatsText),
        PaymentDetailField(label: 'Valid', value: validText),
        const PaymentDetailField(label: 'Paid via', value: '—'),
      ],
      detailFields: [
        PaymentDetailField(
            label: 'Plan', value: '${sub.planName} · $interval'),
        PaymentDetailField(label: 'Group', value: sub.groupName),
        PaymentDetailField(label: 'Seats', value: seatsText),
        PaymentDetailField(label: 'Valid', value: validText),
        PaymentDetailField(
          label: 'Plan price',
          value: formatAmount(total, currency),
        ),
        const PaymentDetailField(label: 'Paid via', value: '—'),
        const PaymentDetailField(label: 'Payment ID', value: '—'),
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
      title: 'Walkie-Talkie · $interval',
      planDisplayName: '${sub.planName} · $interval',
      date: sub.startsAt ?? sub.expiresAt,
      amount: sub.price,
      currency: currency,
      status: _parseStatus(sub.status),
      subtitleMeta: 'Individual',
      previewFields: [
        const PaymentDetailField(label: 'Type', value: 'Individual'),
        PaymentDetailField(label: 'Valid', value: validText),
        PaymentDetailField(label: 'Billing', value: interval),
        const PaymentDetailField(label: 'Paid via', value: '—'),
      ],
      detailFields: [
        PaymentDetailField(
            label: 'Plan', value: '${sub.planName} · $interval'),
        const PaymentDetailField(label: 'Type', value: 'Individual'),
        PaymentDetailField(label: 'Valid', value: validText),
        PaymentDetailField(
          label: 'Plan price',
          value: formatAmount(sub.price, currency),
        ),
        const PaymentDetailField(label: 'Paid via', value: '—'),
        const PaymentDetailField(label: 'Payment ID', value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromWalkieTeam(
    WalkieTeamSubscriptionDetails sub,
  ) {
    final interval = _capitalize(sub.billingInterval);
    final seatsText =
        '${sub.purchasedSeats} ${sub.purchasedSeats == 1 ? 'seat' : 'seats'}';
    final validText = _formatRange(sub.startsAt, sub.expiresAt);
    final currency = sub.currency.toUpperCase();

    return PaymentHistoryItem(
      id: 'walkie_team_${sub.subscriptionId}',
      planType: PaymentPlanType.walkieTalkie,
      title: 'Walkie-Talkie Team · $interval',
      planDisplayName: '${sub.planName} · $interval',
      date: sub.purchasedAt ?? sub.startsAt ?? sub.expiresAt,
      amount: sub.price,
      currency: currency,
      status: _parseStatus(sub.status),
      subtitleMeta: seatsText,
      previewFields: [
        PaymentDetailField(label: 'Seats', value: seatsText),
        PaymentDetailField(label: 'Valid', value: validText),
        PaymentDetailField(label: 'Billing', value: interval),
        const PaymentDetailField(label: 'Paid via', value: '—'),
      ],
      detailFields: [
        PaymentDetailField(
            label: 'Plan', value: '${sub.planName} · $interval'),
        PaymentDetailField(label: 'Seats', value: seatsText),
        PaymentDetailField(label: 'Valid', value: validText),
        PaymentDetailField(
          label: 'Plan price',
          value: formatAmount(sub.price, currency),
        ),
        const PaymentDetailField(label: 'Paid via', value: '—'),
        const PaymentDetailField(label: 'Payment ID', value: '—'),
      ],
    );
  }

  factory PaymentHistoryItem.fromSafeSubscription(SafeSubscriptionModel sub) {
    final isRoute = sub.featureType == 'safe_route';
    final planType =
        isRoute ? PaymentPlanType.safeRoute : PaymentPlanType.safeZone;
    final prefix = isRoute ? 'Safe Route' : 'Safe Zone';
    final typeLabel = _capitalize(sub.planType);
    final seatsText =
        '${sub.purchasedSeats} ${sub.purchasedSeats == 1 ? 'seat' : 'seats'}';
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
        PaymentDetailField(label: 'Type', value: typeLabel),
        PaymentDetailField(label: 'Seats', value: seatsText),
        PaymentDetailField(label: 'Valid', value: validText),
        const PaymentDetailField(label: 'Paid via', value: '—'),
      ],
      detailFields: [
        PaymentDetailField(label: 'Plan', value: titleName),
        PaymentDetailField(label: 'Seats', value: seatsText),
        PaymentDetailField(label: 'Valid', value: validText),
        const PaymentDetailField(label: 'Plan price', value: '—'),
        const PaymentDetailField(label: 'Paid via', value: '—'),
        const PaymentDetailField(label: 'Payment ID', value: '—'),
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
      PaymentDetailField(label: 'Plan', value: '${planType.label} · $planDisplayName'),
    ];

    if (planType == PaymentPlanType.banner) {
      final slotLabel = details['slotLabel']?.toString() ??
          (details['slotNumber'] != null ? 'Slot ${details['slotNumber']}' : '—');
      final runs = details['runs']?.toString() ?? '—';
      final couponText = (couponCode != null && couponCode.isNotEmpty)
          ? (discountAmount > 0
              ? '$couponCode (-${formatAmount(discountAmount, currency)})'
              : couponCode)
          : '—';

      previewFields.addAll([
        PaymentDetailField(label: 'Slot', value: slotLabel),
        PaymentDetailField(label: 'Runs', value: runs),
        PaymentDetailField(
          label: 'Coupon',
          value: couponText,
          isDiscount: discountAmount > 0,
        ),
        PaymentDetailField(label: 'Paid via', value: paidVia),
      ]);

      detailFields.addAll([
        PaymentDetailField(label: 'Slot', value: slotLabel),
        PaymentDetailField(label: 'Runs', value: runs),
      ]);
    } else {
      final seatsLabel = details['seatsLabel']?.toString() ??
          (details['seats'] != null ? '${details['seats']} seats' : '—');
      final validity = details['validity']?.toString() ?? '—';
      final groupName = details['groupName']?.toString();

      previewFields.addAll([
        PaymentDetailField(label: 'Seats', value: seatsLabel),
        PaymentDetailField(label: 'Valid', value: validity),
        if (groupName != null && groupName.isNotEmpty)
          PaymentDetailField(label: 'Group', value: groupName)
        else if (couponCode != null && couponCode.isNotEmpty)
          PaymentDetailField(
            label: 'Coupon',
            value: discountAmount > 0
                ? '$couponCode (-${formatAmount(discountAmount, currency)})'
                : couponCode,
            isDiscount: discountAmount > 0,
          )
        else
          PaymentDetailField(
            label: 'Plan',
            value: planDisplayName,
          ),
        PaymentDetailField(label: 'Paid via', value: paidVia),
      ]);

      detailFields.addAll([
        PaymentDetailField(label: 'Seats', value: seatsLabel),
        PaymentDetailField(label: 'Valid', value: validity),
        if (groupName != null && groupName.isNotEmpty)
          PaymentDetailField(label: 'Group', value: groupName),
      ]);
    }

    detailFields.add(
      PaymentDetailField(
        label: 'Plan price',
        value: formatAmount(planPrice ?? amount, currency),
      ),
    );
    if (discountAmount > 0) {
      final suffix = (couponCode != null && couponCode.isNotEmpty) ? ' ($couponCode)' : '';
      detailFields.add(
        PaymentDetailField(
          label: 'Coupon$suffix',
          value: '-${formatAmount(discountAmount, currency)}',
          isDiscount: true,
        ),
      );
    }
    detailFields.addAll([
      PaymentDetailField(
        label: 'GST (${gstPercent.toStringAsFixed(0)}%)',
        value: formatAmount(gstAmount, currency),
      ),
      PaymentDetailField(label: 'Paid via', value: paidVia),
      PaymentDetailField(label: 'Payment ID', value: paymentId ?? '—'),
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

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString())?.toLocal();
  }
}

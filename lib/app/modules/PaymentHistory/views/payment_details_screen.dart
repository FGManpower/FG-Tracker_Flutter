import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fgtracker/app/modules/PaymentHistory/models/payment_history_item.dart';
import 'package:fgtracker/app/modules/PaymentHistory/widgets/payment_history_widgets.dart';
import 'package:fgtracker/app/modules/home/Views/contact_us_bottom_sheet.dart';
import 'package:fgtracker/gen/fonts.gen.dart';

class PaymentDetailsScreen extends StatelessWidget {
  final PaymentHistoryItem item;

  const PaymentDetailsScreen({
    super.key,
    required this.item,
  });

  String get _appBarSubtitle {
    final dateStr =
        item.date != null ? DateFormat('dd MMM').format(item.date!) : '—';
    return '${item.planType.label} · $dateStr';
  }

  void _shareReceipt() {
    final lines = <String>[
      'FG Tracker - Payment Receipt',
      'Plan: ${item.planDisplayName}',
      'Amount: ${item.formattedAmount}',
      'Status: ${item.status.label}',
      'Date: ${PaymentHistoryItem.formatDateTime(item.date)}',
      for (final f in item.detailFields) '${f.label}: ${f.value}',
    ];
    SharePlus.instance.share(ShareParams(text: lines.join('\n')));
  }

  @override
  Widget build(BuildContext context) {
    final isFailed = item.status == PaymentStatus.failed;
    return Theme(
      data: ThemeData.light(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: PaymentHistoryColors.background,
      ),
      child: Scaffold(
        backgroundColor: PaymentHistoryColors.background,
        appBar: AppBar(
          backgroundColor: PaymentHistoryColors.surface,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: PaymentHistoryColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: PaymentHistoryColors.textDark,
                size: 22,
              ),
            ),
          ),
          titleSpacing: 4,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Payment details',
                style: TextStyle(
                  fontSize: 16,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: PaymentHistoryColors.textDark,
                ),
              ),
              Text(
                _appBarSubtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontFamily: FontFamily.interRegular,
                  color: PaymentHistoryColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                onPressed: _shareReceipt,
                tooltip: 'Share',
                icon: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: PaymentHistoryColors.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.north_east_rounded,
                    color: PaymentHistoryColors.primary,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                  decoration: BoxDecoration(
                    color: PaymentHistoryColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: PaymentHistoryColors.border),
                  ),
                  child: Column(
                    children: [
                      PlanIconTile(planType: item.planType, size: 42),
                      const SizedBox(height: 14),
                      Text(
                        item.formattedAmount,
                        style: TextStyle(
                          fontSize: 28,
                          fontFamily: FontFamily.interBold,
                          fontWeight: FontWeight.w700,
                          color: isFailed
                              ? PaymentHistoryColors.failed
                              : PaymentHistoryColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: item.status.bgColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.status.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontFamily: FontFamily.interSemiBold,
                            fontWeight: FontWeight.w600,
                            color: item.status.color,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        PaymentHistoryItem.formatDateTime(item.date),
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: FontFamily.interRegular,
                          color: PaymentHistoryColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const DashedDivider(),
                      const SizedBox(height: 14),
                      ...item.detailFields.map(
                        (f) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                f.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontFamily: FontFamily.interRegular,
                                  color: PaymentHistoryColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  f.value,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontFamily: FontFamily.interSemiBold,
                                    fontWeight: FontWeight.w600,
                                    color: f.isDiscount
                                        ? PaymentHistoryColors.paid
                                        : PaymentHistoryColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PaymentGradientButton(
                  label: 'Share',
                  icon: Icons.share_rounded,
                  onPressed: _shareReceipt,
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () => showContactUsBottomSheet(context),
                  style: TextButton.styleFrom(
                    foregroundColor: PaymentHistoryColors.primary,
                  ),
                  child: const Text(
                    'Need help with this payment?',
                    style: TextStyle(
                      fontSize: 13,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

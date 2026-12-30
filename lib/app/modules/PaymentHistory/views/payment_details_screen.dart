import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fgtracker/app/Data/Repositories/payment_history_repo.dart';
import 'package:fgtracker/app/Data/Services/Share/app_share_service.dart';
import 'package:fgtracker/app/modules/PaymentHistory/models/payment_history_item.dart';
import 'package:fgtracker/app/modules/PaymentHistory/widgets/payment_history_widgets.dart';
import 'package:fgtracker/app/modules/home/Views/contact_us_bottom_sheet.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';

class PaymentDetailsScreen extends StatefulWidget {
  final PaymentHistoryItem item;

  const PaymentDetailsScreen({
    super.key,
    required this.item,
  });

  @override
  State<PaymentDetailsScreen> createState() => _PaymentDetailsScreenState();
}

class _PaymentDetailsScreenState extends State<PaymentDetailsScreen> {
  bool _isDownloadingPdf = false;
  bool _isSharing = false;

  PaymentHistoryItem get item => widget.item;

  String get _appBarSubtitle {
    final dateStr =
        item.date != null ? DateFormat('dd MMM').format(item.date!) : '—';
    return '${item.planType.label} · $dateStr';
  }

  Rect _shareOriginFromContext(BuildContext? btnContext) {
    final targetContext = btnContext ?? context;
    final box = targetContext.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && !box.size.isEmpty) {
      final origin = box.localToGlobal(Offset.zero) & box.size;
      if (origin.width > 0 && origin.height > 0) {
        return origin;
      }
    }
    final size = MediaQuery.sizeOf(context);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 1,
      height: 1,
    );
  }

  Future<void> _downloadInvoice() async {
    if (_isDownloadingPdf || _isSharing) return;
    setState(() => _isDownloadingPdf = true);
    try {
      final saved = await PaymentHistoryRepo.saveInvoiceToDevice(
        item.id,
        date: item.date,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text(
            'Saved to ${saved.locationLabel}: ${saved.fileName}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: context.l10n.common_open,
            onPressed: () async {
              final res = await OpenFile.open(
                saved.filePath,
                type: 'application/pdf',
              );
              if (res.type != ResultType.done && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      res.message.isNotEmpty
                          ? res.message
                          : context.l10n.payHistory_invoiceDownloadError,
                    ),
                  ),
                );
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg.isNotEmpty ? msg : context.l10n.payHistory_invoiceDownloadError,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  Future<void> _shareReceipt(BuildContext? btnContext) async {
    if (_isSharing || _isDownloadingPdf) return;
    final origin = _shareOriginFromContext(btnContext);
    final l10n = context.l10n;
    final fileName = PaymentHistoryRepo.buildInvoiceFileName(
      item.id,
      date: item.date,
    );
    final lines = <String>[
      l10n.payHistory_shareReceiptHeader,
      l10n.payHistory_sharePlan(item.planDisplayName),
      l10n.payHistory_shareAmount(item.formattedAmount),
      l10n.payHistory_shareStatus(item.status.label),
      l10n.payHistory_shareDate(PaymentHistoryItem.formatDateTime(item.date)),
      for (final f in item.detailFields) '${f.label}: ${f.value}',
      '',
      'Android: ${AppShareService.playStoreUrl}',
      'iOS: ${AppShareService.appStoreUrl}',
    ];

    setState(() => _isSharing = true);
    try {
      final filePath = await PaymentHistoryRepo.fetchInvoicePdfFile(
        item.id,
        fileName: fileName,
      );
      if (!mounted) return;
      setState(() => _isSharing = false);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(filePath, mimeType: 'application/pdf', name: fileName),
          ],
          subject: '${l10n.payHistory_shareReceiptHeader} - ${item.planDisplayName}',
          text: lines.join('\n'),
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSharing = false);
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg.isNotEmpty ? msg : context.l10n.payHistory_invoiceDownloadError,
          ),
        ),
      );
    }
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
              Text(
                context.l10n.payHistory_detailsTitle,
                style: const TextStyle(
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
              child: Builder(
                builder: (btnCtx) => IconButton(
                  onPressed: _isSharing || _isDownloadingPdf
                      ? null
                      : () => _shareReceipt(btnCtx),
                  tooltip: context.l10n.common_share,
                  icon: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: PaymentHistoryColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _isSharing
                        ? const Padding(
                            padding: EdgeInsets.all(8),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: PaymentHistoryColors.primary,
                            ),
                          )
                        : const Icon(
                            Icons.north_east_rounded,
                            color: PaymentHistoryColors.primary,
                            size: 18,
                          ),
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
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isDownloadingPdf ? null : _downloadInvoice,
                        icon: _isDownloadingPdf
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: PaymentHistoryColors.primary,
                                ),
                              )
                            : const Icon(Icons.download_rounded, size: 18),
                        label: Text(
                          _isDownloadingPdf
                              ? context.l10n.payHistory_downloading
                              : context.l10n.payHistory_invoicePdf,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontFamily: FontFamily.interSemiBold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: PaymentHistoryColors.primary,
                          side: const BorderSide(
                            color: PaymentHistoryColors.border,
                          ),
                          backgroundColor: PaymentHistoryColors.surface,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(23),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Builder(
                        builder: (btnCtx) => PaymentGradientButton(
                          label: _isSharing
                              ? context.l10n.payHistory_downloading
                              : context.l10n.common_share,
                          icon: _isSharing ? null : Icons.share_rounded,
                          onPressed: _isSharing || _isDownloadingPdf
                              ? null
                              : () => _shareReceipt(btnCtx),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () => showContactUsBottomSheet(context),
                  style: TextButton.styleFrom(
                    foregroundColor: PaymentHistoryColors.primary,
                  ),
                  child: Text(
                    context.l10n.payHistory_needHelp,
                    style: const TextStyle(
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

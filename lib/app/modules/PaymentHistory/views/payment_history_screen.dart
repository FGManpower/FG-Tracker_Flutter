import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fgtracker/app/Data/Repositories/payment_history_repo.dart';
import 'package:fgtracker/app/Data/Services/Socket/payment_socket_service.dart';
import 'package:fgtracker/app/modules/PaymentHistory/models/payment_history_item.dart';
import 'package:fgtracker/app/modules/PaymentHistory/views/payment_details_screen.dart';
import 'package:fgtracker/app/modules/PaymentHistory/widgets/payment_history_widgets.dart';
import 'package:fgtracker/app/modules/home/Views/contact_us_bottom_sheet.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  bool _isLoading = true;
  bool _isSearching = false;
  bool _pdfSupported = true;
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  List<PaymentHistoryItem> _allItems = [];
  PaymentFilterState _filter = const PaymentFilterState();
  PaymentSortOption _sortOption = PaymentSortOption.newestFirst;

  PaymentSocketService? _paymentSocket;
  Worker? _socketWorker;

  @override
  void initState() {
    super.initState();
    _initRealtimeSocket();
    _loadPayments();
  }

  void _initRealtimeSocket() {
    _paymentSocket = Get.isRegistered<PaymentSocketService>()
        ? Get.find<PaymentSocketService>()
        : Get.put(PaymentSocketService());
    _paymentSocket!.connect();
    _socketWorker = ever<Map<String, dynamic>?>(
      _paymentSocket!.onPaymentEvent,
      (event) {
        if (!mounted || event == null) return;
        final rawPayment = event['payment'];
        if (rawPayment is Map) {
          final updatedItem = PaymentHistoryItem.fromApiJson(
            Map<String, dynamic>.from(rawPayment),
          );
          setState(() {
            final idx = _allItems.indexWhere((e) => e.id == updatedItem.id);
            if (idx >= 0) {
              _allItems[idx] = updatedItem;
            } else {
              _allItems = [updatedItem, ..._allItems];
            }
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _socketWorker?.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadPayments() async {
    if (!mounted) return;
    setState(() => _isLoading = _allItems.isEmpty);

    try {
      final result = await PaymentHistoryRepo.getPaymentHistory();
      if (!mounted) return;
      setState(() {
        _allItems = result.items;
        _pdfSupported = result.pdfSupported;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<PaymentHistoryItem> get _visibleItems => _filter.apply(
        _allItems,
        searchQuery: _searchCtrl.text,
        sort: _sortOption,
      );

  List<_MonthGroup> _groupByMonth(List<PaymentHistoryItem> items) {
    final map = <String, List<PaymentHistoryItem>>{};
    final order = <String>[];

    for (final item in items) {
      final key = item.date != null
          ? DateFormat('MMMM yyyy').format(item.date!).toUpperCase()
          : context.l10n.payHistory_otherMonth;
      if (!map.containsKey(key)) {
        map[key] = [];
        order.add(key);
      }
      map[key]!.add(item);
    }

    return order.map((k) {
      final groupItems = map[k]!;
      double paidSum = 0;
      bool hasPaidAmount = false;
      String currency = 'INR';
      for (final it in groupItems) {
        if (it.status == PaymentStatus.paid && it.amount != null) {
          paidSum += it.amount!;
          hasPaidAmount = true;
          currency = it.currency;
        }
      }
      return _MonthGroup(
        header: k,
        items: groupItems,
        paidTotal: hasPaidAmount
            ? PaymentHistoryItem.formatAmount(paidSum, currency)
            : '—',
      );
    }).toList();
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => PaymentFilterSheet(
        initialFilter: _filter,
        allItems: _allItems,
        searchQuery: _searchCtrl.text,
        sortOption: _sortOption,
        onApply: (next) => setState(() => _filter = next),
      ),
    );
  }

  void _openSortSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => PaymentSortSheet(
        currentSort: _sortOption,
        onApply: (next) => setState(() => _sortOption = next),
      ),
    );
  }

  void _openQuickPreview(PaymentHistoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => PaymentQuickPreviewSheet(
        item: item,
        onInvoiceTap: _pdfSupported ? () => _downloadSingleInvoice(item) : null,
        onFullDetails: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PaymentDetailsScreen(item: item),
            ),
          );
        },
        onContactSupport: () => showContactUsBottomSheet(context),
      ),
    );
  }

  Future<void> _downloadSingleInvoice(PaymentHistoryItem item) async {
    try {
      await PaymentHistoryRepo.downloadInvoicePdf(item.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.payHistory_invoiceDownloadError)),
      );
    }
  }

  void _openPdfExportSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => PaymentPdfExportSheet(
        onDownload: (type) async {
          try {
            await PaymentHistoryRepo.exportPdf(
              type: type,
              filter: _filter,
              searchQuery: _searchCtrl.text,
              sort: _sortOption,
            );
          } catch (_) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.payHistory_pdfGenerateError)),
            );
          }
        },
      ),
    );
  }

  void _clearAllFilters() {
    setState(() {
      _filter = const PaymentFilterState();
      _searchCtrl.clear();
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleItems;
    final groups = _groupByMonth(visible);
    final hasFilters = _filter.hasActiveFilters;

    return Theme(
      data: ThemeData.light(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: PaymentHistoryColors.background,
      ),
      child: Scaffold(
        backgroundColor: PaymentHistoryColors.background,
        appBar: _buildAppBar(),
        body: Stack(
          children: [
            RefreshIndicator(
              color: PaymentHistoryColors.primary,
              onRefresh: _loadPayments,
              child: _isLoading
                  ? const PaymentHistorySkeleton()
                  : _allItems.isEmpty
                      ? _buildEmptyAllState()
                      : visible.isEmpty
                          ? _buildEmptyFilteredState()
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                              itemCount:
                                  groups.length + (hasFilters ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (hasFilters && index == 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: _buildFilteredSummaryCard(visible),
                                  );
                                }
                                final groupIndex =
                                    hasFilters ? index - 1 : index;
                                return _buildMonthSection(groups[groupIndex]);
                              },
                            ),
            ),
            if (!_isLoading && _allItems.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.of(context).padding.bottom + 16,
                child: Center(
                  child: PaymentFloatingPill(
                    activeFilterCount: _filter.activeFilterCount,
                    sortOption: _sortOption,
                    onFilterTap: _openFilterSheet,
                    onSortTap: _openSortSheet,
                    onClearTap: _clearAllFilters,
                    onPdfTap: _pdfSupported ? _openPdfExportSheet : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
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
      title: _isSearching
          ? TextField(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(
                fontSize: 14.5,
                fontFamily: FontFamily.interMedium,
                color: PaymentHistoryColors.textDark,
              ),
              decoration: InputDecoration(
                hintText: context.l10n.payHistory_searchHint,
                hintStyle: const TextStyle(
                  fontSize: 14,
                  fontFamily: FontFamily.interRegular,
                  color: PaymentHistoryColors.textSecondary,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.payHistory_title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: PaymentHistoryColors.textDark,
                  ),
                ),
                Text(
                  _filter.hasActiveFilters
                      ? _filter.summaryLabel()
                      : context.l10n.payHistory_allPlans,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchCtrl.clear();
                } else {
                  _isSearching = true;
                  Future.microtask(() => _searchFocus.requestFocus());
                }
              });
            },
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: PaymentHistoryColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _isSearching ? Icons.close_rounded : Icons.search_rounded,
                color: PaymentHistoryColors.primary,
                size: 19,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilteredSummaryCard(List<PaymentHistoryItem> items) {
    double paidSum = 0;
    bool hasAmount = false;
    String currency = 'INR';
    for (final it in items) {
      if (it.status == PaymentStatus.paid && it.amount != null) {
        paidSum += it.amount!;
        hasAmount = true;
        currency = it.currency;
      }
    }
    final totalText = hasAmount
        ? PaymentHistoryItem.formatAmount(paidSum, currency)
        : '—';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: PaymentHistoryColors.summaryBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _filter.summaryLabel(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontFamily: FontFamily.interMedium,
                    color: PaymentHistoryColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  totalText,
                  style: const TextStyle(
                    fontSize: 18,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: PaymentHistoryColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Text(
            context.l10n.payHistory_paymentsCount(items.length),
            style: const TextStyle(
              fontSize: 12.5,
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: PaymentHistoryColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSection(_MonthGroup group) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    group.header,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: PaymentHistoryColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  group.paidTotal,
                  style: const TextStyle(
                    fontSize: 12,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                    color: PaymentHistoryColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: PaymentHistoryColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: PaymentHistoryColors.border),
            ),
            child: Column(
              children: List.generate(group.items.length, (i) {
                final item = group.items[i];
                return Column(
                  children: [
                    PaymentTransactionRow(
                      item: item,
                      onTap: () => _openQuickPreview(item),
                    ),
                    if (i < group.items.length - 1)
                      const Divider(
                        height: 1,
                        indent: 14,
                        endIndent: 14,
                        color: PaymentHistoryColors.divider,
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAllState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 140),
        Center(
          child: Column(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 46,
                color: PaymentHistoryColors.textSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.payHistory_noPaymentsYet,
                style: const TextStyle(
                  fontSize: 15,
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: PaymentHistoryColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyFilteredState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 130),
        Center(
          child: Column(
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 46,
                color: PaymentHistoryColors.textSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.payHistory_noPaymentsFound,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: PaymentHistoryColors.textDark,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _clearAllFilters,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PaymentHistoryColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: Text(
                  context.l10n.payHistory_clearFilters,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthGroup {
  final String header;
  final List<PaymentHistoryItem> items;
  final String paidTotal;

  const _MonthGroup({
    required this.header,
    required this.items,
    required this.paidTotal,
  });
}

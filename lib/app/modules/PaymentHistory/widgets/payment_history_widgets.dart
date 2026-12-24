import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fgtracker/app/modules/PaymentHistory/models/payment_history_item.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';

/// Filter state for Payment History (client-side only).
class PaymentFilterState {
  final Set<PaymentPlanType> selectedPlans; // empty = All plans
  final PaymentDatePreset? datePreset;
  final DateTime? customStart;
  final DateTime? customEnd;
  final PaymentStatus? status; // null = All

  const PaymentFilterState({
    this.selectedPlans = const {},
    this.datePreset,
    this.customStart,
    this.customEnd,
    this.status,
  });

  bool get hasActiveFilters =>
      selectedPlans.isNotEmpty || datePreset != null || status != null;

  int get activeFilterCount {
    int count = 0;
    if (selectedPlans.isNotEmpty) count++;
    if (datePreset != null) count++;
    if (status != null) count++;
    return count;
  }

  PaymentFilterState copyWith({
    Set<PaymentPlanType>? selectedPlans,
    PaymentDatePreset? datePreset,
    bool clearDatePreset = false,
    DateTime? customStart,
    DateTime? customEnd,
    bool clearCustomDates = false,
    PaymentStatus? status,
    bool clearStatus = false,
  }) {
    return PaymentFilterState(
      selectedPlans: selectedPlans ?? this.selectedPlans,
      datePreset: clearDatePreset ? null : (datePreset ?? this.datePreset),
      customStart:
          clearCustomDates ? null : (customStart ?? this.customStart),
      customEnd: clearCustomDates ? null : (customEnd ?? this.customEnd),
      status: clearStatus ? null : (status ?? this.status),
    );
  }

  List<PaymentHistoryItem> apply(
    List<PaymentHistoryItem> items, {
    String searchQuery = '',
    PaymentSortOption sort = PaymentSortOption.newestFirst,
  }) {
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final q = searchQuery.trim().toLowerCase();

    final filtered = items.where((item) {
      if (selectedPlans.isNotEmpty && !selectedPlans.contains(item.planType)) {
        return false;
      }
      if (status != null && item.status != status) {
        return false;
      }
      if (datePreset != null) {
        final d = item.date;
        if (d == null) return false;
        switch (datePreset!) {
          case PaymentDatePreset.last7Days:
            final start = DateTime(now.year, now.month, now.day)
                .subtract(const Duration(days: 6));
            if (d.isBefore(start) || d.isAfter(todayEnd)) return false;
            break;
          case PaymentDatePreset.last30Days:
            final start = DateTime(now.year, now.month, now.day)
                .subtract(const Duration(days: 29));
            if (d.isBefore(start) || d.isAfter(todayEnd)) return false;
            break;
          case PaymentDatePreset.last3Months:
            final start = DateTime(now.year, now.month - 3, now.day);
            if (d.isBefore(start) || d.isAfter(todayEnd)) return false;
            break;
          case PaymentDatePreset.thisYear:
            final start = DateTime(now.year, 1, 1);
            if (d.isBefore(start) || d.isAfter(todayEnd)) return false;
            break;
          case PaymentDatePreset.customRange:
            if (customStart != null) {
              final s = DateTime(
                  customStart!.year, customStart!.month, customStart!.day);
              if (d.isBefore(s)) return false;
            }
            if (customEnd != null) {
              final e = DateTime(
                  customEnd!.year, customEnd!.month, customEnd!.day, 23, 59, 59);
              if (d.isAfter(e)) return false;
            }
            break;
        }
      }
      if (q.isNotEmpty) {
        final matchesTitle = item.title.toLowerCase().contains(q);
        final matchesPlan = item.planType.label.toLowerCase().contains(q);
        final matchesAmount = item.formattedAmount.toLowerCase().contains(q);
        final matchesId = (item.paymentId ?? '').toLowerCase().contains(q);
        if (!matchesTitle && !matchesPlan && !matchesAmount && !matchesId) {
          return false;
        }
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (sort) {
        case PaymentSortOption.newestFirst:
          final da = a.date ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = b.date ?? DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        case PaymentSortOption.oldestFirst:
          final da = a.date ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = b.date ?? DateTime.fromMillisecondsSinceEpoch(0);
          return da.compareTo(db);
        case PaymentSortOption.amountHighToLow:
          return (b.amount ?? -1).compareTo(a.amount ?? -1);
        case PaymentSortOption.amountLowToHigh:
          return (a.amount ?? double.infinity)
              .compareTo(b.amount ?? double.infinity);
      }
    });

    return filtered;
  }

  String summaryLabel() {
    final parts = <String>[];
    if (selectedPlans.isNotEmpty) {
      parts.add(selectedPlans.map((p) => p.label).join(', '));
    } else {
      parts.add(appL10n.payHistory_allPlans);
    }
    if (datePreset == PaymentDatePreset.customRange &&
        customStart != null &&
        customEnd != null) {
      parts.add(_formatCompactRange(customStart!, customEnd!));
    } else if (datePreset != null) {
      parts.add(datePreset!.label);
    }
    if (status != null) {
      parts.add(status!.label);
    }
    return parts.join(' · ');
  }

  String customRangeChipLabel() {
    if (customStart != null && customEnd != null) {
      return _formatCompactRange(customStart!, customEnd!);
    }
    return appL10n.payHistory_dateCustomRange;
  }

  static String _formatCompactRange(DateTime start, DateTime end) {
    if (start.month == end.month && start.year == end.year) {
      return '${DateFormat('d').format(start)}–${DateFormat('d MMM').format(end)}';
    }
    return '${DateFormat('d MMM').format(start)}–${DateFormat('d MMM').format(end)}';
  }
}

/// 34x34 rounded-11 plan icon tile.
class PlanIconTile extends StatelessWidget {
  final PaymentPlanType planType;
  final double size;

  const PlanIconTile({
    super.key,
    required this.planType,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: planType.tileBg,
        borderRadius: BorderRadius.circular(11),
      ),
      alignment: Alignment.center,
      child: _buildGlyph(),
    );
  }

  Widget _buildGlyph() {
    switch (planType) {
      case PaymentPlanType.banner:
        return Text(
          'Ad',
          style: TextStyle(
            fontSize: size * 0.36,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: planType.tileFg,
          ),
        );
      case PaymentPlanType.attendance:
        return Icon(
          Icons.check_rounded,
          size: size * 0.5,
          color: planType.tileFg,
        );
      case PaymentPlanType.walkieTalkie:
        return Container(
          width: size * 0.32,
          height: size * 0.32,
          decoration: BoxDecoration(
            color: planType.tileFg,
            shape: BoxShape.circle,
          ),
        );
      case PaymentPlanType.safeZone:
        return Text(
          'Z',
          style: TextStyle(
            fontSize: size * 0.4,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: planType.tileFg,
          ),
        );
      case PaymentPlanType.safeRoute:
        return Text(
          'R',
          style: TextStyle(
            fontSize: size * 0.4,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: planType.tileFg,
          ),
        );
    }
  }
}

/// Single transaction row inside a month's white card.
class PaymentTransactionRow extends StatelessWidget {
  final PaymentHistoryItem item;
  final VoidCallback onTap;

  const PaymentTransactionRow({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFailed = item.status == PaymentStatus.failed;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            PlanIconTile(planType: item.planType),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: PaymentHistoryColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.rowSubtitle,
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
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.formattedAmount,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: isFailed
                        ? PaymentHistoryColors.failed
                        : PaymentHistoryColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.status.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                    color: item.status.color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating pill at bottom centre (dark when unfiltered, primary purple when filtered).
class PaymentFloatingPill extends StatelessWidget {
  final int activeFilterCount;
  final PaymentSortOption sortOption;
  final VoidCallback onFilterTap;
  final VoidCallback onSortTap;
  final VoidCallback onClearTap;
  final VoidCallback? onPdfTap;

  const PaymentFloatingPill({
    super.key,
    required this.activeFilterCount,
    required this.sortOption,
    required this.onFilterTap,
    required this.onSortTap,
    required this.onClearTap,
    this.onPdfTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFiltered = activeFilterCount > 0;
    final bgColor = isFiltered
        ? PaymentHistoryColors.primary
        : PaymentHistoryColors.textDark;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PillSegment(
            icon: Icons.menu_rounded,
            label: isFiltered
                ? context.l10n.payHistory_filterCount(activeFilterCount)
                : context.l10n.payHistory_filter,
            onTap: onFilterTap,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(22),
            ),
          ),
          Container(
            width: 1,
            height: 20,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          _PillSegment(
            icon: Icons.swap_vert_rounded,
            label: sortOption.pillLabel,
            onTap: onSortTap,
            borderRadius: (isFiltered || onPdfTap != null)
                ? BorderRadius.zero
                : const BorderRadius.horizontal(right: Radius.circular(22)),
          ),
          if (!isFiltered && onPdfTap != null) ...[
            Container(
              width: 1,
              height: 20,
              color: Colors.white.withValues(alpha: 0.2),
            ),
            _PillSegment(
              icon: Icons.download_rounded,
              label: context.l10n.payHistory_pdf,
              onTap: onPdfTap!,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(22),
              ),
            ),
          ],
          if (isFiltered) ...[
            Container(
              width: 1,
              height: 20,
              color: Colors.white.withValues(alpha: 0.2),
            ),
            _PillSegment(
              icon: Icons.close_rounded,
              label: context.l10n.payHistory_clear,
              onTap: onClearTap,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(22),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillSegment extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final BorderRadius borderRadius;

  const _PillSegment({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Primary gradient button matching the reference design.
class PaymentGradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  const PaymentGradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Container(
        height: 46,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              PaymentHistoryColors.buttonStart,
              PaymentHistoryColors.buttonEnd,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(23),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(23),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 17, color: Colors.white),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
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

/// Bottom sheet wrapper with rounded top 22 and grab handle.
class PaymentSheetShell extends StatelessWidget {
  final Widget child;

  const PaymentSheetShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9D5E6),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Screen 2 + Screen 3: Filter bottom sheet with inline Custom range step.
class PaymentFilterSheet extends StatefulWidget {
  final PaymentFilterState initialFilter;
  final List<PaymentHistoryItem> allItems;
  final String searchQuery;
  final PaymentSortOption sortOption;
  final ValueChanged<PaymentFilterState> onApply;

  const PaymentFilterSheet({
    super.key,
    required this.initialFilter,
    required this.allItems,
    required this.searchQuery,
    required this.sortOption,
    required this.onApply,
  });

  @override
  State<PaymentFilterSheet> createState() => _PaymentFilterSheetState();
}

class _PaymentFilterSheetState extends State<PaymentFilterSheet> {
  late PaymentFilterState _draft;
  bool _inCustomRangeStep = false;

  late DateTime _calendarMonth;
  DateTime? _tempStart;
  DateTime? _tempEnd;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
    final now = DateTime.now();
    _calendarMonth = DateTime(now.year, now.month);
    _tempStart = _draft.customStart;
    _tempEnd = _draft.customEnd;
  }

  int get _matchingCount => _draft
      .apply(
        widget.allItems,
        searchQuery: widget.searchQuery,
        sort: widget.sortOption,
      )
      .length;

  @override
  Widget build(BuildContext context) {
    return PaymentSheetShell(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _inCustomRangeStep
            ? _buildCustomRangeStep(context)
            : _buildFilterStep(context),
      ),
    );
  }

  Widget _buildFilterStep(BuildContext context) {
    final n = _matchingCount;
    return SingleChildScrollView(
      key: const ValueKey('filter_step'),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                context.l10n.payHistory_filter,
                style: const TextStyle(
                  fontSize: 17,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: PaymentHistoryColors.textDark,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  setState(() {
                    _draft = const PaymentFilterState();
                    _tempStart = null;
                    _tempEnd = null;
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: PaymentHistoryColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                child: Text(
                  context.l10n.payHistory_clearAll,
                  style: const TextStyle(
                    fontSize: 13,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _FilterSectionTitle(context.l10n.payHistory_sectionPlan),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChipItem(
                label: context.l10n.payHistory_allPlans,
                selected: _draft.selectedPlans.isEmpty,
                onTap: () {
                  setState(() {
                    _draft = _draft.copyWith(selectedPlans: const {});
                  });
                },
              ),
              ...PaymentPlanType.values.map((plan) {
                final selected = _draft.selectedPlans.contains(plan);
                return _FilterChipItem(
                  label: plan.label,
                  dotColor: plan.tileFg,
                  selected: selected,
                  onTap: () {
                    final next = Set<PaymentPlanType>.from(_draft.selectedPlans);
                    if (selected) {
                      next.remove(plan);
                    } else {
                      next.add(plan);
                    }
                    setState(() {
                      _draft = _draft.copyWith(selectedPlans: next);
                    });
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: 16),
          _FilterSectionTitle(context.l10n.payHistory_sectionDate),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PaymentDatePreset.values.map((preset) {
              final selected = _draft.datePreset == preset;
              final label = preset == PaymentDatePreset.customRange
                  ? _draft.customRangeChipLabel()
                  : preset.label;
              return _FilterChipItem(
                label: label,
                selected: selected,
                onTap: () {
                  if (preset == PaymentDatePreset.customRange) {
                    setState(() {
                      _tempStart = _draft.customStart;
                      _tempEnd = _draft.customEnd;
                      _inCustomRangeStep = true;
                    });
                  } else {
                    setState(() {
                      if (selected) {
                        _draft = _draft.copyWith(
                          clearDatePreset: true,
                          clearCustomDates: true,
                        );
                      } else {
                        _draft = _draft.copyWith(
                          datePreset: preset,
                          clearCustomDates: true,
                        );
                      }
                    });
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          _FilterSectionTitle(context.l10n.payHistory_sectionStatus),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChipItem(
                label: context.l10n.payHistory_statusAll,
                selected: _draft.status == null,
                onTap: () {
                  setState(() {
                    _draft = _draft.copyWith(clearStatus: true);
                  });
                },
              ),
              ...[
                PaymentStatus.paid,
                PaymentStatus.failed,
                PaymentStatus.refunded,
              ].map((s) {
                final selected = _draft.status == s;
                return _FilterChipItem(
                  label: s.label,
                  selected: selected,
                  onTap: () {
                    setState(() {
                      _draft = selected
                          ? _draft.copyWith(clearStatus: true)
                          : _draft.copyWith(status: s);
                    });
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: 20),
          PaymentGradientButton(
            label: context.l10n.payHistory_showPaymentsCount(n),
            onPressed: () {
              widget.onApply(_draft);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCustomRangeStep(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final canGoNext = _calendarMonth.year < now.year ||
        (_calendarMonth.year == now.year && _calendarMonth.month < now.month);

    return SingleChildScrollView(
      key: const ValueKey('custom_range_step'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => _inCustomRangeStep = false),
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: PaymentHistoryColors.textDark,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
              const SizedBox(width: 4),
              Text(
                context.l10n.payHistory_dateCustomRange,
                style: const TextStyle(
                  fontSize: 17,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: PaymentHistoryColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DateRangeBox(
                  label: context.l10n.payHistory_from,
                  date: _tempStart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateRangeBox(
                  label: context.l10n.payHistory_to,
                  date: _tempEnd,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _calendarMonth = DateTime(
                      _calendarMonth.year,
                      _calendarMonth.month - 1,
                    );
                  });
                },
                icon: const Icon(Icons.chevron_left_rounded, size: 22),
              ),
              Text(
                DateFormat('MMMM yyyy').format(_calendarMonth),
                style: const TextStyle(
                  fontSize: 14,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: PaymentHistoryColors.textDark,
                ),
              ),
              IconButton(
                onPressed: canGoNext
                    ? () {
                        setState(() {
                          _calendarMonth = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month + 1,
                          );
                        });
                      }
                    : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _WeekdayHeader(context.l10n.payHistory_weekdayMon),
              _WeekdayHeader(context.l10n.payHistory_weekdayTue),
              _WeekdayHeader(context.l10n.payHistory_weekdayWed),
              _WeekdayHeader(context.l10n.payHistory_weekdayThu),
              _WeekdayHeader(context.l10n.payHistory_weekdayFri),
              _WeekdayHeader(context.l10n.payHistory_weekdaySat),
              _WeekdayHeader(context.l10n.payHistory_weekdaySun),
            ],
          ),
          const SizedBox(height: 6),
          _buildCalendarGrid(today),
          const SizedBox(height: 16),
          PaymentGradientButton(
            label: context.l10n.payHistory_applyRange,
            onPressed: (_tempStart != null && _tempEnd != null)
                ? () {
                    setState(() {
                      _draft = _draft.copyWith(
                        datePreset: PaymentDatePreset.customRange,
                        customStart: _tempStart,
                        customEnd: _tempEnd,
                      );
                      _inCustomRangeStep = false;
                    });
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid(DateTime today) {
    final firstDay = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1; // Monday = 1 -> 0 leading
    final totalCells = leadingEmpty + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Column(
      children: List.generate(rows, (row) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final dayNum = cellIndex - leadingEmpty + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const Expanded(child: SizedBox(height: 36));
              }
              final date =
                  DateTime(_calendarMonth.year, _calendarMonth.month, dayNum);
              final isFuture = date.isAfter(today);
              final isStart =
                  _tempStart != null && _isSameDay(date, _tempStart!);
              final isEnd = _tempEnd != null && _isSameDay(date, _tempEnd!);
              final inRange = _tempStart != null &&
                  _tempEnd != null &&
                  date.isAfter(_tempStart!) &&
                  date.isBefore(_tempEnd!);

              return Expanded(
                child: GestureDetector(
                  onTap: isFuture ? null : () => _onDayTapped(date),
                  child: Container(
                    height: 36,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: (isStart || isEnd)
                          ? PaymentHistoryColors.primary
                          : inRange
                              ? PaymentHistoryColors.calendarRangeBg
                              : Colors.transparent,
                      shape: (isStart || isEnd)
                          ? BoxShape.circle
                          : BoxShape.rectangle,
                      borderRadius: (isStart || isEnd)
                          ? null
                          : BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: (isStart || isEnd)
                            ? FontFamily.interBold
                            : FontFamily.interMedium,
                        fontWeight: (isStart || isEnd)
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: (isStart || isEnd)
                            ? Colors.white
                            : isFuture
                                ? const Color(0xFFC5C2D4)
                                : inRange
                                    ? PaymentHistoryColors.primary
                                    : PaymentHistoryColors.textDark,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  void _onDayTapped(DateTime date) {
    setState(() {
      if (_tempStart == null || (_tempStart != null && _tempEnd != null)) {
        _tempStart = date;
        _tempEnd = null;
      } else {
        if (date.isBefore(_tempStart!)) {
          _tempEnd = _tempStart;
          _tempStart = date;
        } else {
          _tempEnd = date;
        }
      }
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _FilterSectionTitle extends StatelessWidget {
  final String text;
  const _FilterSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontFamily: FontFamily.interSemiBold,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: PaymentHistoryColors.textSecondary,
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final Color? dotColor;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    this.dotColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? PaymentHistoryColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? PaymentHistoryColors.primary
                : PaymentHistoryColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontFamily: FontFamily.interMedium,
                fontWeight: FontWeight.w500,
                color:
                    selected ? Colors.white : PaymentHistoryColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateRangeBox extends StatelessWidget {
  final String label;
  final DateTime? date;

  const _DateRangeBox({required this.label, this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: PaymentHistoryColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PaymentHistoryColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: PaymentHistoryColors.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            date != null
                ? DateFormat('dd MMM yyyy').format(date!)
                : context.l10n.payHistory_selectDate,
            style: TextStyle(
              fontSize: 13,
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: date != null
                  ? PaymentHistoryColors.textDark
                  : PaymentHistoryColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  final String label;
  const _WeekdayHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
            color: PaymentHistoryColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Screen 5: Sort bottom sheet.
class PaymentSortSheet extends StatefulWidget {
  final PaymentSortOption currentSort;
  final ValueChanged<PaymentSortOption> onApply;

  const PaymentSortSheet({
    super.key,
    required this.currentSort,
    required this.onApply,
  });

  @override
  State<PaymentSortSheet> createState() => _PaymentSortSheetState();
}

class _PaymentSortSheetState extends State<PaymentSortSheet> {
  late PaymentSortOption _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentSort;
  }

  @override
  Widget build(BuildContext context) {
    return PaymentSheetShell(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.payHistory_sortBy,
              style: const TextStyle(
                fontSize: 17,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: PaymentHistoryColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
            ...List.generate(PaymentSortOption.values.length, (i) {
              final opt = PaymentSortOption.values[i];
              final selected = opt == _selected;
              return Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => _selected = opt),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              opt.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: selected
                                    ? FontFamily.interSemiBold
                                    : FontFamily.interRegular,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: selected
                                    ? PaymentHistoryColors.primary
                                    : PaymentHistoryColors.textDark,
                              ),
                            ),
                          ),
                          if (selected)
                            const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: PaymentHistoryColors.primary,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (i < PaymentSortOption.values.length - 1)
                    const Divider(
                        height: 1, color: PaymentHistoryColors.divider),
                ],
              );
            }),
            const SizedBox(height: 14),
            PaymentGradientButton(
              label: context.l10n.common_done,
              onPressed: () {
                widget.onApply(_selected);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Screen 6: Quick preview bottom sheet on row tap.
class PaymentQuickPreviewSheet extends StatelessWidget {
  final PaymentHistoryItem item;
  final VoidCallback onFullDetails;
  final VoidCallback onContactSupport;
  final VoidCallback? onInvoiceTap;

  const PaymentQuickPreviewSheet({
    super.key,
    required this.item,
    required this.onFullDetails,
    required this.onContactSupport,
    this.onInvoiceTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFailed = item.status == PaymentStatus.failed;
    return PaymentSheetShell(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlanIconTile(planType: item.planType, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontFamily: FontFamily.interBold,
                          fontWeight: FontWeight.w700,
                          color: PaymentHistoryColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        PaymentHistoryItem.formatDateTime(item.date),
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: FontFamily.interRegular,
                          color: PaymentHistoryColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.formattedAmount,
                      style: TextStyle(
                        fontSize: 15,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: isFailed
                            ? PaymentHistoryColors.failed
                            : PaymentHistoryColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: item.status.bgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.status.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                          color: item.status.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: PaymentHistoryColors.background.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PaymentHistoryColors.border),
              ),
              child: Column(
                children: item.previewFields.take(4).map((f) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Text(
                          f.label,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontFamily: FontFamily.interRegular,
                            color: PaymentHistoryColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            f.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12.5,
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
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            if (isFailed)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onContactSupport();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PaymentHistoryColors.primary,
                        side: const BorderSide(
                            color: PaymentHistoryColors.border),
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      child: Text(
                        context.l10n.payHistory_contactSupport,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PaymentGradientButton(
                      label: context.l10n.payHistory_fullDetails,
                      onPressed: () {
                        Navigator.pop(context);
                        onFullDetails();
                      },
                    ),
                  ),
                ],
              )
            else if (onInvoiceTap != null)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        onInvoiceTap!();
                      },
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: Text(
                        context.l10n.payHistory_invoice,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PaymentHistoryColors.primary,
                        side: const BorderSide(
                            color: PaymentHistoryColors.border),
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PaymentGradientButton(
                      label: context.l10n.payHistory_fullDetails,
                      onPressed: () {
                        Navigator.pop(context);
                        onFullDetails();
                      },
                    ),
                  ),
                ],
              )
            else
              PaymentGradientButton(
                label: context.l10n.payHistory_fullDetails,
                onPressed: () {
                  Navigator.pop(context);
                  onFullDetails();
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Screen 8: PDF export bottom sheet.
class PaymentPdfExportSheet extends StatefulWidget {
  final Future<void> Function(String type) onDownload;

  const PaymentPdfExportSheet({
    super.key,
    required this.onDownload,
  });

  @override
  State<PaymentPdfExportSheet> createState() => _PaymentPdfExportSheetState();
}

class _PaymentPdfExportSheetState extends State<PaymentPdfExportSheet> {
  String _selectedType = 'statement';
  bool _isDownloading = false;

  Future<void> _handleDownload() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    try {
      await widget.onDownload(_selectedType);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PaymentSheetShell(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.payHistory_downloadPdf,
              style: const TextStyle(
                fontSize: 17,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: PaymentHistoryColors.textDark,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              context.l10n.payHistory_usesCurrentFilter,
              style: const TextStyle(
                fontSize: 12,
                fontFamily: FontFamily.interRegular,
                color: PaymentHistoryColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            _buildOption(
              type: 'statement',
              title: context.l10n.payHistory_pdfStatementTitle,
              subtitle: context.l10n.payHistory_pdfStatementSubtitle,
            ),
            const Divider(height: 1, color: PaymentHistoryColors.divider),
            _buildOption(
              type: 'invoices',
              title: context.l10n.payHistory_pdfInvoicesTitle,
              subtitle: context.l10n.payHistory_pdfInvoicesSubtitle,
            ),
            const SizedBox(height: 16),
            PaymentGradientButton(
              label: _isDownloading
                  ? context.l10n.payHistory_generatingPdf
                  : context.l10n.payHistory_download,
              icon: _isDownloading ? null : Icons.download_rounded,
              onPressed: _isDownloading ? null : _handleDownload,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption({
    required String type,
    required String title,
    required String subtitle,
  }) {
    final selected = _selectedType == type;
    return InkWell(
      onTap: _isDownloading ? null : () => setState(() => _selectedType = type),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontFamily: selected
                          ? FontFamily.interSemiBold
                          : FontFamily.interMedium,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? PaymentHistoryColors.primary
                          : PaymentHistoryColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: FontFamily.interRegular,
                      color: PaymentHistoryColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: PaymentHistoryColors.primary,
              ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton loading placeholder for Screen 1.
class PaymentHistorySkeleton extends StatelessWidget {
  const PaymentHistorySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      children: [
        _skeletonHeader(),
        const SizedBox(height: 8),
        _skeletonCard(4),
        const SizedBox(height: 18),
        _skeletonHeader(),
        const SizedBox(height: 8),
        _skeletonCard(2),
      ],
    );
  }

  Widget _skeletonHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 110,
          height: 12,
          decoration: BoxDecoration(
            color: const Color(0xFFE6E2F2),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        Container(
          width: 60,
          height: 12,
          decoration: BoxDecoration(
            color: const Color(0xFFE6E2F2),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ],
    );
  }

  Widget _skeletonCard(int count) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PaymentHistoryColors.border),
      ),
      child: Column(
        children: List.generate(count, (i) {
          return Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9F8),
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 150,
                            height: 13,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9F8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 100,
                            height: 10,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F0FA),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 13,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9F8),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
              if (i < count - 1)
                const Divider(
                    height: 1, indent: 14, endIndent: 14, color: PaymentHistoryColors.divider),
            ],
          );
        }),
      ),
    );
  }
}

/// Dashed divider used in Screen 7 receipt card.
class DashedDivider extends StatelessWidget {
  final Color color;
  const DashedDivider({super.key, this.color = PaymentHistoryColors.border});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 5.0;
        const dashSpace = 4.0;
        final count = (constraints.maxWidth / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => SizedBox(
              width: dashWidth,
              height: 1,
              child: DecoratedBox(decoration: BoxDecoration(color: color)),
            ),
          ),
        );
      },
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fgtracker/app/modules/safe-kids/controller/usage_history_controller.dart';
import 'package:fgtracker/app/modules/safe-kids/services/usage_local_services.dart';
import 'package:fgtracker/app/modules/safe-kids/widgets/parent_dashboard_widgets.dart';

const int _visibleApps = 5;
const int _visibleTimeline = 5;

class KsUsageHistoryTab extends StatelessWidget {
  const KsUsageHistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<UsageHistoryController>()
        ? Get.find<UsageHistoryController>()
        : Get.put(UsageHistoryController());

    return Material(
      type: MaterialType.transparency,
      child: Obx(() {
        if (c.permissionNeeded.value) return _PermissionGate(controller: c);

        final weekly = c.isWeekly.value;
        final day = c.dayReport.value;
        final week = c.weekReport.value;
        final loading = c.loading.value;
        final error = c.responseError.value;

        final Widget body;
        if (weekly ? week == null : day == null) {
          body = (!loading && error.isNotEmpty)
              ? _MessageBox(
                  title: "Couldn't load usage data",
                  message: error,
                  onRetry: c.checkAndLoad,
                )
              : const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: KsColors.primary),
                  ),
                );
        } else if (weekly) {
          body = _WeeklyUsage(report: week!);
        } else {
          body = _DailyUsage(report: day!);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              _RangeToggle(controller: c, isWeekly: weekly),
              const SizedBox(height: 14),
              _DateStepper(controller: c),
              const SizedBox(height: 14),
              body,
            ],
          ),
        );
      }),
    );
  }
}

class _RangeToggle extends StatelessWidget {
  final UsageHistoryController controller;
  final bool isWeekly;

  const _RangeToggle({required this.controller, required this.isWeekly});

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? KsColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : KsColors.body,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEBF3),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          _tab('Daily', !isWeekly, controller.setDaily),
          _tab('Weekly', isWeekly, controller.setWeekly),
        ],
      ),
    );
  }
}

class _DateStepper extends StatelessWidget {
  final UsageHistoryController controller;

  const _DateStepper({required this.controller});

  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData icon, VoidCallback onTap) => KsCircleButton(
          icon: icon,
          size: 30,
          background: KsColors.fieldBg,
          borderColor: Colors.transparent,
          onTap: onTap,
        );

    return KsCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      radius: 14,
      child: Row(
        children: [
          arrow(Icons.chevron_left_rounded, controller.prevDay),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.calendar_month_rounded,
                    size: 15, color: KsColors.body),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    controller.dateLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: KsColors.dark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          arrow(Icons.chevron_right_rounded, controller.nextDay),
        ],
      ),
    );
  }
}

class _DailyUsage extends StatelessWidget {
  final UsageDayReport report;

  const _DailyUsage({required this.report});

  @override
  Widget build(BuildContext context) {
    if (!report.hasData) {
      return const _MessageBox(
        title: 'No usage data',
        message: 'Is din ka usage record available nahi hai.',
      );
    }

    return Column(
      children: [
        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Total Screen Time: ${_fmtDuration(report.totalMs)}',
                    style: const TextStyle(
                      color: KsColors.dark,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if ((report.vsYesterdayPercent ?? 0) != 0)
                    _trendPill(report.vsYesterdayPercent!, 'yesterday'),
                ],
              ),
              const SizedBox(height: 14),
              _StackedBar(categories: report.categories),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 10,
                children: [
                  for (final c in report.categories) _LegendItem(entry: c),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KsSectionHeader(
                icon: Icons.grid_view_rounded,
                title: 'App Usage Breakdowns',
                fontSize: 14,
              ),
              const SizedBox(height: 8),
              _ExpandableList(
                limit: _visibleApps,
                children: [for (final a in report.apps) _AppRow(app: a)],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KsSectionHeader(
                icon: Icons.schedule_rounded,
                title: 'Activity Timeline',
                fontSize: 14,
              ),
              const SizedBox(height: 14),
              _ExpandableList(
                limit: _visibleTimeline,
                children: [
                  for (final t in report.timeline) _TimelineItem(entry: t),
                ],
              ),
              const _Notice(),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeeklyUsage extends StatelessWidget {
  final UsageWeekReport report;

  const _WeeklyUsage({required this.report});

  @override
  Widget build(BuildContext context) {
    if (!report.hasData) {
      return const _MessageBox(
        title: 'No usage data',
        message: 'Is hafte ka usage record available nahi hai.',
      );
    }

    return Column(
      children: [
        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Weekly Average: ${_fmtDuration(report.avgMsPerDay)} / day',
                    style: const TextStyle(
                      color: KsColors.dark,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if ((report.vsLastWeekPercent ?? 0) != 0)
                    _trendPill(report.vsLastWeekPercent!, 'last week'),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Total: ${_fmtDuration(report.totalMs)}',
                style: const TextStyle(color: KsColors.muted, fontSize: 10.5),
              ),
              const SizedBox(height: 18),
              _WeeklyChart(days: report.days),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KsSectionHeader(
                icon: Icons.pie_chart_outline_rounded,
                title: 'Weekly Category Breakdown',
                fontSize: 14,
              ),
              const SizedBox(height: 8),
              for (final c in report.categories)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${c.label}: ${_fmtDuration(c.timeMs)} (${c.percent.round()}%)',
                        style: const TextStyle(
                          color: KsColors.body,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _Progress(percent: c.percent, color: _colorFor(c.key)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KsSectionHeader(
                icon: Icons.apps_rounded,
                title: 'Most Used Apps (This Week)',
                fontSize: 14,
              ),
              const SizedBox(height: 8),
              for (final a in report.topApps) _AppRow(app: a),
              const _Notice(),
            ],
          ),
        ),
      ],
    );
  }
}

class _StackedBar extends StatelessWidget {
  final List<UsageCategoryEntry> categories;

  const _StackedBar({required this.categories});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 18,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final c in categories)
              Expanded(
                flex: math.max(1, c.percent.round()),
                child: Container(
                  color: _colorFor(c.key),
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(right: 1),
                  child: c.percent >= 10
                      ? Text(
                          '${c.percent.round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final UsageCategoryEntry entry;

  const _LegendItem({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 7,
              width: 7,
              decoration: BoxDecoration(
                color: _colorFor(entry.key),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              entry.label,
              style: const TextStyle(color: KsColors.body, fontSize: 10.5),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Text(
            _fmtDuration(entry.timeMs),
            style: const TextStyle(
              color: KsColors.dark,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _AppRow extends StatelessWidget {
  final UsageAppEntry app;

  const _AppRow({required this.app});

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(app.categoryKey);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: app.icon != null
                ? Image.memory(app.icon!,
                    width: 28, height: 28, gaplessPlayback: true)
                : Container(
                    width: 28,
                    height: 28,
                    color: color.withOpacity(0.12),
                    child: Icon(Icons.apps_rounded, size: 15, color: color),
                  ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: KsColors.dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    app.categoryLabel,
                    style: TextStyle(color: color, fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${_fmtDuration(app.timeMs)} (${app.percent.round()}%)',
                  maxLines: 1,
                  style: const TextStyle(
                    color: KsColors.body,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                _Progress(percent: app.percent, color: KsColors.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final double percent;
  final Color color;

  const _Progress({required this.percent, required this.color});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: (percent / 100).clamp(0.0, 1.0),
        minHeight: 4,
        backgroundColor: KsColors.fieldBg,
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

class _ExpandableList extends StatefulWidget {
  final List<Widget> children;
  final int limit;

  const _ExpandableList({required this.children, required this.limit});

  @override
  State<_ExpandableList> createState() => _ExpandableListState();
}

class _ExpandableListState extends State<_ExpandableList> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final all = widget.children;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ..._open ? all : all.take(widget.limit),
        if (all.length > widget.limit)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _open = !_open),
              child: Text(
                _open ? 'Show less' : 'View all (${all.length})',
                style: const TextStyle(
                  color: KsColors.primary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final UsageTimelineEntry entry;

  const _TimelineItem({required this.entry});

  @override
  Widget build(BuildContext context) {
    final ms = entry.durationMs;
    final text =
        ms == null ? entry.label : '${entry.label} (${ms ~/ 60000} min)';

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4),
            height: 7,
            width: 7,
            decoration: const BoxDecoration(
              color: KsColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${_fmtTime(entry.time)} — $text',
              style: const TextStyle(color: KsColors.dark, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 10),
      child: KsNoticeStrip(
        fontSize: 9,
        text: 'Platform Notice: App activity reported via platform '
            'supported APIs (Android Usage Access). Older history '
            'device par limited hoti hai.',
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  final List<UsageDayBucket> days;

  const _WeeklyChart({required this.days});

  static const int _limitMs = 180 * 60000;
  static const double _height = 110;

  @override
  Widget build(BuildContext context) {
    final maxMs = days.fold<int>(_limitMs, (m, d) => math.max(m, d.totalMs));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'Dashed line: Daily Limit Target (3h)',
          style: TextStyle(color: KsColors.faint, fontSize: 9),
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in days)
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          d.totalMs > 0 ? _fmtDuration(d.totalMs) : '',
                          maxLines: 1,
                          style: const TextStyle(
                              color: KsColors.dark, fontSize: 8.5),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 22,
                          height: d.totalMs / maxMs * _height,
                          decoration: BoxDecoration(
                            color: d.isToday
                                ? KsColors.primaryDeep
                                : KsColors.primary,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: _limitMs / maxMs * _height,
              child: const SizedBox(
                height: 1,
                child: CustomPaint(painter: _DashedLinePainter()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            for (final d in days)
              Expanded(
                child: Text(
                  d.isToday ? '${d.dayLabel}\n(Today)' : d.dayLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: d.isToday ? KsColors.dark : KsColors.muted,
                    fontSize: 9.5,
                    fontWeight: d.isToday ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB9B4CC)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PermissionGate extends StatelessWidget {
  final UsageHistoryController controller;

  const _PermissionGate({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _MessageBox(
          title: 'Usage Access Required',
          message: 'Screen-time reports dikhane ke liye Usage Access '
              'permission chahiye. Settings me FG Tracker ko allow karein, '
              'phir wapas aayein.',
        ),
        ElevatedButton.icon(
          onPressed: controller.openUsageSettings,
          icon: const Icon(Icons.settings_rounded, size: 17),
          label: const Text('Grant Usage Access'),
          style: ElevatedButton.styleFrom(
            backgroundColor: KsColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),
        TextButton(
          onPressed: controller.checkAndLoad,
          child: const Text("I've granted — Check again"),
        ),
      ],
    );
  }
}

class _MessageBox extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const _MessageBox({
    required this.title,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: KsColors.dark,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: KsColors.muted, fontSize: 11),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Try Again')),
        ],
      ),
    );
  }
}

Widget _trendPill(int percent, String than) {
  final lower = percent < 0;
  return KsPill(
    text: '${percent.abs()}% ${lower ? 'lower' : 'higher'} than $than',
    color: lower ? KsColors.green : KsColors.amber,
    background: lower ? KsColors.greenSoft : KsColors.amberSoft,
    icon: lower ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
    fontSize: 9,
  );
}

String _fmtDuration(int ms) {
  final h = ms ~/ 3600000;
  final m = (ms % 3600000) ~/ 60000;
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m';
  return '${ms ~/ 1000}s';
}

String _fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '${h.toString().padLeft(2, '0')}:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
}

Color _colorFor(String key) =>
    UsageLocalService.categoryColors[key] ?? KsColors.primary;

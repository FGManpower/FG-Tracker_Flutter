import 'dart:math' as math;
import 'package:fgtracker/app/modules/safe-kids/controller/parent_dashboard_controller.dart';
import 'package:fgtracker/app/modules/safe-kids/widgets/parent_dashboard_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class KsUsageHistoryTab extends StatelessWidget {
  const KsUsageHistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ParentDashboardController>();

    return Obx(() {
      final isWeekly = controller.usageRange.value == 1;

      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: KsColors.border),
            ),
            child: Row(
              children: [
                _RangeTab(
                  label: 'Daily',
                  selected: !isWeekly,
                  onTap: () => controller.changeUsageRange(0),
                ),
                _RangeTab(
                  label: 'Weekly',
                  selected: isWeekly,
                  onTap: () => controller.changeUsageRange(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (isWeekly) const _WeeklyUsage() else const _DailyUsage(),
        ],
      );
    });
  }
}

class _RangeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RangeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? KsColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : KsColors.body,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════ DAILY VIEW
class _DailyUsage extends StatelessWidget {
  const _DailyUsage();

  static const List<_AppUsage> _apps = [
    _AppUsage('WhatsApp', 'Chatting & Groups', '45m', '33%', 0.33,
        Color(0xFF25D366), Icons.chat_bubble_rounded),
    _AppUsage('Google Classroom', 'Education', '40m', '30%', 0.30,
        Color(0xFF1F8A4C), Icons.school_rounded),
    _AppUsage('YouTube Kids', 'Entertainment', '20m', '15%', 0.15,
        Color(0xFFE0423B), Icons.play_arrow_rounded),
    _AppUsage('Duolingo', 'Language Learning', '18m', '13%', 0.13,
        Color(0xFF58CC02), Icons.translate_rounded),
    _AppUsage('FG-Tracker', 'Safety / GPS', '12m', '9%', 0.09,
        KsColors.primary, Icons.location_on_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ─────────────────────────────────────────── date stepper
        KsCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          radius: 14,
          child: Row(
            children: [
              KsCircleButton(
                icon: Icons.chevron_left_rounded,
                size: 28,
                background: KsColors.fieldBg,
                borderColor: Colors.transparent,
                onTap: () {}, // TODO: previous day
              ),
              const Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_month_rounded,
                        size: 14, color: KsColors.body),
                    SizedBox(width: 7),
                    Text(
                      'Today, 10 Dec 2026',
                      style: TextStyle(
                        color: KsColors.dark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              KsCircleButton(
                icon: Icons.chevron_right_rounded,
                size: 28,
                background: KsColors.fieldBg,
                borderColor: Colors.transparent,
                onTap: () {}, // TODO: next day
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ─────────────────────────────── total screen time + stack
        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Flexible(
                    child: Text(
                      'Total Screen Time: 2h 15m',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: KsColors.dark,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  KsPill(
                    text: '18% lower than yesterday',
                    color: KsColors.green,
                    background: KsColors.greenSoft,
                    icon: Icons.arrow_downward_rounded,
                    fontSize: 8,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 52% / 33% / 15% stacked bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Row(
                  children: [
                    _seg(52, KsColors.violet),
                    _seg(33, KsColors.indigo),
                    _seg(15, KsColors.amber),
                  ],
                ),
              ),
              const SizedBox(height: 13),

              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _LegendItem(
                      dot: KsColors.violet,
                      title: 'Study & Education',
                      value: '1h 10m',
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: _LegendItem(
                      dot: KsColors.indigo,
                      title: 'Chat & Calls',
                      value: '45m',
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: _LegendItem(
                      dot: KsColors.amber,
                      title: 'Entertainment',
                      value: '20m',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ─────────────────────────────────────── app usage breakdowns
        KsCard(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KsSectionHeader(
                icon: Icons.grid_view_rounded,
                title: 'App Usage Breakdowns',
                fontSize: 14,
              ),
              const SizedBox(height: 8),
              ..._apps.map((a) => _AppUsageRow(app: a)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        KsCard(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KsSectionHeader(
                icon: Icons.schedule_rounded,
                title: 'Activity Timeline',
                fontSize: 14,
              ),
              const SizedBox(height: 14),
              const _TimelineItem('08:30 AM', 'Device Active (Started School)'),
              const _TimelineItem('09:15 AM', 'Google Classroom (40 min)'),
              const _TimelineItem('12:10 PM', 'WhatsApp (15 min)'),
              const _TimelineItem('01:45 PM', 'Safe Zone: Reached Home'),
              const _TimelineItem('03:30 PM', 'Duolingo (18 min)', isLast: true),
              const SizedBox(height: 6),
              const Divider(height: 1, color: KsColors.border),
              const SizedBox(height: 9),
              const KsNoticeStrip(
                fontSize: 9,
                text: 'Platform Notice: App activity reported via platform '
                    'supported APIs (Android Usage Access / iOS '
                    'FamilyControls). History stored for 7 days.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _seg(int flex, Color color) {
    return Expanded(
      flex: flex,
      child: Container(height: 9, color: color),
    );
  }
}

class _WeeklyUsage extends StatelessWidget {
  const _WeeklyUsage();

  static const List<_DayBar> _days = [
    _DayBar('Fri', 130, '2h 10m'),
    _DayBar('Sat', 195, '3h 15m'),
    _DayBar('Sun', 220, '3h 40m'),
    _DayBar('Mon', 125, '2h 05m'),
    _DayBar('Tue', 110, '1h 50m'),
    _DayBar('Wed', 122, '2h 02m'),
    _DayBar('Thu\n(Today)', 135, '2h 15m', today: true),
  ];

  static const int _limitMinutes = 180;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        KsCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          radius: 14,
          child: Row(
            children: [
              KsCircleButton(
                icon: Icons.chevron_left_rounded,
                size: 28,
                background: KsColors.fieldBg,
                borderColor: Colors.transparent,
                onTap: () {}, // TODO: previous week
              ),
              const Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_month_rounded,
                        size: 14, color: KsColors.body),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'This Week (04 – 10 Dec 2026)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: KsColors.dark,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              KsCircleButton(
                icon: Icons.chevron_right_rounded,
                size: 28,
                background: KsColors.fieldBg,
                borderColor: Colors.transparent,
                onTap: () {}, // TODO: next week
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        KsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Flexible(
                    child: Text(
                      'Weekly Average: 2h 28m / day',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: KsColors.dark,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  KsPill(
                    text: '6% higher than last week',
                    color: KsColors.amber,
                    background: KsColors.amberSoft,
                    icon: Icons.arrow_upward_rounded,
                    fontSize: 8,
                  ),
                ],
              ),
              const SizedBox(height: 3),
              const Text(
                'Total: 17h 16m',
                maxLines: 1,
                style: TextStyle(
                  color: KsColors.muted,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 18),
              _WeeklyChart(days: _days, limitMinutes: _limitMinutes),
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
              const SizedBox(height: 16),
              const _CategoryBar(
                color: KsColors.violet,
                label: 'Study & Education — 8h 45m',
                percent: '51%',
                progress: 0.51,
              ),
              const _CategoryBar(
                color: KsColors.indigo,
                label: 'Chat & Communication — 5h 20m',
                percent: '31%',
                progress: 0.31,
              ),
              const _CategoryBar(
                color: KsColors.amber,
                label: 'Entertainment & Video — 3h 11m',
                percent: '18%',
                progress: 0.18,
                isLast: true,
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
              const SizedBox(height: 14),
              const _MostUsedRow(Icons.school_rounded, Color(0xFF1F8A4C),
                  'Google Classroom', '5h 30m'),
              const _MostUsedRow(Icons.chat_bubble_rounded, Color(0xFF25D366),
                  'WhatsApp', '4h 15m'),
              const _MostUsedRow(Icons.play_arrow_rounded, Color(0xFFE0423B),
                  'YouTube Kids', '2h 45m'),
              const _MostUsedRow(Icons.translate_rounded, Color(0xFF58CC02),
                  'Duolingo', '2h 12m'),
              const _MostUsedRow(Icons.location_on_rounded, KsColors.primary,
                  'FG-Tracker', '1h 14m',
                  isLast: true),
              const SizedBox(height: 12),
              const Divider(height: 1, color: KsColors.border),
              const SizedBox(height: 9),
              const KsNoticeStrip(
                fontSize: 9,
                text: 'Platform Notice: App activity reported via platform '
                    'supported APIs (Android Usage Access / iOS '
                    'FamilyControls). History stored for 7 days.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  final List<_DayBar> days;
  final int limitMinutes;

  const _WeeklyChart({required this.days, required this.limitMinutes});

  static const double _chartHeight = 108;
  static const double _valueRow = 15; // value text height
  static const double _labelArea = 26; // day label area

  @override
  Widget build(BuildContext context) {
    final maxValue = math.max(
      limitMinutes,
      days.map((d) => d.minutes).reduce(math.max),
    );
    final limitTop = _chartHeight - (limitMinutes / maxValue) * _chartHeight;

    return Column(
      children: [
        SizedBox(
          height: _valueRow + _chartHeight,
          child: Stack(
            alignment: Alignment.bottomLeft,
            children: [
              // dashed "Daily Limit Target" line
              Positioned(
                left: 0,
                right: 0,
                top: _valueRow + limitTop,
                child: const SizedBox(
                  height: 1,
                  child: CustomPaint(painter: _DashedLinePainter()),
                ),
              ),
              Positioned(
                right: 0,
                top: _valueRow + limitTop - 13,
                child: const Text(
                  'Daily Limit Target',
                  style: TextStyle(
                    color: KsColors.faint,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              // bars
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: days
                    .map((d) => Expanded(
                  child: _BarColumn(day: d, maxValue: maxValue),
                ))
                    .toList(),
              ),
            ],
          ),
        ),
        SizedBox(
          height: _labelArea,
          child: Row(
            children: days
                .map(
                  (d) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text(
                    d.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: d.today ? KsColors.dark : KsColors.muted,
                      fontSize: 9.5,
                      height: 1.2,
                      fontWeight:
                      d.today ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _BarColumn extends StatelessWidget {
  final _DayBar day;
  final int maxValue;

  const _BarColumn({required this.day, required this.maxValue});

  @override
  Widget build(BuildContext context) {
    final barHeight = math.max(
      14.0,
      (day.minutes / maxValue) * _WeeklyChart._chartHeight,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: _WeeklyChart._valueRow,
          child: Text(
            day.value,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: KsColors.dark,
              fontSize: 9,
              fontWeight: day.today ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ),
        Container(
          height: barHeight,
          width: 22,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: day.today
                  ? [const Color(0xFF8B5CF6), KsColors.primaryDeep]
                  : [const Color(0xFFA88BFB), const Color(0xFF7B55EC)],
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(4),
              bottom: Radius.circular(2),
            ),
          ),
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
      ..color = const Color(0xFFD7D4E4)
      ..strokeWidth = 1;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
      x += 7; // dash 4 + gap 3
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LegendItem extends StatelessWidget {
  final Color dot;
  final String title;
  final String value;

  const _LegendItem({
    required this.dot,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              height: 7,
              width: 7,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: KsColors.body,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Text(
            value,
            style: const TextStyle(
              color: KsColors.dark,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _AppUsageRow extends StatelessWidget {
  final _AppUsage app;

  const _AppUsageRow({required this.app});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 24,
            width: 24,
            decoration: BoxDecoration(
              color: app.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(app.icon, size: 13, color: app.color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      app.name,
                      style: const TextStyle(
                        color: KsColors.dark,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text(
                      '  —  ',
                      style: TextStyle(color: KsColors.faint, fontSize: 9.5),
                    ),
                    Expanded(
                      child: Text(
                        app.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: KsColors.muted,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: app.progress,
                          minHeight: 3.5,
                          backgroundColor: KsColors.fieldBg,
                          valueColor: AlwaysStoppedAnimation(app.color),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${app.duration} (${app.percentLabel})',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: KsColors.body,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final Color color;
  final String label;
  final String percent;
  final double progress;
  final bool isLast;

  const _CategoryBar({
    required this.color,
    required this.label,
    required this.percent,
    required this.progress,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 15),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 7,
                width: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: KsColors.body,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                percent,
                style: const TextStyle(
                  color: KsColors.dark,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: KsColors.fieldBg,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _MostUsedRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String name;
  final String value;
  final bool isLast;

  const _MostUsedRow(
      this.icon,
      this.color,
      this.name,
      this.value, {
        this.isLast = false,
      });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 11),
      child: Row(
        children: [
          Container(
            height: 22,
            width: 22,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 12, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                color: KsColors.body,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: KsColors.body,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final String time;
  final String text;
  final bool isLast;

  const _TimelineItem(this.time, this.text, {this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 3),
                height: 7,
                width: 7,
                decoration: const BoxDecoration(
                  color: KsColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: KsColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 15),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$time — ',
                      style: const TextStyle(
                        color: KsColors.dark,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: text,
                      style: const TextStyle(
                        color: KsColors.body,
                        fontSize: 10.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppUsage {
  final String name;
  final String category;
  final String duration;
  final String percentLabel;
  final double progress;
  final Color color;
  final IconData icon;

  const _AppUsage(
      this.name,
      this.category,
      this.duration,
      this.percentLabel,
      this.progress,
      this.color,
      this.icon,
      );
}

class _DayBar {
  final String label;
  final int minutes;
  final String value;
  final bool today;

  const _DayBar(this.label, this.minutes, this.value, {this.today = false});
}

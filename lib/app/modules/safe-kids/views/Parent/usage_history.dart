import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Model/usage_history_model.dart';
import 'package:fgtracker/app/modules/safe-kids/controller/usage_history_controller.dart';

import 'package:fgtracker/app/modules/safe-kids/widgets/parent_dashboard_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/usage_and_history.dart';

class KsUsageHistoryTab extends StatefulWidget {
  const KsUsageHistoryTab({
    super.key,
    required this.childId,
    required this.groupId,
    this.deviceId,
    this.enableLiveUpdates = false,
  });

  final int groupId;
  final int childId;
  final String? deviceId;
  final bool enableLiveUpdates;

  @override
  State<KsUsageHistoryTab> createState() => _KsUsageHistoryTabState();
}

class _KsUsageHistoryTabState extends State<KsUsageHistoryTab> {
  late final UsageHistoryController controller;

  @override
  void initState() {
    super.initState();
    final isRegistered = Get.isRegistered<UsageHistoryController>();
    controller = isRegistered
        ? Get.find<UsageHistoryController>()
        : Get.put(
      UsageHistoryController(
        groupId: widget.groupId,
        childId: widget.childId,
        deviceId: widget.deviceId,
        enableLiveUpdates: widget.enableLiveUpdates,
      ),
    );

    if (isRegistered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncTarget();
      });
    }
  }

  @override
  void didUpdateWidget(covariant KsUsageHistoryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId ||
        oldWidget.childId != widget.childId ||
        oldWidget.deviceId != widget.deviceId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncTarget();
      });
    }
  }

  void _syncTarget() {
    controller.selectChild(
      groupId: widget.groupId,
      childId: widget.childId,
      deviceId: widget.deviceId,
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Obx(() {
      final weekly = controller.isWeekly.value;
      final day = controller.dayReport.value;
      final week = controller.weekReport.value;
      final loading = controller.loading.value;
      final error = controller.responseError.value;
      final validTarget = controller.validTarget;
      final reportMissing = weekly ? week == null : day == null;

      Widget body;
      if (!validTarget) {
        body = const _MessageBox(
          title: 'No child selected',
          message: 'Please select a child to view usage data.',
        );
      } else if (reportMissing && loading) {
        body = const Padding(
          padding: EdgeInsets.only(top: 40),
          child: Center(
            child: CircularProgressIndicator(color: KsColors.primary),
          ),
        );
      } else if (reportMissing && error.isNotEmpty) {
        body = _MessageBox(
          title: "Couldn't load usage data",
          message: error,
          onRetry: controller.checkAndLoad,
        );
      } else if (reportMissing) {
        body = _MessageBox(
          title: 'No usage data',
          message: 'Please select a child or try again.',
          onRetry: controller.checkAndLoad,
        );
      } else {
        body = weekly
            ? _WeeklyUsage(report: week!)
            : _DailyUsage(report: day!);
      }

      final updated = controller.lastSyncedAt;
      final canSync = validTarget && !controller.requestingRefresh.value;

      return Column(
        children: [
          _RangeToggle(controller: controller, isWeekly: weekly),
          const SizedBox(height: 14),
          _DateStepper(controller: controller),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  updated == null || updated <= 0
                      ? 'Last updated: not available'
                      : 'Last updated: ${_fmtDateTime(DateTime.fromMillisecondsSinceEpoch(updated))}',
                  style: const TextStyle(
                    color: KsColors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: canSync ? controller.requestChildSync : null,
                icon: controller.requestingRefresh.value
                    ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.sync, size: 16),
                label: const Text(
                  'Sync child',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
          if (controller.refreshMessage.value.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  controller.refreshMessage.value,
                  style: const TextStyle(
                    color: KsColors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ),
          if (validTarget && !reportMissing && error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      error,
                      style: const TextStyle(
                        color: KsColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.checkAndLoad,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          if (validTarget && !reportMissing && loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: KsColors.primary,
            ),
          const SizedBox(height: 8),
          body,
        ],
      );
    }),
  );
}

class _RangeToggle extends StatelessWidget {
  const _RangeToggle({required this.controller, required this.isWeekly});

  final UsageHistoryController controller;
  final bool isWeekly;

  Widget _tab(String label, bool selected, VoidCallback tap) => Expanded(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tap,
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

  @override
  Widget build(BuildContext context) => Container(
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

class _DateStepper extends StatelessWidget {
  const _DateStepper({required this.controller});

  final UsageHistoryController controller;

  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData icon, VoidCallback tap) => KsCircleButton(
      icon: icon,
      size: 30,
      background: KsColors.fieldBg,
      borderColor: Colors.transparent,
      onTap: tap,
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
                const Icon(
                  Icons.calendar_month_rounded,
                  size: 15,
                  color: KsColors.body,
                ),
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
  const _DailyUsage({required this.report});

  final UsageDayReport report;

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
              if (report.categories.isNotEmpty) ...[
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
              if (report.apps.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No app usage recorded for this day.',
                    style: TextStyle(color: KsColors.muted, fontSize: 11),
                  ),
                )
              else
                _ExpandableList(
                  limit: 5,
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
              if (report.timeline.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text(
                    'No timeline activity recorded for this day.',
                    style: TextStyle(color: KsColors.muted, fontSize: 11),
                  ),
                )
              else
                _ExpandableList(
                  limit: 5,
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
  const _WeeklyUsage({required this.report});

  final UsageWeekReport report;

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
              if (report.days.isNotEmpty) ...[
                const SizedBox(height: 18),
                _WeeklyChart(days: report.days),
              ],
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
              if (report.categories.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No category breakdown available for this week.',
                    style: TextStyle(color: KsColors.muted, fontSize: 11),
                  ),
                )
              else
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
                        _Progress(
                          percent: c.percent,
                          color: _colorFor(c.key),
                        ),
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
              if (report.topApps.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No app usage recorded for this week.',
                    style: TextStyle(color: KsColors.muted, fontSize: 11),
                  ),
                )
              else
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
  const _StackedBar({required this.categories});

  final List<UsageCategoryEntry> categories;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();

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
  const _LegendItem({required this.entry});

  final UsageCategoryEntry entry;

  @override
  Widget build(BuildContext context) => Column(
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

class _AppRow extends StatelessWidget {
  const _AppRow({required this.app});

  final UsageAppEntry app;

  @override
  Widget build(BuildContext context) {
    final iconPath = app.iconUrl?.trim();

    print("======IconPath:${iconPath}");

    final imageUrl =
    iconPath == null || iconPath.isEmpty
        ? null
        : '${ConstRes.aImageBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/'
        '${iconPath.replaceFirst(RegExp(r'^/+'), '')}';
    final color = _colorFor(app.categoryKey);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: imageUrl == null
                  ? Icon(
                Icons.apps_rounded,
                size: 15,
                color: color,
              )
                  : Image.network(
                imageUrl,
                width: 28,
                height: 28,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.apps_rounded,
                    size: 15,
                    color: color,
                  );
                },
              ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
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
                  overflow: TextOverflow.ellipsis,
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
class _UsageAppIcon extends StatefulWidget {
  const _UsageAppIcon({
    required this.iconUrl,
    required this.packageName,
    required this.color,
  });

  final String? iconUrl;
  final String packageName;
  final Color color;

  @override
  State<_UsageAppIcon> createState() =>
      _UsageAppIconState();
}

class _UsageAppIconState
    extends State<_UsageAppIcon> {
  late Future<Uint8List?> _iconFuture;

  @override
  void initState() {
    super.initState();
    _iconFuture = _loadIcon();
  }

  @override
  void didUpdateWidget(
      covariant _UsageAppIcon oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (
    oldWidget.iconUrl != widget.iconUrl ||
        oldWidget.packageName != widget.packageName
    ) {
      _iconFuture = _loadIcon();
    }
  }

  Uri? _resolveIconUri() {
    final rawPath = widget.iconUrl?.trim();

    if (rawPath == null || rawPath.isEmpty) {
      debugPrint(
        '[UsageIcon] No iconUrl in usage response',
      );
      return null;
    }

    final base = Uri.tryParse(
      ConstRes.aImageBaseUrl.trim(),
    );

    final relative = Uri.tryParse(rawPath);

    if (base == null || base.host.isEmpty) {
      debugPrint(
        '[UsageIcon] Invalid image base URL',
      );
      return null;
    }

    if (base.scheme != 'https') {
      debugPrint(
        '[UsageIcon] Request blocked: '
            'image base URL must use HTTPS. '
            'Current scheme=${base.scheme}',
      );
      return null;
    }

    if (
    relative == null ||
        relative.hasScheme ||
        relative.hasAuthority ||
        relative.fragment.isNotEmpty
    ) {
      debugPrint(
        '[UsageIcon] Invalid relative icon path',
      );
      return null;
    }

    final segments = relative.pathSegments;

    final isNewRoute =
        segments.length == 5 &&
            segments[0] == 'api' &&
            segments[1] == 'kidsafe' &&
            segments[2] == 'apps' &&
            segments[3] == widget.packageName &&
            segments[4] == 'icon';

    final isOldRoute =
        segments.length == 5 &&
            segments[0] == 'api' &&
            segments[1] == 'kidsafe' &&
            segments[2] == 'apps' &&
            segments[3] == 'icons' &&
            segments[4] == widget.packageName;

    if (!isNewRoute && !isOldRoute) {
      debugPrint(
        '[UsageIcon] Icon path does not match '
            'the expected package and route',
      );
      return null;
    }

    final groupId = relative.queryParameters['groupId'];
    final childId = relative.queryParameters['childId'];

    if (
    groupId == null ||
        groupId.isEmpty ||
        childId == null ||
        childId.isEmpty
    ) {
      debugPrint(
        '[UsageIcon] Missing groupId or childId',
      );
      return null;
    }

    // Normalize the old response path to the actual GET route.
    final correctedPath =
        '/api/kidsafe/apps/'
        '${Uri.encodeComponent(widget.packageName)}/icon';

    final correctedRelative = Uri.parse(
      relative.hasQuery
          ? '$correctedPath?${relative.query}'
          : correctedPath,
    );

    final resolved = base.resolveUri(
      correctedRelative,
    );

    if (
    resolved.scheme != base.scheme ||
        resolved.host != base.host ||
        resolved.port != base.port
    ) {
      debugPrint(
        '[UsageIcon] Icon origin does not match API origin',
      );
      return null;
    }

    debugPrint(
      '[UsageIcon] URL accepted; '
          'oldRouteCorrected=$isOldRoute',
    );

    return resolved;
  }

  Future<Uint8List?> _loadIcon() async {
    final uri = _resolveIconUri();

    if (uri == null) {
      return null;
    }

    final dynamic rawToken =
    Global.storageServices.getaccesstoken();

    final token =
        rawToken?.toString().trim() ?? '';

    if (
    token.isEmpty ||
        token.toLowerCase() == 'null'
    ) {
      debugPrint(
        '[UsageIcon] Authentication token missing',
      );
      return null;
    }

    final dio = Dio();

    try {
      debugPrint(
        '[UsageIcon] Sending authenticated request',
      );

      final response = await dio.get<List<int>>(
        uri.toString(),
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
          validateStatus: (_) => true,
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      final bytes = response.data;
      final status = response.statusCode;

      debugPrint(
        '[UsageIcon] Response: '
            'status=$status, '
            'bytes=${bytes?.length ?? 0}, '
            'contentType=${response.headers.value('content-type')}',
      );

      if (status == 401 || status == 403) {
        debugPrint(
          '[UsageIcon] Authentication or access denied',
        );
        return null;
      }

      if (status == 404) {
        debugPrint(
          '[UsageIcon] Route, icon record, '
              'usage session, or file was not found',
        );
        return null;
      }

      if (
      status != 200 ||
          bytes == null ||
          bytes.length < 8 ||
          bytes.length > 102400
      ) {
        debugPrint(
          '[UsageIcon] Invalid response or image size',
        );
        return null;
      }

      const pngSignature = <int>[
        137, 80, 78, 71, 13, 10, 26, 10,
      ];

      for (var i = 0; i < pngSignature.length; i++) {
        if (bytes[i] != pngSignature[i]) {
          debugPrint(
            '[UsageIcon] Response is not a PNG',
          );
          return null;
        }
      }

      debugPrint(
        '[UsageIcon] PNG loaded successfully',
      );

      return Uint8List.fromList(bytes);
    } on DioException catch (error) {
      debugPrint(
        '[UsageIcon] Dio failure: '
            'type=${error.type}, '
            'status=${error.response?.statusCode}',
      );

      return null;
    } catch (error) {
      debugPrint(
        '[UsageIcon] Unexpected failure: '
            '${error.runtimeType}',
      );

      return null;
    } finally {
      dio.close(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: widget.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: FutureBuilder<Uint8List?>(
          future: _iconFuture,
          builder: (context, snapshot) {
            final bytes = snapshot.data;

            if (bytes == null) {
              return Icon(
                Icons.apps_rounded,
                size: 15,
                color: widget.color,
              );
            }

            return Image.memory(
              bytes,
              width: 28,
              height: 28,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) {
                return Icon(
                  Icons.apps_rounded,
                  size: 15,
                  color: widget.color,
                );
              },
            );
          },
        ),
      ),
    );
  }
}
class _Progress extends StatelessWidget {
  const _Progress({required this.percent, required this.color});

  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LinearProgressIndicator(
      value: (percent / 100).clamp(0.0, 1.0),
      minHeight: 4,
      backgroundColor: KsColors.fieldBg,
      valueColor: AlwaysStoppedAnimation(color),
    ),
  );
}

class _ExpandableList extends StatefulWidget {
  const _ExpandableList({required this.children, required this.limit});

  final List<Widget> children;
  final int limit;

  @override
  State<_ExpandableList> createState() => _ExpandableListState();
}

class _ExpandableListState extends State<_ExpandableList> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ...(_open ? widget.children : widget.children.take(widget.limit)),
      if (widget.children.length > widget.limit)
        Center(
          child: TextButton(
            onPressed: () => setState(() => _open = !_open),
            child: Text(
              _open ? 'Show less' : 'View all (${widget.children.length})',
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

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.entry});

  final UsageTimelineEntry entry;

  @override
  Widget build(BuildContext context) => Padding(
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
            '${_fmtTime(entry.time)} — ${entry.label}'
                '${entry.durationMs == null ? '' : ' (${_fmtDuration(entry.durationMs!)})'}',
            style: const TextStyle(color: KsColors.dark, fontSize: 11),
          ),
        ),
      ],
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 10),
    child: KsNoticeStrip(
      fontSize: 9,
      text:
      'Platform Notice: App activity is reported using Android Usage Access on the child device.',
    ),
  );
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.days});

  final List<UsageDayBucket> days;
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
        Row(
          children: [
            for (final d in days)
              Expanded(
                child: Text(
                  d.totalMs > 0 ? _fmtDuration(d.totalMs) : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: KsColors.dark, fontSize: 8.5),
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        SizedBox(
          height: _height,
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final d in days)
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 22,
                          height: (math.max(0, d.totalMs) / maxMs) * _height,
                          decoration: BoxDecoration(
                            color: d.isToday
                                ? KsColors.primaryDeep
                                : KsColors.primary,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: (_limitMs / maxMs) * _height,
                child: const SizedBox(
                  height: 1,
                  child: CustomPaint(painter: _DashedLinePainter()),
                ),
              ),
            ],
          ),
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
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 4, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({required this.title, required this.message, this.onRetry});

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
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
  final safeMs = math.max(0, ms);
  final h = safeMs ~/ 3600000;
  final m = (safeMs % 3600000) ~/ 60000;
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m';
  return '${safeMs ~/ 1000}s';
}

String _fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '${h.toString().padLeft(2, '0')}:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
}

String _fmtDateTime(DateTime t) =>
    '${t.day.toString().padLeft(2, '0')}/'
        '${t.month.toString().padLeft(2, '0')}/'
        '${t.year} ${_fmtTime(t)}';

Color _colorFor(String key) =>
    UsageLocalService.categoryColors[key] ?? KsColors.primary;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:usage_stats/usage_stats.dart';

class UsageCategoryEntry {
  final String key;
  final String label;
  final int timeMs;
  final double percent;

  const UsageCategoryEntry({
    required this.key,
    required this.label,
    required this.timeMs,
    required this.percent,
  });
}

class UsageAppEntry {
  final String packageName;
  final String appName;
  final String categoryKey;
  final String categoryLabel;
  final int timeMs;
  final double percent;
  final Uint8List? icon;

  const UsageAppEntry({
    required this.packageName,
    required this.appName,
    required this.categoryKey,
    required this.categoryLabel,
    required this.timeMs,
    required this.percent,
    this.icon,
  });
}

class UsageTimelineEntry {
  final DateTime time;
  final String label;
  final int? durationMs;

  const UsageTimelineEntry({
    required this.time,
    required this.label,
    this.durationMs,
  });
}

class UsageDayReport {
  final DateTime date;
  final int totalMs;
  final int? vsYesterdayPercent;
  final List<UsageCategoryEntry> categories;
  final List<UsageAppEntry> apps;
  final List<UsageTimelineEntry> timeline;

  const UsageDayReport({
    required this.date,
    required this.totalMs,
    required this.vsYesterdayPercent,
    required this.categories,
    required this.apps,
    required this.timeline,
  });

  bool get hasData => totalMs > 0;
}

class UsageDayBucket {
  final DateTime date;
  final String dayLabel;
  final int totalMs;
  final bool isToday;

  const UsageDayBucket({
    required this.date,
    required this.dayLabel,
    required this.totalMs,
    required this.isToday,
  });
}

class UsageWeekReport {
  final DateTime weekStart;
  final DateTime weekEnd;
  final List<UsageDayBucket> days;
  final int totalMs;
  final int avgMsPerDay;
  final int? vsLastWeekPercent;
  final List<UsageCategoryEntry> categories;
  final List<UsageAppEntry> topApps;

  const UsageWeekReport({
    required this.weekStart,
    required this.weekEnd,
    required this.days,
    required this.totalMs,
    required this.avgMsPerDay,
    required this.vsLastWeekPercent,
    required this.categories,
    required this.topApps,
  });

  bool get hasData => totalMs > 0;
}

class _Session {
  final String pkg;
  final DateTime start;
  final DateTime end;

  const _Session(this.pkg, this.start, this.end);

  int get ms => end.difference(start).inMilliseconds;
}

class UsageLocalService {
  UsageLocalService._();
  static final UsageLocalService instance = UsageLocalService._();

  static const int weekStartWeekday = DateTime.friday;

  static const int _minAppMs = 60 * 1000;

  static const Map<String, Color> categoryColors = {
    'study': Color(0xFF8B5CF6),
    'chat': Color(0xFF5B6CFF),
    'entertainment': Color(0xFFF59E0B),
    'other': Color(0xFF94A3B8),
  };

  static const Map<String, String> _bucketLabels = {
    'study': 'Study & Education',
    'chat': 'Chat & Calls',
    'entertainment': 'Entertainment',
    'other': 'Other',
  };

  static const Map<String, ({String key, String label})> _pkgCategory = {
    'com.whatsapp': (key: 'chat', label: 'Chatting & Groups'),
    'com.whatsapp.w4b': (key: 'chat', label: 'Chatting & Groups'),
    'org.telegram.messenger': (key: 'chat', label: 'Chatting & Groups'),
    'com.snapchat.android': (key: 'chat', label: 'Social'),
    'com.facebook.katana': (key: 'chat', label: 'Social'),
    'com.instagram.android': (key: 'chat', label: 'Social'),
    'com.google.android.dialer': (key: 'chat', label: 'Calls'),
    'com.google.android.apps.classroom': (key: 'study', label: 'Education'),
    'com.duolingo': (key: 'study', label: 'Language Learning'),
    'com.khanacademy': (key: 'study', label: 'Education'),
    'com.google.android.youtube': (
      key: 'entertainment',
      label: 'Entertainment'
    ),
    'com.google.android.apps.youtube.kids': (
      key: 'entertainment',
      label: 'Entertainment'
    ),
    'com.netflix.mediaclient': (key: 'entertainment', label: 'Entertainment'),
    'com.spotify.music': (key: 'entertainment', label: 'Entertainment'),
    'com.fg.fgtracker': (key: 'other', label: 'Safety / GPS'),
  };

  static const Set<String> _denyExact = {
    'android',
    'com.android.systemui',
    'com.android.settings',
    'com.android.permissioncontroller',
    'com.google.android.permissioncontroller',
    'com.google.android.packageinstaller',
    'com.android.launcher',
    'com.android.launcher3',
    'com.google.android.apps.nexuslauncher',
    'com.miui.home',
    'com.miui.securitycenter',
    'com.sec.android.app.launcher',
    'com.oppo.launcher',
    'com.bbk.launcher2',
    'net.oneplus.launcher',
  };

  final Map<String, String> _labelCache = {};
  final Map<String, Uint8List?> _iconCache = {};

  Future<bool> hasPermission() async =>
      await UsageStats.checkUsagePermission() == true;

  Future<void> openUsageSettings() => UsageStats.grantUsagePermission();

  Future<UsageDayReport> getDayReport(DateTime day) async {
    final now = DateTime.now();
    final start = _startOfDay(day);
    final nextDay = DateTime(start.year, start.month, start.day + 1);
    final end = _min(nextDay, now);

    final sessions = await _sessions(start, end);
    final perPkg = _perPackage(sessions);
    final total = _sum(perPkg);

    final yStart = DateTime(start.year, start.month, start.day - 1);
    final yEnd =
        _sameDay(start, now) ? yStart.add(now.difference(start)) : start;
    final yTotal = _sum(_perPackage(await _sessions(yStart, yEnd)));

    return UsageDayReport(
      date: start,
      totalMs: total,
      vsYesterdayPercent:
          yTotal > 0 ? ((total - yTotal) / yTotal * 100).round() : null,
      categories: _bucketize(perPkg, total),
      apps: await _buildApps(perPkg, total, 30),
      timeline: await _buildTimeline(sessions),
    );
  }

  Future<UsageWeekReport> getWeekReport(DateTime anyDay) async {
    final weekStart = fridayOf(anyDay);
    final now = DateTime.now();
    final perPkg = <String, int>{};
    final days = <UsageDayBucket>[];
    var total = 0;
    var daysWithData = 0;

    for (var i = 0; i < 7; i++) {
      final dStart =
          DateTime(weekStart.year, weekStart.month, weekStart.day + i);
      final dEnd =
          _min(DateTime(dStart.year, dStart.month, dStart.day + 1), now);

      var dayTotal = 0;
      if (dEnd.isAfter(dStart)) {
        final dayMap = _perPackage(await _sessions(dStart, dEnd));
        dayMap.forEach((k, v) => perPkg[k] = (perPkg[k] ?? 0) + v);
        dayTotal = _sum(dayMap);
      }
      if (dayTotal > 0) daysWithData++;
      total += dayTotal;
      days.add(UsageDayBucket(
        date: dStart,
        dayLabel: _dayLabels[dStart.weekday] ?? '',
        totalMs: dayTotal,
        isToday: _sameDay(dStart, now),
      ));
    }

    var prevTotal = 0;
    var prevDays = 0;
    for (var i = 7; i > 0; i--) {
      final s = DateTime(weekStart.year, weekStart.month, weekStart.day - i);
      final e = DateTime(s.year, s.month, s.day + 1);
      final t = _sum(_perPackage(await _sessions(s, e)));
      if (t > 0) prevDays++;
      prevTotal += t;
    }

    final avg = daysWithData > 0 ? total ~/ daysWithData : 0;
    final prevAvg = prevDays == 7 ? prevTotal ~/ 7 : 0;

    return UsageWeekReport(
      weekStart: weekStart,
      weekEnd: DateTime(weekStart.year, weekStart.month, weekStart.day + 6),
      days: days,
      totalMs: total,
      avgMsPerDay: avg,
      vsLastWeekPercent:
          prevAvg > 0 ? ((avg - prevAvg) / prevAvg * 100).round() : null,
      categories: _bucketize(perPkg, total),
      topApps: await _buildApps(perPkg, total, 5),
    );
  }

  DateTime fridayOf(DateTime day) {
    final diff = (day.weekday - weekStartWeekday + 7) % 7;
    return DateTime(day.year, day.month, day.day - diff);
  }

  Future<List<_Session>> _sessions(DateTime start, DateTime end) async {
    final events = await UsageStats.queryEvents(
      start.subtract(const Duration(hours: 6)),
      end,
    );
    events.sort((a, b) =>
        (a.timeStampDate ?? start).compareTo(b.timeStampDate ?? start));

    final out = <_Session>[];
    String? pkg;
    String? cls;
    DateTime? since;

    void close(DateTime at) {
      final p = pkg;
      final s = since;
      pkg = null;
      cls = null;
      since = null;
      if (p == null || s == null || _denyExact.contains(p)) return;
      final from = s.isBefore(start) ? start : s;
      final to = _min(at, end);
      if (to.isAfter(from)) out.add(_Session(p, from, to));
    }

    for (final e in events) {
      final t = e.timeStampDate;
      if (t == null) continue;
      final type = int.tryParse(e.eventType ?? '');
      final p = e.packageName ?? '';

      if (type == 1 && p.isNotEmpty) {
        if (p != pkg) {
          close(t);
          pkg = p;
          since = t;
        }
        cls = e.className;
      } else if (type == 2 && p == pkg && e.className == cls) {
        close(t);
      } else if (type == 16 || type == 26) {
        close(t);
      }
    }
    close(end);
    return out;
  }

  Map<String, int> _perPackage(List<_Session> sessions) {
    final map = <String, int>{};
    for (final s in sessions) {
      map[s.pkg] = (map[s.pkg] ?? 0) + s.ms;
    }
    return map;
  }

  int _sum(Map<String, int> map) => map.values.fold(0, (a, b) => a + b);

  Future<List<UsageAppEntry>> _buildApps(
    Map<String, int> perPkg,
    int total,
    int maxItems,
  ) async {
    final sorted = perPkg.entries.where((e) => e.value >= _minAppMs).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final out = <UsageAppEntry>[];
    for (final e in sorted.take(maxItems)) {
      final spec = _pkgCategory[e.key];
      out.add(UsageAppEntry(
        packageName: e.key,
        appName: await _labelFor(e.key),
        categoryKey: spec?.key ?? 'other',
        categoryLabel: spec?.label ?? 'Other',
        timeMs: e.value,
        percent: total > 0 ? e.value / total * 100 : 0,
        icon: await _iconBytes(e.key),
      ));
    }
    return out;
  }

  List<UsageCategoryEntry> _bucketize(Map<String, int> perPkg, int total) {
    final buckets = <String, int>{};
    perPkg.forEach((pkg, ms) {
      final key = _pkgCategory[pkg]?.key ?? 'other';
      buckets[key] = (buckets[key] ?? 0) + ms;
    });

    return [
      for (final key in _bucketLabels.keys)
        if ((buckets[key] ?? 0) > 0)
          UsageCategoryEntry(
            key: key,
            label: _bucketLabels[key]!,
            timeMs: buckets[key]!,
            percent: total > 0 ? buckets[key]! / total * 100 : 0,
          ),
    ];
  }

  Future<List<UsageTimelineEntry>> _buildTimeline(
      List<_Session> sessions) async {
    if (sessions.isEmpty) return [];

    final merged = <_Session>[];
    for (final s in sessions) {
      if (merged.isNotEmpty &&
          merged.last.pkg == s.pkg &&
          s.start.difference(merged.last.end).inSeconds < 60) {
        merged.last = _Session(s.pkg, merged.last.start, s.end);
      } else {
        merged.add(s);
      }
    }

    return [
      UsageTimelineEntry(time: sessions.first.start, label: 'Device Active'),
      for (final s in merged.where((s) => s.ms >= _minAppMs))
        UsageTimelineEntry(
          time: s.start,
          label: await _labelFor(s.pkg),
          durationMs: s.ms,
        ),
    ];
  }

  Future<String> _labelFor(String pkg) async {
    final cached = _labelCache[pkg];
    if (cached != null) return cached;
    String label;
    try {
      final info = await UsageStats.getAppInfo(pkg);
      final name = info?.appName?.trim();
      label = (name != null && name.isNotEmpty) ? name : _prettyPkg(pkg);
    } catch (_) {
      label = _prettyPkg(pkg);
    }
    return _labelCache[pkg] = label;
  }

  Future<Uint8List?> _iconBytes(String pkg) async {
    if (_iconCache.containsKey(pkg)) return _iconCache[pkg];
    Uint8List? bytes;
    try {
      bytes = await UsageStats.getAppIcon(pkg);
    } catch (_) {
      bytes = null;
    }
    return _iconCache[pkg] = bytes;
  }

  String _prettyPkg(String pkg) {
    final last = pkg.split('.').last.replaceAll(RegExp(r'[_-]'), ' ');
    if (last.isEmpty) return pkg;
    return last[0].toUpperCase() + last.substring(1);
  }

  static const Map<int, String> _dayLabels = {
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _min(DateTime a, DateTime b) => a.isBefore(b) ? a : b;

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

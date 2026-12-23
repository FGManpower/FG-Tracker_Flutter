class UsageDayReport {
  final String date;
  final int? lastSyncedAt;
  final bool hasData;
  final int totalMs;
  final int? vsYesterdayPercent;
  final List<UsageCategoryEntry> categories;
  final List<UsageAppEntry> apps;
  final List<UsageTimelineEntry> timeline;

  const UsageDayReport({
    required this.date,
    this.lastSyncedAt,
    required this.hasData,
    required this.totalMs,
    this.vsYesterdayPercent,
    required this.categories,
    required this.apps,
    required this.timeline,
  });

  factory UsageDayReport.fromJson(Map<String, dynamic> json) {
    final total = _requiredInt(json, 'totalMs');
    final apps = _list(
      json,
      'apps',
    ).map((x) => UsageAppEntry.fromJson(_map(x))).toList();
    final categories = _list(
      json,
      'categories',
    ).map((x) => UsageCategoryEntry.fromJson(_map(x))).toList();
    final timeline = _list(
      json,
      'timeline',
    ).map((x) => UsageTimelineEntry.fromJson(_map(x))).toList();
    return UsageDayReport(
      date: _requiredString(json, 'date'),
      lastSyncedAt: _nullableInt(json['lastSyncedAt']),
      hasData: json['hasData'] is bool
          ? json['hasData'] as bool
          : total > 0 || apps.isNotEmpty || timeline.isNotEmpty,
      totalMs: total,
      vsYesterdayPercent: _nullableInt(json['vsYesterdayPercent']),
      categories: categories,
      apps: apps,
      timeline: timeline,
    );
  }
}

class UsageWeekReport {
  final String weekStart;
  final String weekEnd;
  final int? lastSyncedAt;
  final bool hasData;
  final int totalMs;
  final int avgMsPerDay;
  final int? vsLastWeekPercent;
  final List<UsageDayBucket> days;
  final List<UsageCategoryEntry> categories;
  final List<UsageAppEntry> topApps;

  const UsageWeekReport({
    required this.weekStart,
    required this.weekEnd,
    this.lastSyncedAt,
    required this.hasData,
    required this.totalMs,
    required this.avgMsPerDay,
    this.vsLastWeekPercent,
    required this.days,
    required this.categories,
    required this.topApps,
  });

  factory UsageWeekReport.fromJson(Map<String, dynamic> json) {
    final total = _requiredInt(json, 'totalMs');
    final days = _list(
      json,
      'days',
    ).map((x) => UsageDayBucket.fromJson(_map(x))).toList();
    final categories = _list(
      json,
      'categories',
    ).map((x) => UsageCategoryEntry.fromJson(_map(x))).toList();
    final apps = _list(
      json,
      'topApps',
    ).map((x) => UsageAppEntry.fromJson(_map(x))).toList();
    return UsageWeekReport(
      weekStart: _requiredString(json, 'weekStart'),
      weekEnd: _requiredString(json, 'weekEnd'),
      lastSyncedAt: _nullableInt(json['lastSyncedAt']),
      hasData: json['hasData'] is bool
          ? json['hasData'] as bool
          : total > 0 || apps.isNotEmpty,
      totalMs: total,
      avgMsPerDay: _requiredInt(json, 'avgMsPerDay'),
      vsLastWeekPercent: _nullableInt(json['vsLastWeekPercent']),
      days: days,
      categories: categories,
      topApps: apps,
    );
  }
}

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
  factory UsageCategoryEntry.fromJson(Map<String, dynamic> json) =>
      UsageCategoryEntry(
        key: _requiredString(json, 'key'),
        label: _requiredString(json, 'label'),
        timeMs: _requiredInt(json, 'timeMs'),
        percent: _requiredDouble(json, 'percent'),
      );
}

class UsageAppEntry {
  final String packageName;
  final String appName;
  final String categoryKey;
  final String categoryLabel;
  final int timeMs;
  final double percent;
  final String? iconUrl;
  const UsageAppEntry({
    required this.packageName,
    required this.appName,
    required this.categoryKey,
    required this.categoryLabel,
    required this.timeMs,
    required this.percent,
    this.iconUrl,
  });
  factory UsageAppEntry.fromJson(Map<String, dynamic> json) => UsageAppEntry(
    packageName: _requiredString(json, 'packageName'),
    appName: _requiredString(json, 'appName'),
    categoryKey: _requiredString(json, 'categoryKey'),
    categoryLabel: _requiredString(json, 'categoryLabel'),
    timeMs: _requiredInt(json, 'timeMs'),
    percent: _requiredDouble(json, 'percent'),
    iconUrl: json['iconUrl'] is String ? json['iconUrl'] as String : null,
  );
}

class UsageTimelineEntry {
  final String type;
  final DateTime time;
  final String label;
  final int? durationMs;
  const UsageTimelineEntry({
    required this.type,
    required this.time,
    required this.label,
    this.durationMs,
  });
  factory UsageTimelineEntry.fromJson(Map<String, dynamic> json) {
    final time = _requiredInt(json, 'time');
    return UsageTimelineEntry(
      type: json['type'] is String ? json['type'] as String : 'app',
      time: DateTime.fromMillisecondsSinceEpoch(time),
      label: _requiredString(json, 'label'),
      durationMs: _nullableInt(json['durationMs']),
    );
  }
}

class UsageDayBucket {
  final String date;
  final String dayLabel;
  final int totalMs;
  final bool isToday;
  const UsageDayBucket({
    required this.date,
    required this.dayLabel,
    required this.totalMs,
    required this.isToday,
  });
  factory UsageDayBucket.fromJson(Map<String, dynamic> json) => UsageDayBucket(
    date: _requiredString(json, 'date'),
    dayLabel: _requiredString(json, 'dayLabel'),
    totalMs: _requiredInt(json, 'totalMs'),
    isToday: json['isToday'] == true,
  );
}

Map<String, dynamic> _map(Object? value) {
  if (value is! Map) throw const FormatException('Invalid usage response item');
  return Map<String, dynamic>.from(value);
}

List<dynamic> _list(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) throw FormatException('Invalid usage response: $key');
  return value;
}

String _requiredString(Map<String, dynamic> json, String key) {
  final v = json[key];
  if (v is! String || v.isEmpty)
    throw FormatException('Invalid usage response: $key');
  return v;
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final v = _nullableInt(json[key]);
  if (v == null) throw FormatException('Invalid usage response: $key');
  return v;
}

int? _nullableInt(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.round();
  if (value is String) return num.tryParse(value)?.round();
  return null;
}

double _requiredDouble(Map<String, dynamic> json, String key) {
  final v = json[key];
  final result = v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
  if (result == null || !result.isFinite)
    throw FormatException('Invalid usage response: $key');
  return result;
}

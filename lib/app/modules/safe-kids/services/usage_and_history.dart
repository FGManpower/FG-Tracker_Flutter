import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:usage_stats/usage_stats.dart';

class UsageLocalService {
  UsageLocalService._();
  static final UsageLocalService instance = UsageLocalService._();

  static const Map<String, Color> categoryColors = {
    'study': Color(0xFF8B5CF6),
    'chat': Color(0xFF5B6CFF),
    'entertainment': Color(0xFFF59E0B),
    'other': Color(0xFF94A3B8),
  };
}


class IndexedEvent {
  const IndexedEvent({
    required this.index,
    required this.timestamp,
    required this.type,
    this.packageName,
    this.className,
  });

  final int index;
  final int timestamp;
  final int type;
  final String? packageName;
  final String? className;
}

class UsageSnapshot {
  const UsageSnapshot({
    required this.apps,
    required this.sessions,
  });

  final List<Map<String, dynamic>> apps;
  final List<Map<String, dynamic>> sessions;
}

class UsageSyncResult {
  const UsageSyncResult({
    required this.ignored,
    required this.missingIcons,
    required this.missingIconsAvailable,
  });

  final bool ignored;
  final List<String> missingIcons;
  final bool missingIconsAvailable;
}
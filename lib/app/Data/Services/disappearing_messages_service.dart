import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DisappearingOption {
  final int seconds;
  final String label;

  const DisappearingOption({
    required this.seconds,
    required this.label,
  });
}

/// Manages per-chat WhatsApp-style disappearing message timers (`24 hours`,
/// `7 days`, `90 days`, `Off`) persisted in [SharedPreferences].
class DisappearingMessagesService extends GetxService {
  static DisappearingMessagesService get instance {
    if (!Get.isRegistered<DisappearingMessagesService>()) {
      return Get.put(DisappearingMessagesService(), permanent: true);
    }
    return Get.find<DisappearingMessagesService>();
  }

  static const String _prefKey = 'disappearing_messages_v1';

  static const int offSeconds = 0;
  static const int hours24Seconds = 24 * 60 * 60;
  static const int days7Seconds = 7 * 24 * 60 * 60;
  static const int days90Seconds = 90 * 24 * 60 * 60;

  static const List<DisappearingOption> options = [
    DisappearingOption(seconds: hours24Seconds, label: '24 hours'),
    DisappearingOption(seconds: days7Seconds, label: '7 days'),
    DisappearingOption(seconds: days90Seconds, label: '90 days'),
    DisappearingOption(seconds: offSeconds, label: 'Off'),
  ];

  /// Reactive map of `chatKey -> durationSeconds` for `Obx` consumers.
  final RxMap<String, int> durations = <String, int>{}.obs;
  final Map<String, int> _enabledAtMs = <String, int>{};
  bool _loaded = false;
  Future<void>? _loadFuture;

  static String privateChatKey(dynamic userId) => 'private_${userId ?? ''}';
  static String groupChatKey(dynamic groupId) => 'group_${groupId ?? ''}';

  @override
  void onInit() {
    super.onInit();
    ensureLoaded();
  }

  Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loadFuture ??= _loadFromDisk();
  }

  Future<void> _loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final nextDurations = <String, int>{};
          decoded.forEach((key, val) {
            if (val is Map) {
              final secs = int.tryParse('${val['seconds'] ?? -1}') ?? -1;
              final enabledAt =
                  int.tryParse('${val['enabledAtMs'] ?? 0}') ?? 0;
              if (secs >= 0) {
                nextDurations[key.toString()] = secs;
                _enabledAtMs[key.toString()] = enabledAt;
              }
            }
          });
          durations.assignAll(nextDurations);
        }
      }
    } catch (_) {
    } finally {
      _loaded = true;
    }
  }

  int durationFor(String chatKey) {
    ensureLoaded();
    return durations[chatKey] ?? days90Seconds;
  }

  static String labelFor(int seconds) {
    for (final opt in options) {
      if (opt.seconds == seconds) return opt.label;
    }
    if (seconds <= 0) return 'Off';
    final hours = (seconds / 3600).round();
    if (hours < 24) return '$hours hours';
    final days = (hours / 24).round();
    return '$days days';
  }

  Future<void> setDuration(String chatKey, int seconds) async {
    await ensureLoaded();
    if (seconds <= 0) {
      durations[chatKey] = offSeconds;
      _enabledAtMs[chatKey] = 0;
    } else {
      durations[chatKey] = seconds;
      _enabledAtMs[chatKey] = DateTime.now().millisecondsSinceEpoch;
    }
    await _saveToDisk();
  }

  Future<void> _saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, Map<String, int>>{};
      durations.forEach((key, secs) {
        payload[key] = {
          'seconds': secs,
          'enabledAtMs': secs > 0
              ? (_enabledAtMs[key] ?? DateTime.now().millisecondsSinceEpoch)
              : 0,
        };
      });
      await prefs.setString(_prefKey, jsonEncode(payload));
    } catch (_) {}
  }

  /// Returns `true` if [timestamp] was sent after disappearing messages was
  /// enabled for [chatKey] and its timer has elapsed.
  bool isMessageExpired(String chatKey, dynamic timestamp) {
    final secs = durations[chatKey] ?? days90Seconds;
    if (secs <= 0) return false;
    final enabledAt = _enabledAtMs[chatKey] ?? 0;
    final msgMs = _parseTimestampMs(timestamp);
    if (msgMs == null || msgMs < enabledAt) return false;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return nowMs >= msgMs + secs * 1000;
  }

  int? _parseTimestampMs(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.millisecondsSinceEpoch;
    if (raw is int) return raw > 10000000000 ? raw : raw * 1000;
    final str = raw.toString().trim();
    if (str.isEmpty || str == 'null') return null;
    final numVal = int.tryParse(str);
    if (numVal != null) {
      return numVal > 10000000000 ? numVal : numVal * 1000;
    }
    final dt = DateTime.tryParse(str);
    return dt?.millisecondsSinceEpoch;
  }
}

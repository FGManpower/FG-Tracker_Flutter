import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../Core/constant/const_res.dart';
import '../../Core/constant/pref_res.dart';
import '../../Core/values/Utils.dart';
import '../../Core/values/global.dart';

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
  final StreamController<Map<String, dynamic>> _expiredController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get expiredStream => _expiredController.stream;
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

  Future<String?> _authToken() async {
    final accessToken = Global.storageServices.getaccesstoken();
    if (accessToken != null &&
        accessToken.isNotEmpty &&
        accessToken != 'null') {
      return accessToken;
    }
    final fromStorage =
        Global.storageServices.get(PrefConst.STORAGE_USER_TOKEN_KEY)?.toString();
    if (fromStorage != null && fromStorage.isNotEmpty && fromStorage != 'null') {
      return fromStorage;
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY);
  }

  Future<void> syncFromServer(String chatKey) async {
    await ensureLoaded();
    try {
      final token = await _authToken();
      if (token == null || token.isEmpty) return;
      final isGroup = chatKey.startsWith('group_');
      final rawId = chatKey.replaceFirst(RegExp(r'^(group_|private_)'), '');
      if (rawId.isEmpty) return;
      final uri = Uri.parse('${ConstRes.aBaseUrl}api/chat/disappearing-setting')
          .replace(queryParameters: {
        'isGroup': isGroup ? 'true' : 'false',
        if (isGroup) 'groupId': rawId else 'peerUserId': rawId,
      });
      final res = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode < 200 || res.statusCode >= 300) return;
      final decoded = jsonDecode(res.body);
      final data = decoded?['data'];
      final secs = int.tryParse('${data?['seconds'] ?? -1}');
      if (secs != null && secs >= 0) {
        durations[chatKey] = secs;
        if (secs == 0) {
          _enabledAtMs[chatKey] = 0;
        } else {
          final serverEnabledAt = _parseTimestampMs(
            data?['enabledAtMs'] ?? data?['enabledAt'] ?? data?['updatedAt'],
          );
          if (serverEnabledAt != null) {
            _enabledAtMs[chatKey] = serverEnabledAt;
          } else {
            _enabledAtMs[chatKey] ??= DateTime.now().millisecondsSinceEpoch;
          }
        }
        await _saveToDisk();
      }
    } catch (_) {}
  }

  void handleMessagesExpired(dynamic rawData) {
    if (rawData is! Map) return;
    _expiredController.add(Map<String, dynamic>.from(rawData));
  }

  void applyRemoteUpdate(dynamic rawData) {
    if (rawData is! Map) return;
    final data = Map<String, dynamic>.from(rawData);
    final isGroup = data['isGroup'] == true;
    final secs = int.tryParse('${data['seconds'] ?? -1}') ?? -1;
    if (secs < 0) return;
    final enabledAtMs = _parseTimestampMs(
          data['enabledAtMs'] ?? data['enabledAt'] ?? data['updatedAt'],
        ) ??
        DateTime.now().millisecondsSinceEpoch;

    final String chatKey;
    if (isGroup) {
      final gid = data['groupId']?.toString() ?? '';
      if (gid.isEmpty) return;
      chatKey = groupChatKey(gid);
    } else {
      final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
      final updatedBy = data['updatedBy']?.toString() ?? '';
      final peerUserId = data['peerUserId']?.toString() ?? '';
      final String targetPeer;
      if (myId.isNotEmpty && updatedBy == myId && peerUserId.isNotEmpty) {
        targetPeer = peerUserId;
      } else if (updatedBy.isNotEmpty && updatedBy != myId) {
        targetPeer = updatedBy;
      } else {
        targetPeer = peerUserId;
      }
      if (targetPeer.isEmpty) return;
      chatKey = privateChatKey(targetPeer);
    }

    durations[chatKey] = secs;
    _enabledAtMs[chatKey] = secs > 0 ? enabledAtMs : 0;
    unawaited(_saveToDisk());
  }

  Future<void> setDuration(String chatKey, int seconds) async {
    await ensureLoaded();
    final int? prevDuration = durations[chatKey];
    final int? prevEnabledAt = _enabledAtMs[chatKey];

    if (seconds <= 0) {
      durations[chatKey] = offSeconds;
      _enabledAtMs[chatKey] = 0;
    } else {
      durations[chatKey] = seconds;
      _enabledAtMs[chatKey] = DateTime.now().millisecondsSinceEpoch;
    }
    await _saveToDisk();

    final errorMessage = await _syncSettingToServer(
      chatKey,
      seconds <= 0 ? 0 : seconds,
    );
    if (errorMessage != null) {
      if (prevDuration != null) {
        durations[chatKey] = prevDuration;
      } else {
        durations.remove(chatKey);
      }
      if (prevEnabledAt != null) {
        _enabledAtMs[chatKey] = prevEnabledAt;
      } else {
        _enabledAtMs.remove(chatKey);
      }
      await _saveToDisk();
      Utils().fluttertoast(errorMessage);
    }
  }

  Future<String?> _syncSettingToServer(String chatKey, int seconds) async {
    try {
      final token = await _authToken();
      if (token == null || token.isEmpty) return null;
      final isGroup = chatKey.startsWith('group_');
      final rawId = chatKey.replaceFirst(RegExp(r'^(group_|private_)'), '');
      if (rawId.isEmpty) return null;
      final res = await http
          .put(
            Uri.parse('${ConstRes.aBaseUrl}api/chat/disappearing-setting'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'isGroup': isGroup,
              if (isGroup) 'groupId': int.tryParse(rawId) ?? rawId else 'peerUserId': rawId,
              'seconds': seconds,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        final serverEnabledAt = _parseTimestampMs(
          decoded?['data']?['enabledAtMs'] ?? decoded?['data']?['updatedAt'],
        );
        if (serverEnabledAt != null) {
          _enabledAtMs[chatKey] = seconds > 0 ? serverEnabledAt : 0;
          await _saveToDisk();
        }
        return null;
      }
      try {
        final decoded = jsonDecode(res.body);
        final msg = decoded?['message']?.toString().trim();
        if (msg != null && msg.isNotEmpty) return msg;
      } catch (_) {}
      return 'Failed to update disappearing messages';
    } catch (_) {
      return 'Network error updating disappearing messages';
    }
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

  /// Returns `true` if the message has an explicit [expiresAt] in the past,
  /// or if it was sent after disappearing messages was enabled for [chatKey]
  /// and its timer has elapsed. Legacy messages with no [expiresAt] and
  /// `enabledAt <= 0` are NEVER expired.
  bool isMessageExpired(
    String chatKey,
    dynamic timestamp, {
    dynamic expiresAt,
  }) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final expMs = _parseTimestampMs(expiresAt);
    if (expMs != null) {
      return nowMs >= expMs;
    }

    final secs = durations[chatKey] ?? days90Seconds;
    if (secs <= 0) return false;
    final enabledAt = _enabledAtMs[chatKey] ?? 0;
    final msgMs = _parseTimestampMs(timestamp);
    if (msgMs == null || enabledAt <= 0 || msgMs < enabledAt) return false;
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

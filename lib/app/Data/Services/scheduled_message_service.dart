import 'dart:async';
import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../Core/constant/const_res.dart';
import '../../Core/constant/pref_res.dart';
import '../../Core/util/app_log.dart';
import '../../Core/values/global.dart';
import 'Socket/Socket_Message_Services.dart';

/// Persisted scheduled text message for 1-to-1 private chat or group chat.
class ScheduledMessageItem {
  final String id;
  final String senderUserId;
  final bool isGroup;
  final int? groupId;
  final String receiverId;
  final String receiverName;
  final String content;
  final DateTime scheduledAt;
  final dynamic replyId;
  final String? replyMessage;
  final String? replyType;
  final String? replySender;
  final String status; // 'pending' | 'sent'
  final DateTime? sentAt;
  final bool syncedWithServer;

  const ScheduledMessageItem({
    required this.id,
    required this.senderUserId,
    this.isGroup = false,
    this.groupId,
    required this.receiverId,
    required this.receiverName,
    required this.content,
    required this.scheduledAt,
    this.replyId,
    this.replyMessage,
    this.replyType,
    this.replySender,
    this.status = 'pending',
    this.sentAt,
    this.syncedWithServer = false,
  });

  bool get isPending => status == 'pending';

  ScheduledMessageItem copyWith({
    String? status,
    DateTime? sentAt,
    bool? syncedWithServer,
  }) {
    return ScheduledMessageItem(
      id: id,
      senderUserId: senderUserId,
      isGroup: isGroup,
      groupId: groupId,
      receiverId: receiverId,
      receiverName: receiverName,
      content: content,
      scheduledAt: scheduledAt,
      replyId: replyId,
      replyMessage: replyMessage,
      replyType: replyType,
      replySender: replySender,
      status: status ?? this.status,
      sentAt: sentAt ?? this.sentAt,
      syncedWithServer: syncedWithServer ?? this.syncedWithServer,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderUserId': senderUserId,
        'isGroup': isGroup,
        if (groupId != null) 'groupId': groupId,
        'receiverId': receiverId,
        'receiverName': receiverName,
        'content': content,
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        'status': status,
        'syncedWithServer': syncedWithServer,
        if (sentAt != null) 'sentAt': sentAt!.toUtc().toIso8601String(),
        if (replyId != null) 'replyId': replyId,
        if (replyMessage != null) 'replyMessage': replyMessage,
        if (replyType != null) 'replyType': replyType,
        if (replySender != null) 'replySender': replySender,
      };

  factory ScheduledMessageItem.fromJson(Map<String, dynamic> json) {
    return ScheduledMessageItem(
      id: json['id']?.toString() ?? '',
      senderUserId: json['senderUserId']?.toString() ?? '',
      isGroup: json['isGroup'] == true,
      groupId: int.tryParse(json['groupId']?.toString() ?? ''),
      receiverId: json['receiverId']?.toString() ?? '',
      receiverName: json['receiverName']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      scheduledAt: DateTime.tryParse(json['scheduledAt']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
      status: json['status']?.toString() == 'sent' ? 'sent' : 'pending',
      sentAt: DateTime.tryParse(json['sentAt']?.toString() ?? '')?.toLocal(),
      syncedWithServer: json['syncedWithServer'] == true || json['serverId'] != null,
      replyId: json['replyId'],
      replyMessage: json['replyMessage']?.toString(),
      replyType: json['replyType']?.toString(),
      replySender: json['replySender']?.toString(),
    );
  }
}

/// Manages frontend-scheduled 1-to-1 text messages with SharedPreferences
/// persistence and automatic dispatch on timer / app resume.
class ScheduledMessageService extends GetxService with WidgetsBindingObserver {
  static ScheduledMessageService get instance {
    if (!Get.isRegistered<ScheduledMessageService>()) {
      return Get.put(ScheduledMessageService(), permanent: true);
    }
    return Get.find<ScheduledMessageService>();
  }

  static const String _storagePrefix = 'scheduled_private_messages_';

  final RxList<ScheduledMessageItem> items = <ScheduledMessageItem>[].obs;
  Timer? _nextTimer;
  bool _initialized = false;
  bool _processing = false;

  String get _currentUserId =>
      Global.storageServices.get(PrefConst.userId)?.toString() ?? '';

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ensureLoaded());
  }

  @override
  void onClose() {
    _nextTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(syncFromServer());
      unawaited(_processDueMessages());
    }
  }

  Future<void> ensureLoaded() async {
    if (_initialized) return;
    _initialized = true;
    await _loadFromDisk();
    unawaited(syncFromServer());
    await _processDueMessages();
  }

  Future<String?> _authToken() async {
    final fromStorage =
        Global.storageServices.get(PrefConst.STORAGE_USER_TOKEN_KEY)?.toString();
    if (fromStorage != null && fromStorage.isNotEmpty && fromStorage != 'null') {
      return fromStorage;
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY);
  }

  Future<void> syncFromServer() async {
    final uid = _currentUserId;
    if (uid.isEmpty || uid == 'null') return;
    try {
      final token = await _authToken();
      if (token == null || token.isEmpty) return;
      final res = await http
          .get(
            Uri.parse('${ConstRes.aBaseUrl}api/chat/scheduled-messages'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode < 200 || res.statusCode >= 300) return;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map || decoded['data'] is! List) return;

      final serverItems = <ScheduledMessageItem>[];
      for (final entry in decoded['data'] as List) {
        if (entry is Map) {
          serverItems.add(
            ScheduledMessageItem.fromJson(Map<String, dynamic>.from(entry))
                .copyWith(syncedWithServer: true),
          );
        }
      }
      // Keep any unsynced local-only pending items so nothing offline is lost
      final localUnsynced = items
          .where((e) => !e.syncedWithServer && e.isPending)
          .toList();
      final merged = <ScheduledMessageItem>[...serverItems, ...localUnsynced]
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      items.assignAll(merged);
      items.refresh();
      await _saveToDisk();
    } catch (e) {
      AppLog.d('⚠️ [ScheduledMessageService] syncFromServer error: $e');
    }
  }

  String _storageKey(String userId) => '$_storagePrefix$userId';

  Future<void> _loadFromDisk() async {
    final userId = _currentUserId;
    if (userId.isEmpty || userId == 'null') return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(userId));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final loaded = <ScheduledMessageItem>[];
      for (final entry in decoded) {
        if (entry is Map) {
          final item =
              ScheduledMessageItem.fromJson(Map<String, dynamic>.from(entry));
          if (item.id.isNotEmpty && item.content.isNotEmpty) {
            loaded.add(item);
          }
        }
      }
      loaded.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      items.assignAll(loaded);
    } catch (e) {
      AppLog.d('⚠️ [ScheduledMessageService] Load error: $e');
    }
  }

  Future<void> _saveToDisk() async {
    final userId = _currentUserId;
    if (userId.isEmpty || userId == 'null') return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode(items.map((e) => e.toJson()).toList());
      await prefs.setString(_storageKey(userId), payload);
    } catch (e) {
      AppLog.d('⚠️ [ScheduledMessageService] Save error: $e');
    }
  }

  List<ScheduledMessageItem> forPeer(String receiverId) {
    final uid = _currentUserId;
    return items
        .where((e) =>
            e.isPending &&
            !e.isGroup &&
            e.receiverId == receiverId &&
            (uid.isEmpty || e.senderUserId == uid))
        .toList();
  }

  List<ScheduledMessageItem> forGroup(int groupId) {
    final uid = _currentUserId;
    return items
        .where((e) =>
            e.isPending &&
            e.isGroup &&
            e.groupId == groupId &&
            (uid.isEmpty || e.senderUserId == uid))
        .toList();
  }

  /// Includes both pending and previously sent scheduled messages for this chat.
  List<ScheduledMessageItem> allForPeer(String receiverId) {
    final uid = _currentUserId;
    return items
        .where((e) =>
            !e.isGroup &&
            e.receiverId == receiverId &&
            (uid.isEmpty || e.senderUserId == uid))
        .toList();
  }

  /// Includes both pending and previously sent scheduled messages for this group.
  List<ScheduledMessageItem> allForGroup(int groupId) {
    final uid = _currentUserId;
    return items
        .where((e) =>
            e.isGroup &&
            e.groupId == groupId &&
            (uid.isEmpty || e.senderUserId == uid))
        .toList();
  }

  Future<ScheduledMessageItem> scheduleMessage({
    bool isGroup = false,
    int? groupId,
    required String receiverId,
    required String receiverName,
    required String content,
    required DateTime scheduledAt,
    dynamic replyId,
    String? replyMessage,
    String? replyType,
    String? replySender,
  }) async {
    await ensureLoaded();
    final clientId = 'sch_${DateTime.now().microsecondsSinceEpoch}';
    ScheduledMessageItem item = ScheduledMessageItem(
      id: clientId,
      senderUserId: _currentUserId,
      isGroup: isGroup,
      groupId: groupId,
      receiverId: receiverId,
      receiverName: receiverName,
      content: content.trim(),
      scheduledAt: scheduledAt,
      replyId: replyId,
      replyMessage: replyMessage,
      replyType: replyType,
      replySender: replySender,
      syncedWithServer: false,
    );

    try {
      final token = await _authToken();
      if (token != null && token.isNotEmpty) {
        final res = await http
            .post(
              Uri.parse('${ConstRes.aBaseUrl}api/chat/scheduled-messages'),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'clientScheduleId': clientId,
                'isGroup': isGroup,
                if (groupId != null) 'groupId': groupId,
                'receiverId': receiverId,
                'receiverName': receiverName,
                'content': content.trim(),
                'messageType': 'text',
                'scheduledAt': scheduledAt.toUtc().toIso8601String(),
                if (replyId != null) 'replyId': replyId,
                if (replyMessage != null) 'replyMessage': replyMessage,
                if (replyType != null) 'replyType': replyType,
                if (replySender != null) 'replySender': replySender,
              }),
            )
            .timeout(const Duration(seconds: 10));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final decoded = jsonDecode(res.body);
          if (decoded is Map && decoded['data'] is Map) {
            item = ScheduledMessageItem.fromJson(
              Map<String, dynamic>.from(decoded['data'] as Map),
            ).copyWith(syncedWithServer: true);
          }
        }
      }
    } catch (e) {
      AppLog.d('⚠️ [ScheduledMessageService] Server schedule fallback to local: $e');
    }

    items.add(item);
    items.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    items.refresh();
    await _saveToDisk();
    _armNextTimer();
    return item;
  }

  Future<void> cancelMessage(String id) async {
    final idx = items.indexWhere((e) => e.id == id);
    final wasServerSynced = idx != -1 && items[idx].syncedWithServer;
    items.removeWhere((e) => e.id == id);
    items.refresh();
    await _saveToDisk();
    _armNextTimer();

    if (wasServerSynced) {
      try {
        final token = await _authToken();
        if (token != null && token.isNotEmpty) {
          await http
              .delete(
                Uri.parse('${ConstRes.aBaseUrl}api/chat/scheduled-messages/$id'),
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
              )
              .timeout(const Duration(seconds: 10));
        }
      } catch (e) {
        AppLog.d('⚠️ [ScheduledMessageService] Server cancel error: $e');
      }
    }
  }

  Future<void> sendNow(String id) async {
    final idx = items.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final item = items[idx];
    items[idx] = item.copyWith(status: 'sent', sentAt: DateTime.now());
    items.refresh();
    await _saveToDisk();
    _armNextTimer();

    if (item.syncedWithServer) {
      try {
        final token = await _authToken();
        if (token != null && token.isNotEmpty) {
          final res = await http
              .post(
                Uri.parse('${ConstRes.aBaseUrl}api/chat/scheduled-messages/$id/send-now'),
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
              )
              .timeout(const Duration(seconds: 10));
          if (res.statusCode >= 200 && res.statusCode < 300) {
            return;
          }
        }
      } catch (e) {
        AppLog.d('⚠️ [ScheduledMessageService] Server sendNow fallback: $e');
      }
    }
    _dispatch(item);
  }

  void _armNextTimer() {
    _nextTimer?.cancel();
    // Only arm client-side timer for local-only items not synced with the server;
    // server-synced items are dispatched reliably by the backend even if phone is off.
    final pending = items.where((e) => e.isPending && !e.syncedWithServer).toList();
    if (pending.isEmpty) return;

    final next = pending.first;
    final diff = next.scheduledAt.difference(DateTime.now());
    final delay = diff.isNegative ? Duration.zero : diff;
    // Cap single Timer wait to 12 hours; re-arms cleanly for longer schedules.
    const maxWait = Duration(hours: 12);
    final effectiveDelay = delay > maxWait ? maxWait : delay;

    _nextTimer = Timer(effectiveDelay, () {
      unawaited(_processDueMessages());
    });
  }

  Future<void> _processDueMessages() async {
    if (_processing) return;
    _processing = true;
    try {
      final now = DateTime.now();
      final uid = _currentUserId;
      if (uid.isEmpty || uid == 'null') return;

      final due = items
          .where((e) =>
              e.isPending &&
              !e.syncedWithServer &&
              e.senderUserId == uid &&
              !e.scheduledAt.isAfter(now))
          .toList();
      if (due.isEmpty) {
        _armNextTimer();
        return;
      }

      for (final item in due) {
        final idx = items.indexWhere((e) => e.id == item.id);
        if (idx != -1) {
          items[idx] = item.copyWith(status: 'sent', sentAt: now);
        }
        _dispatch(item);
      }
      items.refresh();
      await _saveToDisk();
      _armNextTimer();
    } finally {
      _processing = false;
    }
  }

  void _dispatch(ScheduledMessageItem item) {
    try {
      final uid = _currentUserId;
      if (uid.isEmpty || uid == 'null') return;

      final sm = SocketMessageService.instance;
      if (item.isGroup && item.groupId != null) {
        final gid = item.groupId!;
        if (!sm.isSocketConnected) {
          sm.ensureChatSocket(ConstRes.socketUrl, userId: uid);
          Future.delayed(const Duration(milliseconds: 1200), () {
            if (sm.isSocketConnected) {
              sm.sendGroupMessage(
                groupId: gid,
                content: item.content,
                messageType: "text",
                clientMessageId: item.id,
                replyId: item.replyId,
                replyMessage: item.replyMessage,
                replyType: item.replyType,
                replySender: item.replySender,
              );
            }
          });
        } else {
          sm.sendGroupMessage(
            groupId: gid,
            content: item.content,
            messageType: "text",
            clientMessageId: item.id,
            replyId: item.replyId,
            replyMessage: item.replyMessage,
            replyType: item.replyType,
            replySender: item.replySender,
          );
        }
        AppLog.d(
          '⏰ [ScheduledMessageService] Dispatched scheduled group msg ${item.id} to group $gid',
        );
        return;
      }

      if (!sm.isPrivateChatSocketConnected) {
        sm.connectPrivateChat();
      }

      sm.sendPrivateMessage(
        receiverId: item.receiverId,
        content: item.content,
        messageType: "text",
        clientMessageId: item.id,
        replyId: item.replyId,
        replyMessage: item.replyMessage,
        replyType: item.replyType,
        replySender: item.replySender,
      );
      AppLog.d(
        '⏰ [ScheduledMessageService] Dispatched scheduled msg ${item.id} to ${item.receiverId}',
      );
    } catch (e) {
      AppLog.d('❌ [ScheduledMessageService] Dispatch error: $e');
    }
  }
}

import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/material.dart' show Color;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Services/active_chat_tracker.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';

/// WhatsApp-style per-conversation notification manager for Android & iOS.
///
/// Safe to invoke from BOTH the main isolate (`FirebaseMessaging.onMessage`)
/// and headless background isolates (`firebaseMessagingBackgroundHandler`,
/// `notificationTapBackground`).
class ChatNotificationManager {
  ChatNotificationManager._();

  static const String privateChannelId = 'chat_messages_channel_v1';
  static const String privateChannelName = 'Private Messages';
  static const String privateChannelDesc = 'Notifications for 1-on-1 chat messages';

  static const String groupChannelId = 'group_messages_channel_v1';
  static const String groupChannelName = 'Group Messages';
  static const String groupChannelDesc = 'Notifications for group chat messages';

  static const String highImportanceChannelId = 'high_importance_channel';

  static const String groupSummaryKey = 'com.fg.fgtracker.CHAT_MESSAGES';
  static const int groupSummaryNotifId = 90001;

  static const String replyActionId = 'CHAT_REPLY';
  static const String markReadActionId = 'CHAT_MARK_READ';
  static const String privateCategoryId = 'CHAT_MESSAGE';
  static const String groupCategoryId = 'GROUP_CHAT_MESSAGE';

  static const String _activeThreadsPrefKey = 'chat_notif_active_threads_v1';
  static const String _threadPrefix = 'chat_notif_thread_v1_';
  static const int _maxMessagesPerThread = 10;

  static const MethodChannel _nativeChannel =
      MethodChannel('fgtracker/active_chat');

  static bool _channelsCreated = false;

  /// Deterministic cross-isolate 32-bit FNV-1a notification ID (`100000..899999`).
  /// Never uses `String.hashCode` because Dart `hashCode` varies across VM runs.
  static int stableNotifId(String threadKey) {
    int hash = 0x811c9dc5;
    for (final unit in threadKey.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return 100000 + (hash % 800000);
  }

  static bool isChatPayload(Map<dynamic, dynamic> data) {
    final mod = (data['module'] ?? '').toString().trim().toLowerCase();
    if (mod.isNotEmpty) {
      return mod == 'chat' || mod == 'group_chat';
    }
    final screen =
        (data['screen_name'] ?? data['screenName'] ?? '').toString();
    final type = (data['type'] ?? '').toString().toUpperCase();
    return screen == 'chatScreen' ||
        screen == 'groupChatScreen' ||
        type == 'CHAT_MESSAGE';
  }

  static String resolveThreadKey(Map<dynamic, dynamic> data) {
    final explicit = (data['threadId'] ?? data['thread_id'])?.toString().trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;

    final screen =
        (data['screen_name'] ?? data['screenName'] ?? '').toString();
    final chatType = (data['chatType'] ?? '').toString().toLowerCase();
    final isGroup = screen == 'groupChatScreen' || chatType == 'group';

    if (isGroup) {
      final gid =
          (data['groupId'] ?? data['chatId'] ?? data['conversationId'] ?? '0')
              .toString();
      return 'chat_group_$gid';
    }
    final cid = (data['chatId'] ??
            data['conversationId'] ??
            _extractSenderId(data) ??
            '0')
        .toString();
    return 'chat_private_$cid';
  }

  static String? _extractSenderId(Map<dynamic, dynamic> data) {
    final direct = data['senderId']?.toString().trim();
    if (direct != null && direct.isNotEmpty && direct != 'null') return direct;
    try {
      final raw = data['memberData'];
      final decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is Map) {
        final id = (decoded['userId'] ?? decoded['id'])?.toString().trim();
        if (id != null && id.isNotEmpty && id != 'null') return id;
      }
    } catch (_) {}
    return null;
  }

  static String _extractSenderName(Map<dynamic, dynamic> data) {
    String dbName = (data['senderName'] ?? '').toString().trim();
    if (dbName == 'null') dbName = '';
    String phone = (data['senderPhone'] ??
            data['phone'] ??
            data['mobileNo'] ??
            data['MobileNo'] ??
            '')
        .toString()
        .trim();
    if (phone == 'null') phone = '';

    try {
      final raw = data['memberData'];
      final decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is Map) {
        if (dbName.isEmpty) {
          final name = (decoded['Name'] ?? decoded['name'])?.toString().trim();
          if (name != null && name.isNotEmpty && name != 'null') dbName = name;
        }
        if (phone.isEmpty) {
          final p = (decoded['MobileNo'] ??
                  decoded['mobileNo'] ??
                  decoded['phone'] ??
                  decoded['senderPhone'])
              ?.toString()
              .trim();
          if (p != null && p.isNotEmpty && p != 'null') phone = p;
        }
      }
    } catch (_) {}

    if (dbName.isEmpty) {
      final title = (data['title'] ?? '').toString().trim();
      if (title.isNotEmpty && title != 'null') dbName = title;
    }

    return ContactNameResolver.instance.resolve(
      phone: phone,
      dbName: dbName,
      fallback: 'New Message',
    );
  }

  static String _extractMessageBody(
    Map<dynamic, dynamic> data, {
    String? fallbackBody,
    bool isGroup = false,
    String senderName = '',
  }) {
    final rawBody = (data['rawBody'] ?? data['messageBody'])?.toString();
    if (rawBody != null && rawBody.trim().isNotEmpty) {
      return rawBody.trim();
    }
    String body = (fallbackBody ?? data['body'] ?? '').toString().trim();
    if (isGroup && senderName.isNotEmpty && body.startsWith('$senderName: ')) {
      body = body.substring(senderName.length + 2).trim();
    }
    return body.isNotEmpty ? body : 'New message';
  }

  static Future<void> ensureChannels([
    FlutterLocalNotificationsPlugin? plugin,
  ]) async {
    if (!Platform.isAndroid) return;
    if (_channelsCreated && plugin == null) return;
    try {
      final p = plugin ?? FlutterLocalNotificationsPlugin();
      final android = p.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return;

      const privateChannel = AndroidNotificationChannel(
        privateChannelId,
        privateChannelName,
        description: privateChannelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
        sound: RawResourceAndroidNotificationSound('recieve_notification'),
      );
      const groupChannel = AndroidNotificationChannel(
        groupChannelId,
        groupChannelName,
        description: groupChannelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
        sound: RawResourceAndroidNotificationSound('recieve_notification'),
      );

      await android.createNotificationChannel(privateChannel);
      await android.createNotificationChannel(groupChannel);
      _channelsCreated = true;
    } catch (e) {
      AppLog.d('[ChatNotificationManager] ensureChannels error: $e');
    }
  }

  /// Displays or stacks a WhatsApp-style Android `MessagingStyle` notification
  /// for the incoming chat payload. Suppresses self-sent and actively-open chats.
  static Future<void> handleIncomingPush(
    Map<String, dynamic> data, {
    String? fallbackTitle,
    String? fallbackBody,
    bool isBackgroundIsolate = false,
  }) async {
    if (!Platform.isAndroid) return;
    if (!isChatPayload(data)) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (isBackgroundIsolate) {
        await prefs.reload();
      }

      final myUserId = prefs.getString(PrefConst.userId)?.trim() ?? '';
      final myName = prefs.getString(PrefConst.userName)?.trim();
      final senderId = _extractSenderId(data) ?? '';

      // 1. Strict self-suppression
      if (myUserId.isNotEmpty && senderId == myUserId) {
        return;
      }

      final screen =
          (data['screen_name'] ?? data['screenName'] ?? '').toString();
      final chatType = (data['chatType'] ?? '').toString().toLowerCase();
      final isGroup = screen == 'groupChatScreen' || chatType == 'group';
      final groupId = (data['groupId'] ?? '').toString();
      final chatId =
          (data['chatId'] ?? data['conversationId'] ?? '').toString();

      // 2. Open-chat suppression when user is actively viewing this chat in foreground
      if (!isBackgroundIsolate &&
          ActiveChatTracker.isViewing(
            isGroup: isGroup,
            groupId: groupId,
            chatId: chatId,
            peerUserId: senderId,
          )) {
        return;
      }

      final plugin = FlutterLocalNotificationsPlugin();
      if (isBackgroundIsolate) {
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        await plugin.initialize(const InitializationSettings(android: androidInit));
      }
      await ensureChannels(plugin);

      final threadKey = resolveThreadKey(data);
      final notifId = stableNotifId(threadKey);
      final senderName = _extractSenderName(data);
      final groupName =
          (data['groupName'] ?? fallbackTitle ?? data['title'] ?? 'Group')
              .toString()
              .trim();
      final messageText = _extractMessageBody(
        data,
        fallbackBody: fallbackBody,
        isGroup: isGroup,
        senderName: senderName,
      );
      final tsMs = int.tryParse((data['timestamp'] ?? '').toString()) ??
          DateTime.now().millisecondsSinceEpoch;

      // 3. Stack messages per conversation in SharedPreferences
      final threadStorageKey = '$_threadPrefix$threadKey';
      final List<Map<String, dynamic>> storedMsgs = <Map<String, dynamic>>[];
      final existingRaw = prefs.getString(threadStorageKey);
      if (existingRaw != null && existingRaw.isNotEmpty) {
        try {
          final parsed = jsonDecode(existingRaw);
          if (parsed is List) {
            for (final item in parsed) {
              if (item is Map) storedMsgs.add(Map<String, dynamic>.from(item));
            }
          }
        } catch (_) {}
      }

      final msgIdStr = (data['messageId'] ?? '').toString();
      final isDuplicate = msgIdStr.isNotEmpty &&
          storedMsgs.any((m) => (m['messageId'] ?? '').toString() == msgIdStr);
      if (!isDuplicate) {
        storedMsgs.add(<String, dynamic>{
          'messageId': msgIdStr,
          'senderId': senderId,
          'senderName': senderName,
          'text': messageText,
          'ts': tsMs,
        });
      }
      while (storedMsgs.length > _maxMessagesPerThread) {
        storedMsgs.removeAt(0);
      }
      await prefs.setString(threadStorageKey, jsonEncode(storedMsgs));

      final conversationTitle =
          isGroup ? (groupName.isNotEmpty ? groupName : 'Group') : senderName;

      // Update active threads registry for summary notification
      final Map<String, dynamic> activeThreads = _readActiveThreads(prefs);
      activeThreads[threadKey] = <String, dynamic>{
        'title': conversationTitle,
        'summary': isGroup ? '$senderName: $messageText' : messageText,
        'count': storedMsgs.length,
        'ts': tsMs,
      };
      await prefs.setString(_activeThreadsPrefKey, jsonEncode(activeThreads));

      final mePerson = Person(
        name: (myName != null && myName.isNotEmpty) ? myName : 'You',
        key: myUserId.isNotEmpty ? myUserId : 'me',
      );
      final List<Message> styleMessages = storedMsgs.map((m) {
        final sId = (m['senderId'] ?? '').toString();
        final sName = (m['senderName'] ?? 'Message').toString();
        final text = (m['text'] ?? '').toString();
        final t = DateTime.fromMillisecondsSinceEpoch(
          int.tryParse((m['ts'] ?? '').toString()) ?? tsMs,
        );
        return Message(
          text,
          t,
          Person(
            name: sName,
            key: sId.isNotEmpty ? sId : sName,
            important: true,
          ),
        );
      }).toList();

      final style = MessagingStyleInformation(
        mePerson,
        conversationTitle: conversationTitle,
        groupConversation: isGroup,
        messages: styleMessages,
      );

      final normalizedPayload = Map<String, dynamic>.from(data);
      normalizedPayload['threadId'] = threadKey;
      normalizedPayload['chatType'] = isGroup ? 'group' : 'private';
      if (isGroup && groupId.isEmpty && chatId.isNotEmpty) {
        normalizedPayload['groupId'] = chatId;
      }

      const actions = <AndroidNotificationAction>[
        AndroidNotificationAction(
          replyActionId,
          'Reply',
          inputs: <AndroidNotificationActionInput>[
            AndroidNotificationActionInput(
              label: 'Type a reply...',
              allowFreeFormInput: true,
            ),
          ],
          showsUserInterface: false,
          cancelNotification: true,
          allowGeneratedReplies: true,
        ),
        AndroidNotificationAction(
          markReadActionId,
          'Mark as Read',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ];

      final androidDetails = AndroidNotificationDetails(
        isGroup ? groupChannelId : privateChannelId,
        isGroup ? groupChannelName : privateChannelName,
        channelDescription: isGroup ? groupChannelDesc : privateChannelDesc,
        importance: Importance.max,
        priority: Priority.max,
        color: const Color(0xFF5B4CF5),
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('recieve_notification'),
        enableVibration: true,
        styleInformation: style,
        groupKey: groupSummaryKey,
        setAsGroupSummary: false,
        tag: threadKey,
        number: storedMsgs.length,
        when: tsMs,
        showWhen: true,
        category: AndroidNotificationCategory.message,
        shortcutId: threadKey,
        actions: actions,
      );

      await plugin.show(
        notifId,
        conversationTitle,
        isGroup ? '$senderName: $messageText' : messageText,
        NotificationDetails(android: androidDetails),
        payload: jsonEncode(normalizedPayload),
      );

      // Update summary group notification when 2+ conversations have unread banners
      if (activeThreads.length >= 2) {
        int totalMsgs = 0;
        final List<String> lines = <String>[];
        for (final entry in activeThreads.values) {
          if (entry is Map) {
            totalMsgs += int.tryParse((entry['count'] ?? 1).toString()) ?? 1;
            final t = (entry['title'] ?? '').toString();
            final s = (entry['summary'] ?? '').toString();
            if (t.isNotEmpty || s.isNotEmpty) {
              lines.add(t.isNotEmpty ? '$t: $s' : s);
            }
          }
        }
        final summaryStyle = InboxStyleInformation(
          lines,
          contentTitle: '$totalMsgs new messages',
          summaryText: '${activeThreads.length} chats',
        );
        final summaryDetails = AndroidNotificationDetails(
          privateChannelId,
          privateChannelName,
          channelDescription: privateChannelDesc,
          importance: Importance.max,
          priority: Priority.high,
          color: const Color(0xFF5B4CF5),
          styleInformation: summaryStyle,
          groupKey: groupSummaryKey,
          setAsGroupSummary: true,
          groupAlertBehavior: GroupAlertBehavior.children,
          silent: true,
          autoCancel: true,
          number: totalMsgs,
        );
        await plugin.show(
          groupSummaryNotifId,
          '$totalMsgs new messages',
          'From ${activeThreads.length} chats',
          NotificationDetails(android: summaryDetails),
        );
      }
    } catch (e) {
      AppLog.d('[ChatNotificationManager] handleIncomingPush error: $e');
    }
  }

  /// Handles `CHAT_REPLY` and `CHAT_MARK_READ` actions from either foreground
  /// `onNotificationResponse` or background `notificationTapBackground`.
  /// Returns `true` if handled as a chat inline action.
  static Future<bool> handleActionResponse(NotificationResponse response) async {
    final action = (response.actionId ?? '').toUpperCase();
    if (action != replyActionId && action != markReadActionId) {
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();

      final rawPayload = response.payload ?? '';
      if (rawPayload.isEmpty) return true;
      final data = Map<String, dynamic>.from(jsonDecode(rawPayload));

      final threadKey = resolveThreadKey(data);
      final plugin = FlutterLocalNotificationsPlugin();
      await clearThread(threadKey, plugin: plugin, prefs: prefs);

      final token = prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY)?.trim() ?? '';
      if (token.isEmpty) return true;

      final screen =
          (data['screen_name'] ?? data['screenName'] ?? '').toString();
      final isGroup = screen == 'groupChatScreen' ||
          (data['chatType'] ?? '').toString().toLowerCase() == 'group';
      final groupId = (data['groupId'] ?? '').toString();
      final chatId =
          (data['chatId'] ?? data['conversationId'] ?? '').toString();
      final peerUserId = _extractSenderId(data) ?? '';
      final notificationId = (data['notificationId'] ?? '').toString();

      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };

      if (action == markReadActionId) {
        final body = jsonEncode(<String, dynamic>{
          'chatType': isGroup ? 'group' : 'private',
          if (isGroup && groupId.isNotEmpty) 'groupId': groupId,
          if (chatId.isNotEmpty) 'chatId': chatId,
          if (!isGroup && peerUserId.isNotEmpty) 'otherUserId': peerUserId,
        });
        await http
            .post(
              Uri.parse('${ConstRes.aBaseUrl}mark-read'),
              headers: headers,
              body: body,
            )
            .timeout(const Duration(seconds: 10));

        if (notificationId.isNotEmpty) {
          await http
              .put(
                Uri.parse('${ConstRes.aBaseUrl}markAsRead/$notificationId'),
                headers: headers,
              )
              .timeout(const Duration(seconds: 8))
              .catchError((_) => http.Response('', 200));
        }
        return true;
      }

      if (action == replyActionId) {
        final replyText = (response.input ?? '').trim();
        if (replyText.isEmpty) return true;

        final body = jsonEncode(<String, dynamic>{
          'chatType': isGroup ? 'group' : 'private',
          if (isGroup && groupId.isNotEmpty) 'groupId': groupId,
          if (chatId.isNotEmpty) 'chatId': chatId,
          if (!isGroup && peerUserId.isNotEmpty) 'receiverId': peerUserId,
          'content': replyText,
        });
        await http
            .post(
              Uri.parse('${ConstRes.aBaseUrl}quick-reply'),
              headers: headers,
              body: body,
            )
            .timeout(const Duration(seconds: 12));
        return true;
      }
    } catch (e) {
      AppLog.d('[ChatNotificationManager] handleActionResponse error: $e');
    }
    return true;
  }

  /// Dismisses tray notifications & stored thread messages for a specific chat
  /// when opening or reading that chat (WhatsApp parity across Android & iOS).
  static Future<void> clearForChat({
    bool isGroup = false,
    dynamic groupId,
    dynamic chatId,
    dynamic peerUserId,
  }) async {
    final keysToClear = <String>{};
    String? s(dynamic v) {
      final str = v?.toString().trim();
      return (str == null || str.isEmpty || str == 'null' || str == '0')
          ? null
          : str;
    }

    final g = s(groupId);
    final c = s(chatId);
    final p = s(peerUserId);

    if (isGroup && g != null) {
      keysToClear.add('chat_group_$g');
    } else {
      if (c != null) keysToClear.add('chat_private_$c');
      if (p != null) keysToClear.add('chat_private_$p');
    }

    if (keysToClear.isEmpty) return;

    for (final key in keysToClear) {
      await clearThread(key);
    }

    if (Platform.isIOS) {
      try {
        await _nativeChannel.invokeMethod('clearThread', <String, dynamic>{
          'threadIds': keysToClear.toList(),
        });
      } catch (_) {}
    }
  }

  static Future<void> clearThread(
    String threadKey, {
    FlutterLocalNotificationsPlugin? plugin,
    SharedPreferences? prefs,
  }) async {
    try {
      final sp = prefs ?? await SharedPreferences.getInstance();
      await sp.remove('$_threadPrefix$threadKey');
      final activeThreads = _readActiveThreads(sp);
      activeThreads.remove(threadKey);
      await sp.setString(_activeThreadsPrefKey, jsonEncode(activeThreads));

      if (Platform.isAndroid) {
        final p = plugin ?? FlutterLocalNotificationsPlugin();
        final nid = stableNotifId(threadKey);
        await p.cancel(nid, tag: threadKey);
        await p.cancel(nid);
        if (activeThreads.length < 2) {
          await p.cancel(groupSummaryNotifId);
        }
      }
    } catch (e) {
      AppLog.d('[ChatNotificationManager] clearThread error: $e');
    }
  }

  static Future<void> clearAll({int badgeCount = 0}) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final activeThreads = _readActiveThreads(sp);
      final plugin = FlutterLocalNotificationsPlugin();
      for (final key in activeThreads.keys) {
        await sp.remove('$_threadPrefix$key');
        if (Platform.isAndroid) {
          final nid = stableNotifId(key);
          await plugin.cancel(nid, tag: key);
          await plugin.cancel(nid);
        }
      }
      await sp.remove(_activeThreadsPrefKey);
      if (Platform.isAndroid) {
        await plugin.cancel(groupSummaryNotifId);
        if (badgeCount <= 0) {
          await plugin.cancelAll();
        }
      }
      if (Platform.isIOS) {
        await _nativeChannel.invokeMethod('clearAllChatNotifications', <String, dynamic>{
          'badgeCount': badgeCount,
        }).catchError((_) => null);
      }
    } catch (_) {}
  }

  static Future<void> setIosBadgeCount(int badgeCount) async {
    if (!Platform.isIOS) return;
    try {
      await _nativeChannel.invokeMethod('setBadgeCount', <String, dynamic>{
        'count': badgeCount < 0 ? 0 : badgeCount,
      });
    } catch (_) {}
  }

  static Map<String, dynamic> _readActiveThreads(SharedPreferences prefs) {
    final raw = prefs.getString(_activeThreadsPrefKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return <String, dynamic>{};
  }
}

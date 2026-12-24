import 'dart:io';
import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:fgtracker/app/modules/safe-kids/services/usage_and_history.dart';
import 'package:flutter/foundation.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Data/Repositories/usage_history_repo.dart';
import 'package:fgtracker/app/Model/GroupRes.dart';
import 'package:usage_stats/usage_stats.dart';

typedef GroupIdReader = int? Function(GroupsResData group);
typedef SharingEnabledReader = Future<bool> Function();
typedef CurrentAccountReader = Future<String?> Function();

class Shareusageactivity {
  Shareusageactivity();

  static bool _running = false;

  static const Set<String> _excludedPackages = {
    'android',
    'com.android.systemui',
    'com.android.settings',
  };

  String? _currentAccountId() {
    try {
      final raw = Global.storageServices.get(PrefConst.userId);

      if (raw == null) return null;

      final id = int.tryParse(raw.toString().trim());

      if (id == null || id <= 0) return null;

      return id.toString();
    } catch (_) {
      return null;
    }
  }

  Future<bool> hasUsagePermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }

    return await UsageStats.checkUsagePermission() == true;
  }

  Future<void> openUsagePermissionSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    await UsageStats.grantUsagePermission();
  }

  Future<void> initializeUsageData({
    required String deviceIanaTimezone,
    required String fcmToken,
    required GroupIdReader groupIdOf,
    required SharingEnabledReader isSharingEnabled,
    String? appVersion,
  }) async {
    final accountId = _currentAccountId();

    if (accountId == null || deviceIanaTimezone.trim().isEmpty) {
      return;
    }

    await getGroupData(
      accountKey: accountId,
      timezone: deviceIanaTimezone,
      fcmToken: fcmToken,
      appVersion: appVersion,
      groupIdOf: groupIdOf,
      isSharingEnabled: isSharingEnabled,
      currentAccount: () async => _currentAccountId(),
    );
  }

  Future<void> getGroupData({
    required String accountKey,
    required String timezone,
    required String fcmToken,
    required GroupIdReader groupIdOf,
    required SharingEnabledReader isSharingEnabled,
    required CurrentAccountReader currentAccount,
    String? appVersion,
  }) async {
    if (_running ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        accountKey.trim().isEmpty ||
        timezone.trim().isEmpty) {
      return;
    }

    _running = true;

    try {
      final allowed = await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      );

      if (!allowed) return;

      final result = await GroupRepo.getGroupData().timeout(
        const Duration(seconds: 10),
      );

      if (result.status != true) return;

      final groups = result.data?.groupData ?? <GroupsResData>[];

      for (final group in groups) {
        if (!await _canShare(
          accountKey: accountKey,
          isSharingEnabled: isSharingEnabled,
          currentAccount: currentAccount,
        )) {
          return;
        }

        if (group.isSafeKid != true || group.isCreator != false) {
          continue;
        }

        final groupId = groupIdOf(group);

        if (groupId == null || groupId <= 0) continue;

        try {
          await _shareForGroup(
            accountKey: accountKey,
            groupId: groupId,
            timezone: timezone,
            fcmToken: fcmToken,
            appVersion: appVersion,
            isSharingEnabled: isSharingEnabled,
            currentAccount: currentAccount,
          );
        } catch (_) {
          continue;
        }
      }
    } catch (_) {
      // Sync failures should not interrupt the application.
    } finally {
      _running = false;
    }
  }

  Future<void> _shareForGroup({
    required String accountKey,
    required int groupId,
    required String timezone,
    required String fcmToken,
    required SharingEnabledReader isSharingEnabled,
    required CurrentAccountReader currentAccount,
    String? appVersion,
  }) async {
    final deviceInfo = DeviceInfoPlugin();

    String deviceId = '';

    if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      deviceId = android.id;
    } else if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      deviceId = ios.identifierForVendor ?? '';
    }

    if (deviceId.isEmpty) return;

    if (!await _canShare(
      accountKey: accountKey,
      isSharingEnabled: isSharingEnabled,
      currentAccount: currentAccount,
    )) {
      return;
    }

    await UsageHistoryRepo.registerChildDevice(
      groupId: groupId,
      deviceId: deviceId,
      timezone: timezone,
      fcmToken: fcmToken,
      appVersion: appVersion,
    );

    final capturedAt = DateTime.now();

    final today = DateTime(
      capturedAt.year,
      capturedAt.month,
      capturedAt.day,
    );

    final yesterday = DateTime(
      today.year,
      today.month,
      today.day - 1,
    );

    for (final day in <DateTime>[yesterday, today]) {
      if (!await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      )) {
        return;
      }

      final nextDay = DateTime(
        day.year,
        day.month,
        day.day + 1,
      );

      final end = nextDay.isAfter(capturedAt) ? capturedAt : nextDay;

      final snapshot = await _buildSnapshot(
        start: day,
        end: end,
      );

      if (snapshot == null) continue;

      if (snapshot.apps.length > 200 || snapshot.sessions.length > 2000) {
        continue;
      }

      if (!await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      )) {
        return;
      }

      final syncResult = await UsageHistoryRepo.syncChildUsage(
        deviceId: deviceId,
        date: _formatDate(day),
        timezone: timezone,
        generatedAt: capturedAt.millisecondsSinceEpoch,
        apps: snapshot.apps,
        sessions: snapshot.sessions,
      );

      if (syncResult.ignored || !syncResult.missingIconsAvailable) {
        continue;
      }

      await _uploadMissingIcons(
        deviceId: deviceId,
        snapshot: snapshot,
        missingIcons: syncResult.missingIcons,
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      );
    }
  }

  Future<void> _uploadMissingIcons({
    required String deviceId,
    required UsageSnapshot snapshot,
    required List<String> missingIcons,
    required String accountKey,
    required SharingEnabledReader isSharingEnabled,
    required CurrentAccountReader currentAccount,
  }) async {
    if (missingIcons.isEmpty) return;

    final snapshotPackages = snapshot.apps
        .map((app) => app['packageName'])
        .whereType<String>()
        .toSet();

    final packages = missingIcons.where(snapshotPackages.contains).toSet();

    for (final packageName in packages) {
      if (!await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      )) {
        return;
      }

      try {
        final icon = await UsageStats.getAppIcon(packageName);

        if (icon == null || !_isValidIconHeader(icon)) {
          continue;
        }

        if (!await _canShare(
          accountKey: accountKey,
          isSharingEnabled: isSharingEnabled,
          currentAccount: currentAccount,
        )) {
          return;
        }

        await UsageHistoryRepo.uploadAppIcon(
          deviceId: deviceId,
          packageName: packageName,
          icon: icon,
        );
      } catch (_) {
        continue;
      }
    }
  }

  bool _isValidIconHeader(Uint8List bytes) {
    if (bytes.lengthInBytes < 33 || bytes.lengthInBytes > 102400) {
      return false;
    }

    const signature = <int>[
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
    ];

    for (var i = 0; i < signature.length; i++) {
      if (bytes[i] != signature[i]) return false;
    }

    if (bytes[12] != 73 ||
        bytes[13] != 72 ||
        bytes[14] != 68 ||
        bytes[15] != 82) {
      return false;
    }

    final width =
        (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];

    final height =
        (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];

    return width > 0 && height > 0 && width <= 512 && height <= 512;
  }

  Future<bool> _canShare({
    required String accountKey,
    required SharingEnabledReader isSharingEnabled,
    required CurrentAccountReader currentAccount,
  }) async {
    final current = await currentAccount();

    if (current == null || current.trim() != accountKey.trim()) {
      return false;
    }

    if (!await isSharingEnabled()) {
      return false;
    }

    return await hasUsagePermission();
  }

  Future<UsageSnapshot?> _buildSnapshot({
    required DateTime start,
    required DateTime end,
  }) async {
    if (!end.isAfter(start)) return null;

    final lookback = DateTime(
      start.year,
      start.month,
      start.day - 1,
    );

    final events = await UsageStats.queryEvents(lookback, end);

    if (events.isEmpty) return null;

    final ordered = <IndexedEvent>[];

    for (var index = 0; index < events.length; index++) {
      final event = events[index];

      final timestamp = int.tryParse(event.timeStamp ?? '');
      final type = int.tryParse(event.eventType ?? '');

      if (timestamp == null || type == null) continue;

      ordered.add(
        IndexedEvent(
          index: index,
          timestamp: timestamp,
          type: type,
          packageName: event.packageName,
          className: event.className,
        ),
      );
    }

    ordered.sort((a, b) {
      final comparison = a.timestamp.compareTo(b.timestamp);

      return comparison != 0 ? comparison : a.index.compareTo(b.index);
    });

    final dayStart = start.millisecondsSinceEpoch;
    final dayEnd = end.millisecondsSinceEpoch;

    final rawSessions = <Map<String, dynamic>>[];

    String? currentPackage;
    String? currentClass;
    int? currentStart;

    void closeCurrent(int eventTime) {
      final packageName = currentPackage;
      final startedAt = currentStart;

      if (packageName != null && startedAt != null) {
        final clippedStart = startedAt < dayStart ? dayStart : startedAt;

        final clippedEnd = eventTime > dayEnd ? dayEnd : eventTime;

        if (clippedEnd > clippedStart) {
          rawSessions.add({
            'packageName': packageName,
            'start': clippedStart,
            'end': clippedEnd,
          });
        }
      }

      currentPackage = null;
      currentClass = null;
      currentStart = null;
    }

    for (final event in ordered) {
      if (event.timestamp > dayEnd) break;

      final packageName = event.packageName?.trim() ?? '';

      switch (event.type) {
        case 1:
          if (packageName.isEmpty) break;

          if (currentPackage == packageName) {
            currentClass = event.className;
          } else {
            closeCurrent(event.timestamp);

            currentPackage = packageName;
            currentClass = event.className;
            currentStart = event.timestamp;
          }
          break;

        case 2:
          if (currentPackage != packageName) break;

          if (currentClass != null &&
              event.className != null &&
              currentClass != event.className) {
            break;
          }

          closeCurrent(event.timestamp);
          break;

        case 16:
        case 17:
        case 26:
          closeCurrent(event.timestamp);
          break;
      }
    }

    closeCurrent(dayEnd);

    if (rawSessions.isEmpty) return null;

    final packageNames =
        rawSessions.map((session) => session['packageName'] as String).toSet();

    final appNames = <String, String>{};
    final excludedPackages = <String>{};

    for (final packageName in packageNames) {
      if (_excludedPackages.contains(packageName)) {
        excludedPackages.add(packageName);
        continue;
      }

      final appInfo = await UsageStats.getAppInfo(packageName);

      if (appInfo == null) {
        throw StateError('Some app metadata is unavailable');
      }

      if (appInfo.isSystemApp) {
        excludedPackages.add(packageName);
        continue;
      }

      final label = appInfo.appName?.trim();

      appNames[packageName] =
          label == null || label.isEmpty ? packageName : label;
    }

    final sessions = rawSessions
        .where(
          (session) => !excludedPackages.contains(
            session['packageName'],
          ),
        )
        .toList();

    if (sessions.isEmpty) return null;

    final usedPackages =
        sessions.map((session) => session['packageName'] as String).toSet();

    final apps = usedPackages
        .map(
          (packageName) => <String, dynamic>{
            'packageName': packageName,
            'appName': appNames[packageName] ?? packageName,
          },
        )
        .toList();

    return UsageSnapshot(
      apps: apps,
      sessions: sessions,
    );
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}

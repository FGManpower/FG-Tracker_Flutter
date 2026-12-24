import 'dart:developer';
import 'dart:io';
import 'dart:math' hide log;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Data/Repositories/usage_history_repo.dart';
import 'package:fgtracker/app/Model/GroupRes.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:usage_stats/usage_stats.dart';

typedef GroupIdReader = int? Function(
    GroupsResData group,
    );

typedef SharingEnabledReader = Future<bool> Function();

typedef CurrentAccountReader = Future<String?> Function();

class Shareusageactivity {
  Shareusageactivity();

  static bool _running = false;

  static void _log(String stage, String message) {
    if (kDebugMode) {
      log('[UsageShare][$stage] $message', name: 'UsageShare');
    }
  }
  Future<void> initializeUsageData({
    required String deviceIanaTimezone,
    required String fcmToken,
    required GroupIdReader groupIdOf,
    required SharingEnabledReader isSharingEnabled,
    String? appVersion,
  }) async {
    _log('Initialize', 'Started; timezone=$deviceIanaTimezone, '
        'appVersion=$appVersion, fcmPresent=${fcmToken.trim().isNotEmpty}');
    final accountId = _currentAccountId();

    if (accountId == null) {
      _log('Initialize', 'User is not signed in');
      return;
    }

    if (deviceIanaTimezone.trim().isEmpty) {
      _log('Initialize', 'Device timezone is missing');
      return;
    }



    _log('Initialize', 'Account validated; starting group sync');
    await getGroupData(
      accountKey: accountId,
      timezone: deviceIanaTimezone,
      fcmToken: fcmToken,
      appVersion: appVersion,
      groupIdOf: groupIdOf,
      isSharingEnabled: isSharingEnabled,
      currentAccount: () async => _currentAccountId(),

    );
    _log('Initialize', 'Finished');
  }

  String? _currentAccountId() {
    try {
      final raw = Global.storageServices.get(
        PrefConst.userId,
      );

      if (raw == null) {
        _log('Account', 'Stored user ID is missing');
        return null;
      }

      final value = raw.toString().trim();
      final id = int.tryParse(value);

      if (id == null || id <= 0) {
        _log('Account', 'Stored user ID is invalid');
        return null;
      }

      return id.toString();
    } catch (error, stack) {
      _log('Account', 'Read failed: ${error.runtimeType}');
      if (kDebugMode) log('Account read failed', name: 'UsageShare', error: error.runtimeType, stackTrace: stack);
      return null;
    }
  }

  /// Checks Android Usage Access.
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



  /// Finds Safe Kids groups and sends usage for eligible groups.
  ///
  /// [accountKey] is used only to scope the locally stored device ID.
  /// The backend must still identify the child from the bearer token.
  ///
  /// [groupIdOf] must return the actual group ID field from GroupsResData.
  ///
  /// [isSharingEnabled] must check the child's current opt-in setting.
  ///
  /// [currentAccount] should return the currently signed-in user's ID.
  Future<void> getGroupData({
    required String accountKey,
    required String timezone,
    required String fcmToken,
    required GroupIdReader groupIdOf,
    required SharingEnabledReader isSharingEnabled,
    required CurrentAccountReader currentAccount,
    String? appVersion,
  }) async {
    if (_running) {
      _log('Groups', 'Skipped: sync already running');
      return;
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _log('Groups', 'Skipped: unsupported platform');
      return;
    }
    _log('Groups', 'Starting');
    if (accountKey.trim().isEmpty) {
      _log('Groups', 'No signed-in account');
      return;
    }

    if (timezone.trim().isEmpty) {
      _log('Groups', 'Device timezone is missing');
      return;
    }



    _running = true;

    try {
      final allowed = await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      );

      if (!allowed) {
        _log('Groups', 'Stopped: sharing not allowed');
        return;
      }

      _log('Groups', 'Fetching groups');
      final result = await GroupRepo.getGroupData().timeout(
        const Duration(seconds: 10),
      );

      if (result.status != true) {
        _log('Groups', 'Unable to load groups: status=${result.status}');
        return;
      }

      final groups = result.data?.groupData ?? <GroupsResData>[];
      _log('Groups', 'Fetched ${groups.length} groups');

      for (final group in groups) {
        _log('Groups', 'isSafeKid=${group.isSafeKid}, isCreator=${group.isCreator}');
        final stillAllowed = await _canShare(
          accountKey: accountKey,
          isSharingEnabled: isSharingEnabled,
          currentAccount: currentAccount,
        );

        if (!stillAllowed) {
          _log('Groups', 'Stopped: sharing no longer allowed');
          return;
        }

        // Important:
        // Use == false, not = false.
        if (group.isSafeKid == true && group.isCreator == false) {
          final groupId = groupIdOf(group);

          if (groupId == null || groupId <= 0) {
            _log('Groups', 'Invalid group ID');
            continue;
          }

          _log('Groups', 'Eligible groupId=$groupId');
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
          } catch (error) {
            // Avoid logging app names, tokens or the full response.
            _log('Groups', 'Group sync failed: ${error.runtimeType}');
          }
        } else {
          _log('Groups', 'Skipped: not a child Safe Kids group');
        }
      }
    } catch (error) {
      _log('Groups', 'Unable to complete sync: ${error.runtimeType}');
    } finally {
      _running = false;
      _log('Groups', 'Sync finished; running=false');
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
    _log('Device', 'Preparing device for groupId=$groupId');


    final deviceInfo = DeviceInfoPlugin();

    String deviceId = '';

    if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      deviceId = android.id;
    } else if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      deviceId = ios.identifierForVendor ?? '';
    }

    final canRegister = await _canShare(
      accountKey: accountKey,
      isSharingEnabled: isSharingEnabled,
      currentAccount: currentAccount,
    );

    if (!canRegister) {
      _log('Device', 'Registration skipped: sharing not allowed');
      return;
    }

    _log('Device', 'Registering child device');
    await UsageHistoryRepo.registerChildDevice(
      groupId: groupId,
      deviceId: deviceId,
      timezone: timezone,
      fcmToken: fcmToken,
      appVersion: appVersion,
    );

    _log('Device', 'Registration request completed');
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

    final dates = <DateTime>[
      yesterday,
      today,
    ];

    for (final day in dates) {
      _log('Snapshot', 'Processing date=${_formatDate(day)}');
      final allowed = await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      );

      if (!allowed) {
        _log('Snapshot', 'Stopped: sharing not allowed');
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

      // Empty event data can mean Android has no usable history.
      // Do not replace a previously uploaded day with an empty result.
      if (snapshot == null) {
        _log('Snapshot', 'No reliable snapshot; day not uploaded');
        continue;
      }

      if (snapshot.apps.length > 200 || snapshot.sessions.length > 2000) {
        _log('Snapshot', 'Snapshot exceeds backend limits; day not uploaded');
        continue;
      }

      final stillAllowed = await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      );

      if (!stillAllowed) {
        _log('Sync', 'Stopped: sharing no longer allowed');
        return;
      }

      _log('Sync', 'Submitting date=${_formatDate(day)}, '
          'apps=${snapshot.apps.length}, sessions=${snapshot.sessions.length}');
      await UsageHistoryRepo.syncChildUsage(
        deviceId: deviceId,
        date: _formatDate(day),
        timezone: timezone,
        generatedAt: capturedAt.millisecondsSinceEpoch,
        apps: snapshot.apps,
        sessions: snapshot.sessions,
      );

      _log('Sync', 'Request completed for date=${_formatDate(day)}');
    }
  }

  Future<bool> _canShare({
    required String accountKey,
    required SharingEnabledReader isSharingEnabled,
    required CurrentAccountReader currentAccount,
  }) async {
    final current = await currentAccount();

    if (current == null || current.trim() != accountKey.trim()) {
      _log('CanShare', 'Denied: account missing or changed');
      return false;
    }

    final enabled = await isSharingEnabled();
    _log('CanShare', 'Sharing enabled=$enabled');
    if (!enabled) {
      _log('CanShare', 'Denied: sharing disabled');
      return false;
    }

    final permission = await hasUsagePermission();
    _log('CanShare', 'Allowed=$permission');
    return permission;
  }

  Future<String> _getDeviceId({
    required String accountKey,
    required int groupId,
  }) async {

    final preferences = await SharedPreferences.getInstance();

    final storageKey = 'kidsafe_usage_device_${accountKey}_$groupId';

    final existing = preferences.getString(storageKey);

    if (existing != null && existing.trim().isNotEmpty) {
      _log('Device', 'Existing device ID found');
      return existing;
    }

    _log('Device', 'Creating new device ID');
    final random = Random.secure();

    final value = List<int>.generate(
      16,
          (_) => random.nextInt(256),
    )
        .map(
          (number) => number.toRadixString(16).padLeft(2, '0'),
    )
        .join();

    final deviceId = 'usage_$value';

    final saved = await preferences.setString(
      storageKey,
      deviceId,
    );

    if (!saved) {
      throw StateError(
        'Unable to save child device ID',
      );
    }

    _log('Device', 'New device ID saved');
    return deviceId;
  }

  Future<_UsageSnapshot?> _buildSnapshot({
    required DateTime start,
    required DateTime end,
  }) async {
    _log('Snapshot', 'Building snapshot start=$start end=$end');
    if (!end.isAfter(start)) {
      _log('Snapshot', 'Invalid time range');
      return null;
    }

    // Read the previous local day as lookback so an app that was
    // already active at midnight can be included where events exist.
    final lookback = DateTime(
      start.year,
      start.month,
      start.day - 1,
    );

    final events = await UsageStats.queryEvents(
      lookback,
      end,
    );

    _log('Events', 'Query returned ${events.length} events');
    if (events.isEmpty) {
      _log('Events', 'No events available');
      return null;
    }

    final ordered = <_IndexedEvent>[];
    int invalidEvents = 0;

    for (var index = 0; index < events.length; index++) {
      final event = events[index];

      final timestamp = int.tryParse(
        event.timeStamp ?? '',
      );

      final type = int.tryParse(
        event.eventType ?? '',
      );

      if (timestamp == null || type == null) {
        invalidEvents++;
        continue;
      }

      ordered.add(
        _IndexedEvent(
          index: index,
          timestamp: timestamp,
          type: type,
          packageName: event.packageName,
          className: event.className,
        ),
      );
    }

    _log('Events', 'Valid=${ordered.length}, invalid=$invalidEvents');
    final eventTypeCounts = <int, int>{};
    for (final event in ordered) {
      eventTypeCounts.update(event.type, (count) => count + 1, ifAbsent: () => 1);
    }
    _log('Events', 'Event type counts=$eventTypeCounts');
    ordered.sort((a, b) {
      final timeOrder = a.timestamp.compareTo(b.timestamp);

      if (timeOrder != 0) {
        return timeOrder;
      }

      return a.index.compareTo(b.index);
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
      if (event.timestamp > dayEnd) {
        break;
      }

      final packageName = event.packageName?.trim() ?? '';

      switch (event.type) {
      // ACTIVITY_RESUMED / MOVE_TO_FOREGROUND
        case 1:
          if (packageName.isEmpty) {
            break;
          }

          if (currentPackage == packageName) {
            currentClass = event.className;
          } else {
            closeCurrent(event.timestamp);
            currentPackage = packageName;
            currentClass = event.className;
            currentStart = event.timestamp;
          }

          break;

      // ACTIVITY_PAUSED / MOVE_TO_BACKGROUND
        case 2:
          if (currentPackage != packageName) {
            break;
          }

          // Ignore a pause from another activity of the same app
          // when Android provides both activity names.
          if (currentClass != null &&
              event.className != null &&
              currentClass != event.className) {
            break;
          }

          closeCurrent(event.timestamp);
          break;

      // SCREEN_NON_INTERACTIVE, KEYGUARD_SHOWN,
      // DEVICE_SHUTDOWN.
        case 16:
        case 17:
        case 26:
          closeCurrent(event.timestamp);
          break;
      }
    }

    closeCurrent(dayEnd);

    _log('Snapshot', 'Raw sessions=${rawSessions.length}');
    if (rawSessions.isEmpty) {
      _log('Snapshot', 'No usable sessions reconstructed');
      return null;
    }

    final packageNames = rawSessions
        .map(
          (session) => session['packageName'] as String,
    )
        .toSet();

    _log('Snapshot', 'Unique packages=${packageNames.length}');
    final appNames = <String, String>{};
    final excludedPackages = <String>{};

    for (final packageName in packageNames) {
      if (_excludedPackages.contains(packageName)) {
        excludedPackages.add(packageName);
        continue;
      }

      final appInfo = await UsageStats.getAppInfo(packageName);

      // Without metadata, do not guess whether an app is a
      // system/launcher app. Skip this snapshot instead.
      if (appInfo == null) {
        _log('Snapshot', 'App metadata unavailable; aborting snapshot');
        throw StateError(
          'Some app metadata is unavailable',
        );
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

    _log('Snapshot', 'Excluded packages=${excludedPackages.length}, '
        'remaining sessions=${sessions.length}');
    if (sessions.isEmpty) {
      _log('Snapshot', 'No sessions after filtering');
      return null;
    }

    final usedPackages = sessions
        .map(
          (session) => session['packageName'] as String,
    )
        .toSet();

    final apps = usedPackages
        .map(
          (packageName) => <String, dynamic>{
        'packageName': packageName,
        'appName': appNames[packageName] ?? packageName,
      },
    )
        .toList();

    _log('Snapshot', 'Ready: apps=${apps.length}, sessions=${sessions.length}');
    return _UsageSnapshot(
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

  static const Set<String> _excludedPackages = {
    'android',
    'com.android.systemui',
    'com.android.settings',
  };
}

class _IndexedEvent {
  const _IndexedEvent({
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

class _UsageSnapshot {
  const _UsageSnapshot({
    required this.apps,
    required this.sessions,
  });

  final List<Map<String, dynamic>> apps;
  final List<Map<String, dynamic>> sessions;
}

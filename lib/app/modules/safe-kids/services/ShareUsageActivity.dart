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

  static const String _logTag = '[Shareusageactivity]';

  void _log(String message) {
    if (kDebugMode) debugPrint('$_logTag $message');
  }

  void _logError(String operation, Object error, [StackTrace? stackTrace]) {
    if (!kDebugMode) return;
    debugPrint('$_logTag ERROR in $operation: $error');
    if (stackTrace != null) debugPrintStack(stackTrace: stackTrace);
  }

  static const Set<String> _excludedPackages = {
    'android',
    'com.android.systemui',
    'com.android.settings',
  };

  String? _currentAccountId() {
    try {
      final raw = Global.storageServices.get(PrefConst.userId);

      if (raw == null) {
        _log('No saved account ID found.');
        return null;
      }

      final id = int.tryParse(raw.toString().trim());

      if (id == null || id <= 0) {
        _log('Saved account ID is invalid.');
        return null;
      }

      _log('Account ID loaded successfully.');
      return id.toString();
    } catch (error, stackTrace) {
      _logError('_currentAccountId', error, stackTrace);
      return null;
    }
  }

  Future<bool> hasUsagePermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _log('Usage permission check skipped: platform is not Android.');
      return false;
    }

    final granted = await UsageStats.checkUsagePermission() == true;
    _log('Usage permission status: $granted');
    return granted;
  }

  Future<void> openUsagePermissionSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _log('Opening usage settings skipped: platform is not Android.');
      return;
    }

    _log('Opening Android usage access settings.');
    await UsageStats.grantUsagePermission();
    _log('Usage access settings request completed.');
  }

  Future<void> initializeUsageData({
    required String deviceIanaTimezone,
    required String fcmToken,
    required GroupIdReader groupIdOf,
    required SharingEnabledReader isSharingEnabled,
    String? appVersion,
  }) async {
    _log('initializeUsageData started.');
    final accountId = _currentAccountId();

    if (accountId == null || deviceIanaTimezone.trim().isEmpty) {
      _log(
          'Initialization stopped: account ID or timezone is missing/invalid.');
      return;
    }

    _log('Initialization validated; starting group usage sync.');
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
      _log(
          'Group sync skipped: already running, unsupported platform, or required input missing.');
      return;
    }

    _running = true;
    _log('Group sync started.');

    try {
      final allowed = await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      );

      if (!allowed) {
        _log('Group sync stopped: sharing conditions are not satisfied.');
        return;
      }

      _log('Fetching groups from GroupRepo.');
      final result = await GroupRepo.getGroupData().timeout(
        const Duration(seconds: 10),
      );

      if (result.status != true) {
        _log('Group fetch returned unsuccessful status.');
        return;
      }

      final groups = result.data?.groupData ?? <GroupsResData>[];
      _log('Group fetch completed. Groups received: ${groups.length}.');

      for (final group in groups) {
        if (!await _canShare(
          accountKey: accountKey,
          isSharingEnabled: isSharingEnabled,
          currentAccount: currentAccount,
        )) {
          _log('Group iteration stopped: sharing conditions changed.');
          return;
        }

        if (group.isSafeKid != true || group.isCreator != false) {
          _log('Skipping group: it is not a child Safe-Kids group.');
          continue;
        }

        final groupId = groupIdOf(group);

        if (groupId == null || groupId <= 0) {
          _log('Skipping Safe-Kids group because its group ID is invalid.');
          continue;
        }

        _log('Starting usage sync for groupId=$groupId.');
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
        } catch (error, stackTrace) {
          _logError('group sync for groupId=$groupId', error, stackTrace);
          continue;
        }
      }
    } catch (error, stackTrace) {
      _logError('getGroupData', error, stackTrace);
// Sync failures should not interrupt the application.
    } finally {
      _running = false;
      _log('Group sync finished; running flag reset.');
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
    _log(
        'Preparing child device registration and usage sync for groupId=$groupId.');
    final deviceInfo = DeviceInfoPlugin();

    String deviceId = '';

    if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      deviceId = android.id;
    } else if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      deviceId = ios.identifierForVendor ?? '';
    }

    if (deviceId.isEmpty) {
      _log('Device registration skipped: device identifier is unavailable.');
      return;
    }
    _log('Device identifier obtained (value intentionally not logged).');

    if (!await _canShare(
      accountKey: accountKey,
      isSharingEnabled: isSharingEnabled,
      currentAccount: currentAccount,
    )) {
      _log(
          'Device registration stopped: sharing conditions are not satisfied.');
      return;
    }

    _log('Registering child device for groupId=$groupId.');
    await UsageHistoryRepo.registerChildDevice(
      groupId: groupId,
      deviceId: deviceId,
      timezone: timezone,
      fcmToken: fcmToken,
      appVersion: appVersion,
    );
    _log('Child device registration completed for groupId=$groupId.');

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

    _log('Preparing usage snapshots for yesterday and today.');
    for (final day in <DateTime>[yesterday, today]) {
      if (!await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      )) {
        _log('Daily sync stopped: sharing conditions changed.');
        return;
      }

      final nextDay = DateTime(
        day.year,
        day.month,
        day.day + 1,
      );

      final end = nextDay.isAfter(capturedAt) ? capturedAt : nextDay;

      _log('Building usage snapshot for ${_formatDate(day)}.');
      final snapshot = await _buildSnapshot(
        start: day,
        end: end,
      );

      if (snapshot == null) {
        _log('No usage snapshot available for ${_formatDate(day)}.');
        continue;
      }
      _log(
          'Snapshot built for ${_formatDate(day)}: ${snapshot.apps.length} apps, ${snapshot.sessions.length} sessions.');

      if (snapshot.apps.length > 200 || snapshot.sessions.length > 2000) {
        _log(
            'Snapshot skipped for ${_formatDate(day)}: configured app/session limit exceeded.');
        continue;
      }

      if (!await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      )) {
        _log(
            'Usage upload stopped: sharing conditions changed before API call.');
        return;
      }

      _log('Uploading usage data for ${_formatDate(day)}.');
      final syncResult = await UsageHistoryRepo.syncChildUsage(
        deviceId: deviceId,
        date: _formatDate(day),
        timezone: timezone,
        generatedAt: capturedAt.millisecondsSinceEpoch,
        apps: snapshot.apps,
        sessions: snapshot.sessions,
      );

      _log(
          'Usage sync response for ${_formatDate(day)}: ignored=${syncResult.ignored}, missingIconsAvailable=${syncResult.missingIconsAvailable}, missingIcons=${syncResult.missingIcons.length}.');
      if (syncResult.ignored || !syncResult.missingIconsAvailable) {
        _log('Missing icon upload skipped for ${_formatDate(day)}.');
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
    if (missingIcons.isEmpty) {
      _log('No missing app icons to upload.');
      return;
    }
    _log('Starting missing app icon upload. Count: ${missingIcons.length}.');

    final snapshotPackages = snapshot.apps
        .map((app) => app['packageName'])
        .whereType<String>()
        .toSet();

    final packages = missingIcons.where(snapshotPackages.contains).toSet();

    _log('Validated missing app icon packages: ${packages.length}.');
    for (final packageName in packages) {
      if (!await _canShare(
        accountKey: accountKey,
        isSharingEnabled: isSharingEnabled,
        currentAccount: currentAccount,
      )) {
        _log('Icon upload stopped: sharing conditions changed.');
        return;
      }

      try {
        _log('Fetching app icon for package=$packageName.');
        final icon = await UsageStats.getAppIcon(packageName);

        if (icon == null || !_isValidIconHeader(icon)) {
          _log(
              'Skipping invalid or unavailable icon for package=$packageName.');
          continue;
        }

        if (!await _canShare(
          accountKey: accountKey,
          isSharingEnabled: isSharingEnabled,
          currentAccount: currentAccount,
        )) {
          _log(
              'Icon upload cancelled before API call for package=$packageName.');
          return;
        }

        _log('Uploading app icon for package=$packageName.');
        await UsageHistoryRepo.uploadAppIcon(
          deviceId: deviceId,
          packageName: packageName,
          icon: icon,
        );
        _log('App icon upload completed for package=$packageName.');
      } catch (error, stackTrace) {
        _logError(
            'app icon upload for package=$packageName', error, stackTrace);
        continue;
      }
    }
  }

  bool _isValidIconHeader(Uint8List bytes) {
    if (bytes.lengthInBytes < 33 || bytes.lengthInBytes > 102400) {
      _log(
          'Icon rejected: byte length outside allowed range (${bytes.lengthInBytes}).');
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
      if (bytes[i] != signature[i]) {
        _log('Icon rejected: PNG signature is invalid.');
        return false;
      }
    }

    if (bytes[12] != 73 ||
        bytes[13] != 72 ||
        bytes[14] != 68 ||
        bytes[15] != 82) {
      _log('Icon rejected: PNG IHDR header is invalid.');
      return false;
    }

    final width =
        (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];

    final height =
        (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];

    final valid = width > 0 && height > 0 && width <= 512 && height <= 512;
    if (!valid) _log('Icon rejected: invalid dimensions ${width}x$height.');
    return valid;
  }

  Future<bool> _canShare({
    required String accountKey,
    required SharingEnabledReader isSharingEnabled,
    required CurrentAccountReader currentAccount,
  }) async {
    final current = await currentAccount();

    if (current == null || current.trim() != accountKey.trim()) {
      _log(
          'Sharing check failed: current account does not match the sync account.');
      return false;
    }

    if (!await isSharingEnabled()) {
      _log('Sharing check failed: child sharing toggle is disabled.');
      return false;
    }

    final permissionGranted = await hasUsagePermission();
    if (!permissionGranted)
      _log('Sharing check failed: usage access permission is not granted.');
    return permissionGranted;
  }

  Future<UsageSnapshot?> _buildSnapshot({
    required DateTime start,
    required DateTime end,
  }) async {
    if (!end.isAfter(start)) {
      _log('Snapshot skipped: end time is not after start time.');
      return null;
    }

    final lookback = DateTime(
      start.year,
      start.month,
      start.day - 1,
    );

    _log('Querying Android usage events from $lookback to $end.');
    final events = await UsageStats.queryEvents(lookback, end);

    if (events.isEmpty) {
      _log('Android usage query returned no events.');
      return null;
    }
    _log('Android usage events received: ${events.length}.');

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

    if (rawSessions.isEmpty) {
      _log('Snapshot contains no app sessions after event processing.');
      return null;
    }
    _log('Raw usage sessions generated: ${rawSessions.length}.');

    final packageNames =
        rawSessions.map((session) => session['packageName'] as String).toSet();

    final appNames = <String, String>{};
    final excludedPackages = <String>{};

    for (final packageName in packageNames) {
      if (_excludedPackages.contains(packageName)) {
        excludedPackages.add(packageName);
        continue;
      }

      try {
        final appInfo = await UsageStats.getAppInfo(packageName);

        if (appInfo == null) {
          _log(
            'App metadata unavailable for package=$packageName. '
            'Skipping this package and continuing with the next one.',
          );
          excludedPackages.add(packageName);
          continue;
        }

        if (appInfo.isSystemApp) {
          _log('System app excluded from usage snapshot: $packageName.');
          excludedPackages.add(packageName);
          continue;
        }

        final label = appInfo.appName?.trim();

// Keep the package even if Android does not provide its app label.
        appNames[packageName] =
            label == null || label.isEmpty ? packageName : label;
      } catch (error, stackTrace) {
        _logError('getAppInfo for package=$packageName', error, stackTrace);
        _log(
          'Skipping package=$packageName because app metadata lookup failed.',
        );
        excludedPackages.add(packageName);
        continue;
      }
    }

    final sessions = rawSessions
        .where(
          (session) => !excludedPackages.contains(
            session['packageName'],
          ),
        )
        .toList();

    if (sessions.isEmpty) {
      _log('Snapshot contains no eligible non-system app sessions.');
      return null;
    }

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

    _log(
        'Final snapshot ready: ${apps.length} apps, ${sessions.length} sessions.');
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

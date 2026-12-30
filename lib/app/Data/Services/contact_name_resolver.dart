import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:fgtracker/app/Data/Services/phone_normalizer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// WhatsApp-style shared contact name resolver.
///
/// Name priority:
/// 1. Name saved in this phone's contacts (matched via E.164 / normalized keys)
/// 2. Otherwise, name from our DB ([dbName])
/// 3. Otherwise, formatted mobile number ([phone])
class ContactNameResolver {
  ContactNameResolver._();

  static final ContactNameResolver instance = ContactNameResolver._();

  static const String _prefsKey = 'contact_name_cache_v1';
  static const MethodChannel _appGroupChannel = MethodChannel(
    'com.fgtracker/app_group_contacts',
  );

  /// Increments whenever the local contact cache changes (load, refresh, clear).
  final RxInt version = 0.obs;

  Map<String, String> _lookupMap = <String, String>{};
  bool _loadedFromPrefs = false;
  bool _listenerRegistered = false;
  Future<void>? _inFlightRefresh;
  DateTime? _lastRefreshAt;

  static const Duration _minRefreshGap = Duration(seconds: 20);

  /// Loads persisted contact-name map from SharedPreferences (safe in
  /// background/terminated FCM isolates without requesting permissions).
  Future<void> ensureLoadedForBackground() async {
    if (_loadedFromPrefs && _lookupMap.isNotEmpty) return;
    await _loadFromPrefs();
  }

  /// Initializes the resolver on app start: loads local cache immediately and
  /// triggers a non-blocking refresh if contacts permission is already granted.
  Future<void> init() async {
    await _loadFromPrefs();
    unawaited(refresh(force: false, requestPermission: false));
  }

  void _registerContactsListener() {
    if (_listenerRegistered) return;
    _listenerRegistered = true;
    try {
      FlutterContacts.addListener(() {
        unawaited(refresh(force: true, requestPermission: false));
      });
    } catch (_) {
      _listenerRegistered = false;
    }
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _lookupMap = decoded.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          );
          _loadedFromPrefs = true;
          version.value++;
          return;
        }
      }
      _loadedFromPrefs = true;
    } catch (_) {}
  }

  Future<void> _saveToPrefs(Map<String, String> map) async {
    try {
      final jsonStr = jsonEncode(map);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonStr);
      if (Platform.isIOS) {
        try {
          await _appGroupChannel.invokeMethod('saveContactCache', {
            'json': jsonStr,
          });
        } catch (_) {}
      }
    } catch (_) {}
  }

  /// Refreshes the local contact-name cache from the device phonebook without
  /// blocking the UI. If permission is denied or revoked, clears the saved
  /// phonebook map so lookups fall back cleanly to DB names.
  Future<void> refresh({
    bool force = false,
    bool requestPermission = false,
  }) async {
    if (_inFlightRefresh != null) {
      return _inFlightRefresh;
    }
    if (!force &&
        _lastRefreshAt != null &&
        DateTime.now().difference(_lastRefreshAt!) < _minRefreshGap) {
      return;
    }

    final completer = Completer<void>();
    _inFlightRefresh = completer.future;

    try {
      PermissionStatus status = await Permission.contacts.status.timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );

      if (!status.isGranted &&
          !status.isLimited &&
          requestPermission &&
          !status.isPermanentlyDenied &&
          !status.isRestricted) {
        status = await Permission.contacts.request().timeout(
              const Duration(seconds: 30),
              onTimeout: () => PermissionStatus.denied,
            );
      }

      if (!status.isGranted && !status.isLimited) {
        // Permission denied or revoked: fall back to DB names.
        if (_lookupMap.isNotEmpty) {
          await clearCache();
        }
        _lastRefreshAt = DateTime.now();
        return;
      }

      // Register the native contacts observer only after permission is granted
      // so Android doesn't throw SecurityException on the EventChannel.
      _registerContactsListener();

      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withThumbnail: false,
      ).timeout(const Duration(seconds: 10));

      final entries = <({String name, List<String> phones})>[
        for (final c in contacts)
          if (c.phones.isNotEmpty && c.displayName.trim().isNotEmpty)
            (
              name: c.displayName.trim(),
              phones: [
                for (final p in c.phones)
                  if (p.number.trim().isNotEmpty) p.number.trim(),
              ],
            ),
      ];

      final Map<String, String> built = entries.length >= 100
          ? await Isolate.run(() => _buildLookupMap(entries))
          : _buildLookupMap(entries);

      _lookupMap = built;
      _loadedFromPrefs = true;
      _lastRefreshAt = DateTime.now();
      version.value++;
      unawaited(_saveToPrefs(built));
    } catch (_) {
      // Keep existing cached map on transient read error.
    } finally {
      _inFlightRefresh = null;
      if (!completer.isCompleted) completer.complete();
    }
  }

  /// Updates the in-memory + persisted map directly from already-fetched
  /// [FlutterContacts] entries (avoids duplicate phonebook reads).
  Future<void> ingestContacts(List<Contact> contacts) async {
    final entries = <({String name, List<String> phones})>[
      for (final c in contacts)
        if (c.phones.isNotEmpty && c.displayName.trim().isNotEmpty)
          (
            name: c.displayName.trim(),
            phones: [
              for (final p in c.phones)
                if (p.number.trim().isNotEmpty) p.number.trim(),
            ],
          ),
    ];

    final Map<String, String> built = entries.length >= 100
        ? await Isolate.run(() => _buildLookupMap(entries))
        : _buildLookupMap(entries);

    _lookupMap = built;
    _loadedFromPrefs = true;
    _lastRefreshAt = DateTime.now();
    version.value++;
    unawaited(_saveToPrefs(built));
  }

  /// Looks up a saved phonebook name by [phone] and optional [countryCode].
  String? lookupSavedName(String? phone, {String? countryCode}) {
    final raw = phone?.trim() ?? '';
    if (raw.isEmpty || _lookupMap.isEmpty) return null;

    final keys = PhoneNormalizer.lookupKeys(
      raw,
      countryCode: countryCode,
    );
    for (final k in keys) {
      final hit = _lookupMap[k];
      if (hit != null && hit.isNotEmpty) return hit;
    }

    final normalized = PhoneNormalizer.normalize(
      raw,
      countryCode: countryCode,
    );
    if (normalized.isNotEmpty) {
      final hit = _lookupMap[normalized];
      if (hit != null && hit.isNotEmpty) return hit;
    }
    return null;
  }

  /// Resolves a user's display name following WhatsApp priority:
  /// 1. Saved phonebook contact name (for [phone])
  /// 2. Database name ([dbName])
  /// 3. Formatted mobile number ([phone])
  /// 4. [fallback]
  String resolve({
    String? phone,
    String? countryCode,
    String? dbName,
    String? fallback,
  }) {
    // 1. Saved contact name on this device
    final saved = lookupSavedName(phone, countryCode: countryCode);
    if (saved != null && saved.isNotEmpty) {
      return saved;
    }

    // 2. DB name (unless empty / placeholder / bare phone digits)
    final cleanDb = dbName?.trim() ?? '';
    if (cleanDb.isNotEmpty &&
        cleanDb.toLowerCase() != 'null' &&
        cleanDb.toLowerCase() != 'undefined' &&
        cleanDb != 'Unknown User' &&
        cleanDb != 'User' &&
        cleanDb != 'Someone') {
      if (RegExp(r'^\+?[0-9\s\-()]{7,18}$').hasMatch(cleanDb)) {
        final savedFromDbDigits = lookupSavedName(
          cleanDb,
          countryCode: countryCode,
        );
        if (savedFromDbDigits != null && savedFromDbDigits.isNotEmpty) {
          return savedFromDbDigits;
        }
        return PhoneNormalizer.formatDisplay(
          cleanDb,
          countryCode: countryCode,
        );
      }
      return cleanDb;
    }

    // 3. Formatted phone number
    final cleanPhone = phone?.trim() ?? '';
    if (cleanPhone.isNotEmpty && cleanPhone.toLowerCase() != 'null') {
      return PhoneNormalizer.formatDisplay(
        cleanPhone,
        countryCode: countryCode,
      );
    }

    // 4. Fallback
    return fallback ?? '';
  }

  /// Clears all cached contact names (must be called on logout).
  Future<void> clearCache() async {
    _lookupMap = <String, String>{};
    _loadedFromPrefs = false;
    _lastRefreshAt = null;
    version.value++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
      if (Platform.isIOS) {
        try {
          await _appGroupChannel.invokeMethod('clearContactCache');
        } catch (_) {}
      }
    } catch (_) {}
  }
}

Map<String, String> _buildLookupMap(
  List<({String name, List<String> phones})> entries,
) {
  final map = <String, String>{};
  for (final entry in entries) {
    final name = entry.name.trim();
    if (name.isEmpty) continue;
    for (final rawPhone in entry.phones) {
      final parsed = PhoneNormalizer.parse(rawPhone);
      if (parsed.canonical.isNotEmpty) {
        map.putIfAbsent(parsed.canonical, () => name);
      }
      for (final key in PhoneNormalizer.lookupKeys(rawPhone)) {
        map.putIfAbsent(key, () => name);
      }
    }
  }
  return map;
}

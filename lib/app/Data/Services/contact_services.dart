import 'dart:async';
import 'dart:developer';
import 'dart:isolate';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/phone_normalizer.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

class ContactService {
  static List<Contact>? _cachedContacts;
  static DateTime? _lastFetchTime;
  static DateTime? _lastServerSyncTime;
  static bool _isSyncing = false;
  static Future<List<Contact>>? _inFlightGetContacts;
  static const Duration _cacheDuration = Duration(minutes: 2);
  static const Duration _serverSyncThrottle = Duration(minutes: 3);

  /// Clears in-memory contact cache (e.g., on logout or force refresh).
  static void clearCache() {
    _cachedContacts = null;
    _lastFetchTime = null;
    _lastServerSyncTime = null;
    _isSyncing = false;
    _inFlightGetContacts = null;
    unawaited(ContactNameResolver.instance.clearCache());
  }

  static Future<bool> _hasContactReadAccess() async {
    try {
      final status = await Permission.contacts.status.timeout(
        const Duration(seconds: 2),
      );
      return status.isGranted || status.isLimited;
    } catch (_) {
      return false;
    }
  }

  Future<List<Contact>> getContacts({
    bool force = false,
    bool skipPermissionRequest = false,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (!force &&
        _cachedContacts != null &&
        _cachedContacts!.isNotEmpty &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheDuration) {
      if (await _hasContactReadAccess()) {
        return _cachedContacts!;
      }
      _cachedContacts = null;
    }

    final existing = _inFlightGetContacts;
    if (existing != null && !force) {
      return existing;
    }

    final future = _loadContactsInternal(
      skipPermissionRequest: skipPermissionRequest,
      timeout: timeout,
    );
    _inFlightGetContacts = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightGetContacts, future)) {
        _inFlightGetContacts = null;
      }
    }
  }

  Future<List<Contact>> _loadContactsInternal({
    required bool skipPermissionRequest,
    required Duration timeout,
  }) async {
    try {
      PermissionStatus status = await Permission.contacts.status.timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );

      if (!status.isGranted &&
          !status.isLimited &&
          !skipPermissionRequest &&
          !status.isPermanentlyDenied &&
          !status.isRestricted) {
        status = await Permission.contacts.request().timeout(
              const Duration(seconds: 30),
              onTimeout: () => PermissionStatus.denied,
            );
      }

      if (!status.isGranted && !status.isLimited) {
        log("Contact permission denied (${status.name})");
        _cachedContacts = null;
        return const [];
      }

      // Optimization: withThumbnail: false avoids transferring megabytes of
      // bitmap buffers across the method channel. FG uses server photos or initial avatars.
      final List<Contact> contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withThumbnail: false,
      ).timeout(timeout);

      final filtered = contacts.where((contact) {
        return contact.phones.isNotEmpty;
      }).toList();

      _cachedContacts = filtered;
      _lastFetchTime = DateTime.now();
      unawaited(ContactNameResolver.instance.ingestContacts(filtered));
      // Sync to backend in background so Calling, Tracking, and Status know saved contacts
      unawaited(syncContactsToServer(contacts: filtered));
      return filtered;
    } catch (e) {
      log("Contact Fetch Error: $e");
      return _cachedContacts ?? const [];
    }
  }

  /// Syncs phonebook contacts to the backend (`POST /sync-contacts`).
  /// Works on both Android (READ_CONTACTS) and iOS (NSContactsUsageDescription).
  /// When [requestPermissionIfNeeded] is false, it only syncs if permission
  /// is already granted (safe for background / app startup).
  Future<List<Map<String, dynamic>>> syncContactsToServer({
    List<Contact>? contacts,
    bool force = false,
    bool requestPermissionIfNeeded = false,
  }) async {
    if (_isSyncing) return const [];
    if (!force &&
        _lastServerSyncTime != null &&
        DateTime.now().difference(_lastServerSyncTime!) < _serverSyncThrottle) {
      return const [];
    }

    final token = Global.storageServices
        .get(PrefConst.STORAGE_USER_TOKEN_KEY)
        ?.toString();
    if (token == null || token.isEmpty) return const [];

    _isSyncing = true;
    try {
      List<Contact>? sourceContacts = contacts;
      if (sourceContacts == null) {
        PermissionStatus status = await Permission.contacts.status.timeout(
          const Duration(seconds: 2),
          onTimeout: () => PermissionStatus.denied,
        );
        if (!status.isGranted &&
            !status.isLimited &&
            requestPermissionIfNeeded &&
            !status.isPermanentlyDenied &&
            !status.isRestricted) {
          status = await Permission.contacts.request().timeout(
                const Duration(seconds: 30),
                onTimeout: () => PermissionStatus.denied,
              );
        }
        if (!status.isGranted && !status.isLimited) {
          return const [];
        }
        sourceContacts = await FlutterContacts.getContacts(
          withProperties: true,
          withThumbnail: false,
        ).timeout(const Duration(seconds: 8));
        sourceContacts = sourceContacts.where((c) => c.phones.isNotEmpty).toList();
        _cachedContacts = sourceContacts;
        _lastFetchTime = DateTime.now();
      }

      final List<({String name, List<String> phones})> rawEntries = [
        for (final contact in sourceContacts)
          (
            name: contact.displayName.trim(),
            phones: [
              for (final phone in contact.phones)
                if (phone.number.trim().isNotEmpty) phone.number.trim(),
            ],
          ),
      ];

      final List<Map<String, String>> payload = rawEntries.length >= 100
          ? await Isolate.run(() => _buildNormalizedSyncPayload(rawEntries))
          : _buildNormalizedSyncPayload(rawEntries);

      if (payload.isEmpty) return const [];

      final response = await HttpUtil().Authpost(
        '/sync-contacts',
        data: {
          'contacts': payload,
          'replaceMissing': true,
        },
      );

      _lastServerSyncTime = DateTime.now();
      if (response is Map && response['status'] == true) {
        final data = response['data'];
        if (data is Map && data['contacts'] is List) {
          return (data['contacts'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      return const [];
    } catch (e) {
      log("Contact Server Sync Error: $e");
      return const [];
    } finally {
      _isSyncing = false;
    }
  }

  /// Fetches registered synced contacts from backend (`GET /contacts`).
  Future<List<Map<String, dynamic>>> getSyncedContactsFromServer({String? search}) async {
    try {
      final path = (search != null && search.trim().isNotEmpty)
          ? '/contacts?search=${Uri.encodeQueryComponent(search.trim())}'
          : '/contacts';
      final response = await HttpUtil().get(path);
      if (response is Map && response['status'] == true && response['data'] is List) {
        return (response['data'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    } catch (e) {
      log("Get Synced Contacts Error: $e");
      return const [];
    }
  }

  Future<List<String>> getMobileNumbers({
    bool force = false,
    bool skipPermissionRequest = false,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    try {
      final List<Contact> contacts = await getContacts(
        force: force,
        skipPermissionRequest: skipPermissionRequest,
        timeout: timeout,
      );

      final Set<String> numbers = {};

      for (final Contact contact in contacts) {
        for (final Phone phone in contact.phones) {
          numbers.addAll(PhoneNormalizer.lookupKeys(phone.number));
        }
      }

      return numbers.toList();
    } catch (e) {
      log("Mobile Number Error: $e");
      return [];
    }
  }
}

List<Map<String, String>> _buildNormalizedSyncPayload(
  List<({String name, List<String> phones})> entries,
) {
  final List<Map<String, String>> payload = [];
  final Set<String> seenPhones = {};
  for (final entry in entries) {
    for (final raw in entry.phones) {
      final String norm = PhoneNormalizer.normalize(raw);
      if (norm.length < 6 || !seenPhones.add(norm)) continue;
      // Do NOT upload saved contact names to the server or overwrite DB names.
      payload.add({
        'phoneNumber': raw,
      });
    }
  }
  return payload;
}

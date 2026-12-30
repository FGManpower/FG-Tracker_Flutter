import 'dart:collection';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:fgtracker/app/Data/Services/contact_services.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../Model/ContactMessage.dart';

class ContactPickerController extends GetxController {
  static List<Contact>? _sessionContacts;
  static const int _maxThumbCacheEntries = 150;

  static void clearSessionCache() {
    _sessionContacts = null;
  }

  final TextEditingController searchController = TextEditingController();

  final RxList<Contact> contacts = <Contact>[].obs;
  final RxList<Contact> filteredContacts = <Contact>[].obs;

  final RxBool loading = true.obs;
  final RxnString errorMessage = RxnString();
  final RxString searchQuery = ''.obs;

  /// The error is a refused permission: the page offers "Open Settings".
  final RxBool permissionDenied = false.obs;

  final LinkedHashMap<String, Uint8List?> _thumbCache =
      LinkedHashMap<String, Uint8List?>();
  final Map<String, Future<Uint8List?>> _inFlightThumbs = {};

  Uint8List? cachedThumbnail(String contactId) {
    if (!_thumbCache.containsKey(contactId)) return null;
    final val = _thumbCache.remove(contactId);
    _thumbCache[contactId] = val;
    return val;
  }

  Future<Uint8List?> loadThumbnail(String contactId) {
    if (contactId.isEmpty) return Future.value(null);
    if (_thumbCache.containsKey(contactId)) {
      return Future.value(cachedThumbnail(contactId));
    }
    return _inFlightThumbs.putIfAbsent(contactId, () async {
      try {
        final full = await FlutterContacts.getContact(
          contactId,
          withProperties: false,
          withThumbnail: true,
        );
        final bytes = full?.thumbnail;
        _putThumb(contactId, bytes);
        return bytes;
      } catch (_) {
        _putThumb(contactId, null);
        return null;
      } finally {
        _inFlightThumbs.remove(contactId);
      }
    });
  }

  void _putThumb(String id, Uint8List? bytes) {
    _thumbCache.remove(id);
    if (_thumbCache.length >= _maxThumbCacheEntries) {
      _thumbCache.remove(_thumbCache.keys.first);
    }
    _thumbCache[id] = bytes;
  }

  @override
  void onInit() {
    super.onInit();
    loadContacts();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  Future<void> loadContacts() async {
    try {
      final hasSession =
          _sessionContacts != null && _sessionContacts!.isNotEmpty;
      if (hasSession) {
        contacts.assignAll(_sessionContacts!);
        filteredContacts.assignAll(_sessionContacts!);
        loading.value = false;
      } else {
        loading.value = true;
      }
      errorMessage.value = null;

      PermissionStatus status = await Permission.contacts.status.timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );
      if (!status.isGranted &&
          !status.isLimited &&
          !status.isPermanentlyDenied &&
          !status.isRestricted) {
        status = await Permission.contacts.request().timeout(
              const Duration(seconds: 30),
              onTimeout: () => PermissionStatus.denied,
            );
      }

      if (!status.isGranted && !status.isLimited) {
        permissionDenied.value = true;
        errorMessage.value = appL10n.chatList_contactPermissionNeededMsg;
        return;
      }
      permissionDenied.value = false;

      final contactService = ContactService();
      final List<Contact> filtered = await contactService.getContacts(
        skipPermissionRequest: true,
      );

      if (filtered.isEmpty && contactService.lastReadFailed && hasSession) {
        // Keep showing cached contacts when device read fails.
        return;
      }

      final List<Contact> sorted = await _sortContacts(filtered);
      _sessionContacts = sorted;
      contacts.assignAll(sorted);
      if (searchQuery.value.isNotEmpty) {
        search(searchQuery.value);
      } else {
        filteredContacts.assignAll(sorted);
      }
    } catch (e) {
      if (_sessionContacts == null || _sessionContacts!.isEmpty) {
        errorMessage.value = appL10n.chatList_contactsLoadFailed(e.toString());
      }
    } finally {
      loading.value = false;
    }
  }

  static Future<List<Contact>> _sortContacts(List<Contact> list) async {
    if (list.length < 100) {
      final copy = List<Contact>.from(list);
      copy.sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
      return copy;
    }
    final keys = <String>[
      for (final c in list) c.displayName.toLowerCase(),
    ];
    final order = await Isolate.run(() {
      final idx = List<int>.generate(keys.length, (i) => i);
      idx.sort((a, b) => keys[a].compareTo(keys[b]));
      return idx;
    });
    return [for (final i in order) list[i]];
  }

  void search(String value) {
    searchQuery.value = value;
    final String query = value.toLowerCase().trim();

    if (query.isEmpty) {
      filteredContacts.assignAll(contacts);
      return;
    }

    final List<Contact> result = contacts.where((contact) {
      final bool nameMatch =
      contact.displayName.toLowerCase().contains(query);

      final bool phoneMatch = contact.phones.any(
            (phone) => phone.number.replaceAll(' ', '').contains(query),
      );

      return nameMatch || phoneMatch;
    }).toList();

    filteredContacts.assignAll(result);
  }

  void clearSearch() {
    searchController.clear();
    search('');
  }

  void selectContact(Contact contact) {
    if (contact.phones.isEmpty) return;

    final String phone = contact.phones.first.number;

    final ContactMessage model = ContactMessage(
      name: contact.displayName,
      phone: phone,
    );

    Get.back(result: model);
  }

  String getInitials(String displayName) {
    if (displayName.trim().isEmpty) return "?";

    final List<String> parts = displayName.trim().split(' ');
    if (parts.length >= 2 &&
        parts.first.isNotEmpty &&
        parts.last.isNotEmpty) {
      return "${parts.first[0]}${parts.last[0]}".toUpperCase();
    }
    return parts.first[0].toUpperCase();
  }
}
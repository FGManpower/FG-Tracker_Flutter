import 'dart:developer';
import 'dart:isolate';

import 'package:fgtracker/app/Data/Repositories/GetMessageRepo.dart';
import 'package:fgtracker/app/Data/Services/phone_normalizer.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

/// One phonebook number, already de-duplicated.
class PhonebookEntry {
  final String name;
  final String phone;
  final String norm;
  final ParsedPhone parsed;
  const PhonebookEntry(
    this.name,
    this.phone,
    this.norm, [
    ParsedPhone? parsed,
  ]) : parsed = parsed ?? const ParsedPhone(canonical: '', countryCode: null, national: '');
}

class ContactMatchResult {
  /// Phonebook contacts that are FG users (phonebook name + number,
  /// server id / photo / online / chat id).
  final List<UserListData> matched;

  /// Phonebook contacts not on the app (invite list).
  final List<UserListData> unmatched;

  const ContactMatchResult(this.matched, this.unmatched);
}

/// The single source of truth for "which phonebook contacts are on FG".
///
/// Used by All Contacts (`NewChatController`) and the Calls → Contacts tab
/// (`ContactController`) so both screens always show the same people, the
/// same names, the same numbers and the same order.
class ContactMatcher {
  ContactMatcher._();

  /// Normalizes a phone number into canonical digits (full international digits
  /// when country code is known, otherwise national digits).
  static String normalizePhone(String phone, {String? countryCode}) {
    return PhoneNormalizer.normalize(phone, countryCode: countryCode);
  }

  /// Phonebook numbers in phonebook order, one entry per unique normalized number
  /// (supports international 7–15 digit numbers, with or without country code).
  /// A contact without a name uses its number as the name.
  static List<PhonebookEntry> buildEntries(List<Contact> deviceContacts) {
    final List<PhonebookEntry> entries = [];
    final Set<String> seen = {};

    for (final contact in deviceContacts) {
      final String name = contact.displayName.trim();
      for (final phone in contact.phones) {
        final ParsedPhone parsed = PhoneNormalizer.parse(phone.number);
        if (!parsed.isValid || !seen.add(parsed.canonical)) continue;
        entries.add(PhonebookEntry(
          name.isNotEmpty ? name : phone.number,
          phone.number,
          parsed.canonical,
          parsed,
        ));
      }
    }
    return entries;
  }

  /// Builds phonebook entries in a background isolate for large phonebooks
  /// (`>= 100` contacts) so the main UI thread stays responsive.
  static Future<List<PhonebookEntry>> buildEntriesAsync(
      List<Contact> deviceContacts) async {
    if (deviceContacts.length < 100) {
      return buildEntries(deviceContacts);
    }
    final raw = <({String name, List<String> phones})>[
      for (final c in deviceContacts)
        (
          name: c.displayName.trim(),
          phones: [for (final p in c.phones) p.number],
        ),
    ];
    final built = await Isolate.run(() => _buildEntriesFromRaw(raw));
    return [
      for (final r in built)
        PhonebookEntry(
          r.name,
          r.phone,
          r.canonical,
          ParsedPhone(
            canonical: r.canonical,
            countryCode: r.countryCode,
            national: r.national,
          ),
        ),
    ];
  }

  static List<
      ({
        String name,
        String phone,
        String canonical,
        String? countryCode,
        String national,
      })> _buildEntriesFromRaw(
    List<({String name, List<String> phones})> raw,
  ) {
    final out = <({
      String name,
      String phone,
      String canonical,
      String? countryCode,
      String national,
    })>[];
    final seen = <String>{};
    for (final c in raw) {
      final name = c.name;
      for (final phone in c.phones) {
        final parsed = PhoneNormalizer.parse(phone);
        if (!parsed.isValid || !seen.add(parsed.canonical)) continue;
        out.add((
          name: name.isNotEmpty ? name : phone,
          phone: phone,
          canonical: parsed.canonical,
          countryCode: parsed.countryCode,
          national: parsed.national,
        ));
      }
    }
    return out;
  }

  /// Offloads contact matching to a background isolate when [entries] or [users]
  /// has `>= 100` items.
  static Future<ContactMatchResult> matchAsync(
    List<PhonebookEntry> entries,
    List<UserListData> users, {
    String? ownUserId,
  }) async {
    if (entries.length < 100 && users.length < 100) {
      return match(entries, users, ownUserId: ownUserId);
    }

    final rawEntries = [
      for (final e in entries)
        (
          name: e.name,
          phone: e.phone,
          canonical: e.parsed.canonical.isNotEmpty ? e.parsed.canonical : e.norm,
          countryCode: e.parsed.countryCode,
          national: e.parsed.national,
        ),
    ];
    final rawUsers = [
      for (final u in users)
        (
          userId: u.userId,
          mobileNo: u.mobileNo ?? '',
          countryCode: u.countryCode,
          profileImage: u.profileImage,
          isOnline: u.isOnline,
          chatId: u.privateChatId ?? u.chatId ?? u.conversationId,
          conversationId: u.conversationId,
          privateChatId: u.privateChatId,
        ),
    ];

    final res = await Isolate.run(
      () => _matchInIsolate(rawEntries, rawUsers, ownUserId),
    );

    final matched = [
      for (final m in res.matched)
        UserListData(
          userId: m.userId,
          name: m.name,
          mobileNo: m.mobileNo,
          countryCode: m.countryCode,
          profileImage: m.profileImage,
          isOnline: m.isOnline,
          chatId: m.chatId,
          conversationId: m.conversationId,
          privateChatId: m.privateChatId,
        ),
    ];
    final unmatched = [
      for (final u in res.unmatched)
        UserListData(
          userId: null,
          name: u.name,
          mobileNo: u.mobileNo,
          profileImage: null,
        ),
    ];
    return ContactMatchResult(matched, unmatched);
  }

  static ({
    List<
        ({
          int? userId,
          String name,
          String mobileNo,
          String? countryCode,
          String? profileImage,
          bool? isOnline,
          int? chatId,
          int? conversationId,
          int? privateChatId,
        })> matched,
    List<({String name, String mobileNo})> unmatched,
  }) _matchInIsolate(
    List<
            ({
              String name,
              String phone,
              String canonical,
              String? countryCode,
              String national,
            })>
        entries,
    List<
            ({
              int? userId,
              String mobileNo,
              String? countryCode,
              String? profileImage,
              bool? isOnline,
              int? chatId,
              int? conversationId,
              int? privateChatId,
            })>
        users,
    String? ownUserId,
  ) {
    final exactMap = <String, ({int idx, ParsedPhone parsed})>{};
    final nationalMap = <String, List<({int idx, ParsedPhone parsed})>>{};
    ParsedPhone? ownParsed;

    for (int i = 0; i < users.length; i++) {
      final user = users[i];
      final parsed = PhoneNormalizer.parse(
        user.mobileNo,
        countryCode: user.countryCode,
      );
      if (ownUserId != null && user.userId?.toString() == ownUserId) {
        if (parsed.isValid) ownParsed = parsed;
        continue;
      }
      if (!parsed.isValid) continue;
      final rec = (idx: i, parsed: parsed);
      exactMap[parsed.canonical] = rec;
      nationalMap.putIfAbsent(parsed.national, () => []).add(rec);
    }

    final matched = <({
      int? userId,
      String name,
      String mobileNo,
      String? countryCode,
      String? profileImage,
      bool? isOnline,
      int? chatId,
      int? conversationId,
      int? privateChatId,
    })>[];
    final unmatched = <({String name, String mobileNo})>[];
    final matchedUserIds = <int>{};

    for (final e in entries) {
      final entryParsed = e.canonical.isNotEmpty
          ? ParsedPhone(
              canonical: e.canonical,
              countryCode: e.countryCode,
              national: e.national,
            )
          : PhoneNormalizer.parse(e.phone);
      if (!entryParsed.isValid) continue;
      if (ownParsed != null && PhoneNormalizer.isMatch(entryParsed, ownParsed)) {
        continue;
      }

      int? userIdx = exactMap[entryParsed.canonical]?.idx;
      if (userIdx == null) {
        final candidates = nationalMap[entryParsed.national];
        if (candidates != null) {
          for (final c in candidates) {
            if (PhoneNormalizer.isMatch(entryParsed, c.parsed)) {
              userIdx = c.idx;
              break;
            }
          }
        }
      }

      if (userIdx != null) {
        final u = users[userIdx];
        if (u.userId != null && !matchedUserIds.add(u.userId!)) {
          continue;
        }
        matched.add((
          userId: u.userId,
          name: e.name,
          mobileNo: e.phone,
          countryCode: u.countryCode,
          profileImage: u.profileImage,
          isOnline: u.isOnline,
          chatId: u.chatId,
          conversationId: u.conversationId,
          privateChatId: u.privateChatId,
        ));
      } else {
        unmatched.add((name: e.name, mobileNo: e.phone));
      }
    }

    return (matched: matched, unmatched: unmatched);
  }

  /// Splits the phonebook into FG users and invites using `/getAllUser`.
  /// The logged-in user (and their own number saved in the phonebook) is
  /// left out of both lists.
  static ContactMatchResult match(
    List<PhonebookEntry> entries,
    List<UserListData> users, {
    String? ownUserId,
  }) {
    final Map<String, ({UserListData user, ParsedPhone parsed})> exactMap = {};
    final Map<String, List<({UserListData user, ParsedPhone parsed})>> nationalMap = {};
    ParsedPhone? ownParsed;

    for (final user in users) {
      final ParsedPhone parsed = PhoneNormalizer.parse(
        user.mobileNo ?? '',
        countryCode: user.countryCode,
      );

      if (ownUserId != null && user.userId?.toString() == ownUserId) {
        if (parsed.isValid) ownParsed = parsed;
        continue;
      }

      if (!parsed.isValid) continue;
      final record = (user: user, parsed: parsed);
      exactMap[parsed.canonical] = record;
      nationalMap.putIfAbsent(parsed.national, () => []).add(record);
    }

    final List<UserListData> matched = [];
    final List<UserListData> unmatched = [];
    final Set<int> matchedUserIds = {};

    for (final e in entries) {
      final ParsedPhone entryParsed =
          e.parsed.canonical.isNotEmpty ? e.parsed : PhoneNormalizer.parse(e.phone);
      if (!entryParsed.isValid) continue;

      if (ownParsed != null && PhoneNormalizer.isMatch(entryParsed, ownParsed)) {
        continue;
      }

      UserListData? registeredUser = exactMap[entryParsed.canonical]?.user;
      if (registeredUser == null) {
        final candidates = nationalMap[entryParsed.national];
        if (candidates != null) {
          for (final c in candidates) {
            if (PhoneNormalizer.isMatch(entryParsed, c.parsed)) {
              registeredUser = c.user;
              break;
            }
          }
        }
      }

      if (registeredUser != null) {
        if (registeredUser.userId != null &&
            !matchedUserIds.add(registeredUser.userId!)) {
          continue;
        }
        matched.add(UserListData(
          userId: registeredUser.userId,
          name: e.name,
          mobileNo: e.phone,
          countryCode: registeredUser.countryCode,
          profileImage: registeredUser.profileImage,
          isOnline: registeredUser.isOnline,
          chatId: registeredUser.privateChatId ??
              registeredUser.chatId ??
              registeredUser.conversationId,
          conversationId: registeredUser.conversationId,
          privateChatId: registeredUser.privateChatId,
        ));
      } else {
        unmatched.add(UserListData(
          userId: null,
          name: e.name,
          mobileNo: e.phone,
          profileImage: null,
        ));
      }
    }

    return ContactMatchResult(matched, unmatched);
  }

  /// userId → private chat id, from the user's chat list.
  static Future<Map<int, int>> loadPrivateChatIdMap() async {
    final Map<int, int> map = {};

    try {
      final res = await MessageRepo.getChatList(
        page: 1,
        limit: 100,
        type: "private",
        includeArchived: true,
      );

      for (final item in res.data ?? <dynamic>[]) {
        if (item.isGroup == true) continue;

        final int? uid = item.userId;
        final int? cid = item.chatId ?? item.conversationId ?? item.id;

        if (uid != null && cid != null) {
          map[uid] = cid;
        }
      }
    } catch (e) {
      log("CHAT ID MAP ERROR => $e");
    }

    return map;
  }

  /// Fills a missing chat id from [map]; returns null when nothing changed.
  static List<UserListData>? patchChatIds(
      List<UserListData> users, Map<int, int> map) {
    if (map.isEmpty || users.isEmpty) return null;

    bool changed = false;
    final List<UserListData> updated = users.map((u) {
      if (u.chatId != null || u.userId == null) return u;
      final int? cid = map[u.userId!];
      if (cid == null) return u;
      changed = true;
      return UserListData(
        userId: u.userId,
        name: u.name,
        mobileNo: u.mobileNo,
        profileImage: u.profileImage,
        isOnline: u.isOnline,
        chatId: cid,
        conversationId: u.conversationId,
        privateChatId: u.privateChatId,
      );
    }).toList();

    return changed ? updated : null;
  }
}

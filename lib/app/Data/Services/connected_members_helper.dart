import 'dart:developer';

import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Data/Repositories/TrackRepo.dart';
import 'package:fgtracker/app/Data/Services/app_cache.dart';
import 'package:fgtracker/app/Data/Services/contact_services.dart';
import 'package:fgtracker/app/Data/Services/phone_normalizer.dart';
import 'package:fgtracker/app/Model/group_member_model.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';
import 'package:fgtracker/app/modules/Messages/Controller/newChat_controller.dart';
import 'package:fgtracker/app/modules/call/Controller/contact_controller.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

/// Unified candidate representation combining phonebook saved contacts and
/// shared/common group members for group invites, 1-to-1 call escalation, etc.
class ConnectedMemberCandidate {
  final UserListData user;
  final bool isSavedContact;
  final bool isInOtherGroup;

  const ConnectedMemberCandidate({
    required this.user,
    required this.isSavedContact,
    required this.isInOtherGroup,
  });

  String get userId => user.userId?.toString() ?? '';

  String get displayName {
    final String? trimmed = user.name?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : userId;
  }

  String get phone => user.mobileNo ?? '';

  String get avatar => user.profileImage ?? '';

  String get tag {
    if (isSavedContact && isInOtherGroup) return 'Saved Contact • Other Group';
    if (isSavedContact) return 'Saved Contact';
    if (isInOtherGroup) return 'In Other Group';
    return '';
  }

  /// Compact localized label shown next to rows in selection sheets.
  String get shortTag {
    try {
      if (isSavedContact && isInOtherGroup) {
        return appL10n.groupAdmin_tagContactAndGroup;
      }
      if (isSavedContact) return appL10n.groupAdmin_tagSavedContact;
      if (isInOtherGroup) return appL10n.groupAdmin_tagYourGroups;
    } catch (_) {
      return tag;
    }
    return '';
  }

  ConnectedMemberCandidate copyWith({
    UserListData? user,
    bool? isSavedContact,
    bool? isInOtherGroup,
  }) {
    return ConnectedMemberCandidate(
      user: user ?? this.user,
      isSavedContact: isSavedContact ?? this.isSavedContact,
      isInOtherGroup: isInOtherGroup ?? this.isInOtherGroup,
    );
  }

  Map<String, String> toEscalationMap() {
    return <String, String>{
      'userId': userId,
      'name': displayName,
      'avatar': avatar,
      'phone': phone,
      'sourceTag': (isSavedContact && isInOtherGroup)
          ? 'contact_and_group'
          : (isSavedContact ? 'contact' : 'group'),
      'shortTag': shortTag,
    };
  }
}

enum ContactsPermissionOutcome {
  granted,
  limited,
  denied,
  permanentlyDenied,
  restricted,
}

class ConnectedMembersResult {
  final List<ConnectedMemberCandidate> candidates;
  final bool contactPermissionGranted;
  final ContactsPermissionOutcome permissionOutcome;

  const ConnectedMembersResult({
    required this.candidates,
    required this.contactPermissionGranted,
    this.permissionOutcome = ContactsPermissionOutcome.denied,
  });

  bool get isPermanentlyDenied =>
      permissionOutcome == ContactsPermissionOutcome.permanentlyDenied ||
      permissionOutcome == ContactsPermissionOutcome.restricted;
}

/// Shared source of truth for loading and merging all connected members
/// (saved phonebook contacts registered on FG Tracker + common group members).
class ConnectedMembersHelper {
  ConnectedMembersHelper._();

  static String? _cachedOwnerUserId;
  static List<ConnectedMemberCandidate> _cachedCandidates =
      const <ConnectedMemberCandidate>[];
  static bool _lastContactPermissionGranted = false;

  static void clearCache() {
    _cachedOwnerUserId = null;
    _cachedCandidates = const <ConnectedMemberCandidate>[];
    _lastContactPermissionGranted = false;
  }

  static void debugSeedCachedCandidates({
    required String myUserId,
    required List<ConnectedMemberCandidate> candidates,
    bool contactPermissionGranted = true,
  }) {
    _cachedOwnerUserId = myUserId.trim();
    _cachedCandidates = List<ConnectedMemberCandidate>.unmodifiable(candidates);
    _lastContactPermissionGranted = contactPermissionGranted;
  }

  static String _resolveCurrentUserId(String? explicitUserId) {
    if (explicitUserId != null && explicitUserId.trim().isNotEmpty) {
      return explicitUserId.trim();
    }
    try {
      return Global.storageServices.get(PrefConst.userId)?.toString().trim() ??
          '';
    } catch (_) {
      return '';
    }
  }

  static String? _pickNonEmpty(String? primary, String? fallback) {
    if (primary != null && primary.trim().isNotEmpty) return primary;
    if (fallback != null && fallback.trim().isNotEmpty) return fallback;
    return primary ?? fallback;
  }

  static UserListData _mergeUser(UserListData existing, UserListData incoming) {
    return UserListData(
      userId: incoming.userId ?? existing.userId,
      name: _pickNonEmpty(incoming.name, existing.name),
      mobileNo: _pickNonEmpty(incoming.mobileNo, existing.mobileNo),
      profileImage: _pickNonEmpty(incoming.profileImage, existing.profileImage),
      countryCode: _pickNonEmpty(incoming.countryCode, existing.countryCode),
      isOnline: incoming.isOnline ?? existing.isOnline,
      chatId: incoming.chatId ?? existing.chatId,
      conversationId: incoming.conversationId ?? existing.conversationId,
      privateChatId: incoming.privateChatId ?? existing.privateChatId,
    );
  }

  static List<ConnectedMemberCandidate> _filterExcludedAndSort(
    Iterable<ConnectedMemberCandidate> candidates, {
    required String myUserId,
    Set<String> excludeUserIds = const <String>{},
  }) {
    final Set<String> excluded = <String>{
      if (myUserId.trim().isNotEmpty) myUserId.trim(),
      ...excludeUserIds.map((e) => e.trim()).where((e) => e.isNotEmpty),
    };
    final List<ConnectedMemberCandidate> out = candidates
        .where((c) => c.userId.isNotEmpty && !excluded.contains(c.userId))
        .toList();
    out.sort((a, b) {
      if (a.isSavedContact && !b.isSavedContact) return -1;
      if (!a.isSavedContact && b.isSavedContact) return 1;
      return (a.user.name ?? '')
          .toLowerCase()
          .compareTo((b.user.name ?? '').toLowerCase());
    });
    return out;
  }

  /// Pure merger uniting device phonebook lookup keys, all-group members,
  /// co-group member IDs, directory users, and cached phonebook matches.
  static List<ConnectedMemberCandidate> mergeCandidates({
    required String myUserId,
    Set<String> excludeUserIds = const <String>{},
    Iterable<String> contactNumbers = const <String>[],
    List<GroupMemberData> allGroupMembers = const <GroupMemberData>[],
    Iterable<int> coMemberIds = const <int>[],
    List<UserListData> allUsers = const <UserListData>[],
    List<UserListData> cachedSavedContacts = const <UserListData>[],
  }) {
    final String me = myUserId.trim();
    final Set<String> contactSet = contactNumbers.toSet();
    final Set<String> coMemberIdSet =
        coMemberIds.map((id) => id.toString()).toSet();
    final Set<String> cachedSavedIds = <String>{};
    final Map<String, UserListData> candidateUsersMap = <String, UserListData>{};

    void upsertUser(UserListData user) {
      final String? idStr = user.userId?.toString();
      if (idStr == null || idStr.isEmpty || (me.isNotEmpty && idStr == me)) {
        return;
      }
      final existing = candidateUsersMap[idStr];
      candidateUsersMap[idStr] =
          existing == null ? user : _mergeUser(existing, user);
    }

    for (final u in cachedSavedContacts) {
      final String? idStr = u.userId?.toString();
      if (idStr != null && idStr.isNotEmpty && (me.isEmpty || idStr != me)) {
        cachedSavedIds.add(idStr);
        upsertUser(u);
      }
    }

    for (final m in allGroupMembers) {
      final String? idStr = m.userId?.toString();
      if (idStr != null && idStr.isNotEmpty && (me.isEmpty || idStr != me)) {
        coMemberIdSet.add(idStr);
        upsertUser(
          UserListData(
            userId: m.userId,
            name: m.name,
            mobileNo: m.mobileNo,
            profileImage: m.profileImage,
          ),
        );
      }
    }

    for (final u in allUsers) {
      upsertUser(u);
    }

    final List<ConnectedMemberCandidate> merged = <ConnectedMemberCandidate>[];
    for (final u in candidateUsersMap.values) {
      final String? uId = u.userId?.toString();
      if (uId == null || uId.isEmpty || (me.isNotEmpty && uId == me)) {
        continue;
      }

      final keys = PhoneNormalizer.lookupKeys(
        u.mobileNo ?? '',
        countryCode: u.countryCode,
      );
      final bool isSaved =
          keys.any(contactSet.contains) || cachedSavedIds.contains(uId);
      final bool isInOther = coMemberIdSet.contains(uId);

      if (isSaved || isInOther) {
        merged.add(
          ConnectedMemberCandidate(
            user: u,
            isSavedContact: isSaved,
            isInOtherGroup: isInOther,
          ),
        );
      }
    }

    return _filterExcludedAndSort(
      merged,
      myUserId: me,
      excludeUserIds: excludeUserIds,
    );
  }

  /// Synchronously returns any already-loaded connected members from this
  /// helper's session cache, [ContactController], and [NewChatController].
  static List<ConnectedMemberCandidate> getCachedCandidates({
    String? myUserId,
    Set<String> excludeUserIds = const <String>{},
  }) {
    final String me = _resolveCurrentUserId(myUserId);
    final Map<String, ConnectedMemberCandidate> byId =
        <String, ConnectedMemberCandidate>{};

    if (_cachedOwnerUserId == me) {
      for (final c in _cachedCandidates) {
        if (c.userId.isNotEmpty) {
          byId[c.userId] = c;
        }
      }
    }

    void addSavedUsers(Iterable<UserListData> users) {
      for (final u in users) {
        final String? id = u.userId?.toString();
        if (id == null || id.isEmpty || (me.isNotEmpty && id == me)) continue;
        final existing = byId[id];
        if (existing == null) {
          byId[id] = ConnectedMemberCandidate(
            user: u,
            isSavedContact: true,
            isInOtherGroup: false,
          );
        } else {
          byId[id] = existing.copyWith(
            user: _mergeUser(existing.user, u),
            isSavedContact: true,
          );
        }
      }
    }

    try {
      if (Get.isRegistered<ContactController>()) {
        addSavedUsers(ContactController.instance.allUserProfileData);
      }
    } catch (_) {}

    final List<UserListData>? cachedMatched = NewChatController.cachedMatched;
    if (cachedMatched != null && cachedMatched.isNotEmpty) {
      addSavedUsers(cachedMatched);
    }

    return _filterExcludedAndSort(
      byId.values,
      myUserId: me,
      excludeUserIds: excludeUserIds,
    );
  }

  static ContactsPermissionOutcome _mapPermissionOutcome(
    PermissionStatus status,
  ) {
    if (status.isGranted) return ContactsPermissionOutcome.granted;
    if (status.isLimited || status.isProvisional) {
      return ContactsPermissionOutcome.limited;
    }
    if (status.isRestricted) return ContactsPermissionOutcome.restricted;
    if (status.isPermanentlyDenied) {
      return ContactsPermissionOutcome.permanentlyDenied;
    }
    return ContactsPermissionOutcome.denied;
  }

  /// Resolves OS contacts permission safely across Android & iOS and reads
  /// phone numbers without ever chaining a second permission plugin request or
  /// blocking indefinitely on ContentResolver / plugin callbacks.
  @visibleForTesting
  static Future<
      ({
        List<String> keys,
        bool permissionGranted,
        ContactsPermissionOutcome outcome,
      })> loadDeviceContactsWithPermission({
    required bool requestContactPermission,
    required bool forceRefreshContacts,
    Future<PermissionStatus> Function()? checkStatus,
    Future<PermissionStatus> Function()? requestStatus,
    Future<List<String>> Function({bool force})? readMobileNumbers,
    Duration statusTimeout = const Duration(seconds: 2),
    Duration requestTimeout = const Duration(seconds: 30),
    Duration readTimeout = const Duration(seconds: 8),
  }) async {
    try {
      PermissionStatus status =
          await (checkStatus ?? () => Permission.contacts.status)().timeout(
        statusTimeout,
        onTimeout: () => PermissionStatus.denied,
      );

      final bool promptable =
          status.isDenied && !status.isPermanentlyDenied && !status.isRestricted;
      if (!status.isGranted &&
          !status.isLimited &&
          requestContactPermission &&
          promptable) {
        status =
            await (requestStatus ?? () => Permission.contacts.request())()
                .timeout(
          requestTimeout,
          onTimeout: () => PermissionStatus.denied,
        );
      }

      final ContactsPermissionOutcome outcome = _mapPermissionOutcome(status);
      if (status.isGranted || status.isLimited) {
        final List<String> keys = await (readMobileNumbers ??
                ({bool force = false}) => ContactService().getMobileNumbers(
                      force: force,
                      skipPermissionRequest: true,
                      timeout: readTimeout,
                    ))(force: forceRefreshContacts)
            .timeout(readTimeout, onTimeout: () => const <String>[])
            .catchError((_) => const <String>[]);
        return (
          keys: keys,
          permissionGranted: true,
          outcome: outcome,
        );
      }

      return (
        keys: const <String>[],
        permissionGranted: false,
        outcome: outcome,
      );
    } catch (e) {
      log('ConnectedMembersHelper contact permission error: $e');
      return (
        keys: const <String>[],
        permissionGranted: false,
        outcome: ContactsPermissionOutcome.denied,
      );
    }
  }

  /// Returns true when OS contacts access is currently granted (Full or iOS Limited).
  static Future<bool> hasContactsPermission({
    Future<PermissionStatus> Function()? checkStatus,
  }) async {
    try {
      final status =
          await (checkStatus ?? () => Permission.contacts.status)().timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );
      return status.isGranted || status.isLimited;
    } catch (_) {
      return false;
    }
  }

  /// Handles all Android & iOS permission states cleanly:
  /// - Already granted / iOS limited -> returns `(granted: true, openedSettings: false)`.
  /// - Promptable (`isDenied`) -> triggers single OS request; opens settings if still denied.
  /// - Permanently denied / restricted -> opens OS App Settings directly.
  static Future<({bool granted, bool openedSettings})>
      requestOrOpenContactsSettings({
    Future<PermissionStatus> Function()? checkStatus,
    Future<PermissionStatus> Function()? requestStatus,
    Future<bool> Function()? openSettings,
  }) async {
    try {
      PermissionStatus status =
          await (checkStatus ?? () => Permission.contacts.status)().timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );
      if (status.isGranted || status.isLimited) {
        return (granted: true, openedSettings: false);
      }
      if (status.isDenied &&
          !status.isPermanentlyDenied &&
          !status.isRestricted) {
        status =
            await (requestStatus ?? () => Permission.contacts.request())()
                .timeout(
          const Duration(seconds: 30),
          onTimeout: () => PermissionStatus.denied,
        );
        if (status.isGranted || status.isLimited) {
          return (granted: true, openedSettings: false);
        }
      }
    } catch (_) {}
    final bool opened = await (openSettings ?? openAppSettings)();
    return (granted: false, openedSettings: opened);
  }

  /// Fetches saved phonebook contacts + common group members concurrently,
  /// merges and caches them for the active user, and filters [excludeUserIds].
  static Future<ConnectedMembersResult> fetchConnectedMembers({
    String? myUserId,
    Set<String> excludeUserIds = const <String>{},
    bool requestContactPermission = true,
    bool forceRefreshContacts = false,
    Duration sourceTimeout = const Duration(seconds: 12),
    Duration diskTimeout = const Duration(seconds: 3),
    Future<({List<String> keys, bool permissionGranted})> Function()?
        loadDeviceContacts,
    Future<GroupMemberModel> Function()? loadAllGroupMembers,
    Future<List<int>> Function()? loadCoGroupMemberIds,
    Future<UserProfileListRes> Function()? loadAllUsers,
    Future<List<UserListData>> Function()? loadDiskCachedContacts,
  }) async {
    final String me = _resolveCurrentUserId(myUserId);

    Object? firstRemoteError;
    int remoteFailures = 0;

    Future<
        ({
          List<String> keys,
          bool permissionGranted,
          ContactsPermissionOutcome outcome,
        })> safeContacts() async {
      try {
        if (loadDeviceContacts != null) {
          final custom = await loadDeviceContacts().timeout(sourceTimeout);
          return (
            keys: custom.keys,
            permissionGranted: custom.permissionGranted,
            outcome: custom.permissionGranted
                ? ContactsPermissionOutcome.granted
                : ContactsPermissionOutcome.denied,
          );
        }
        return await loadDeviceContactsWithPermission(
          requestContactPermission: requestContactPermission,
          forceRefreshContacts: forceRefreshContacts,
        );
      } catch (e) {
        log('ConnectedMembersHelper device contacts error: $e');
        return (
          keys: const <String>[],
          permissionGranted: _lastContactPermissionGranted,
          outcome: _lastContactPermissionGranted
              ? ContactsPermissionOutcome.granted
              : ContactsPermissionOutcome.denied,
        );
      }
    }

    Future<GroupMemberModel> safeAllGroupMembers() async {
      try {
        return await (loadAllGroupMembers ??
                () => TrackRepo.getGroupMember(filter: 'all', limit: 200))()
            .timeout(sourceTimeout);
      } catch (e) {
        remoteFailures++;
        firstRemoteError ??= e;
        return GroupMemberModel(status: false);
      }
    }

    Future<List<int>> safeCoGroupMemberIds() async {
      try {
        return await (loadCoGroupMemberIds ?? GroupRepo.getCoGroupMemberIds)()
            .timeout(sourceTimeout);
      } catch (e) {
        remoteFailures++;
        firstRemoteError ??= e;
        return const <int>[];
      }
    }

    Future<UserProfileListRes> safeAllUsers() async {
      try {
        return await (loadAllUsers ?? GroupRepo.getAllUserData)()
            .timeout(sourceTimeout);
      } catch (e) {
        remoteFailures++;
        firstRemoteError ??= e;
        return UserProfileListRes(status: false);
      }
    }

    Future<List<UserListData>> safeDiskCachedContacts() async {
      try {
        if (loadDiskCachedContacts != null) {
          return await loadDiskCachedContacts().timeout(diskTimeout);
        }
        return await AppCache.readAs(
          AppCache.fgContacts,
          (m) => UserListData.fromJson(m),
        ).timeout(diskTimeout);
      } catch (_) {
        return const <UserListData>[];
      }
    }

    final contactsFuture = safeContacts();
    final groupMembersFuture = safeAllGroupMembers();
    final coIdsFuture = safeCoGroupMemberIds();
    final allUsersFuture = safeAllUsers();
    final diskContactsFuture = safeDiskCachedContacts();

    final contactResult = await contactsFuture;
    final GroupMemberModel allGroupModel = await groupMembersFuture;
    final List<int> coMemberIds = await coIdsFuture;
    final UserProfileListRes allUsersRes = await allUsersFuture;
    final List<UserListData> diskCachedContacts = await diskContactsFuture;

    final List<UserListData>? cachedMatched = NewChatController.cachedMatched;
    final List<UserListData> inMemorySavedContacts = <UserListData>[
      ...diskCachedContacts,
      if (cachedMatched != null) ...cachedMatched,
      if (Get.isRegistered<ContactController>())
        ...ContactController.instance.allUserProfileData,
    ];

    final List<ConnectedMemberCandidate> unfiltered = mergeCandidates(
      myUserId: me,
      contactNumbers: contactResult.keys,
      allGroupMembers:
          allGroupModel.data?.allMemberList ?? const <GroupMemberData>[],
      coMemberIds: coMemberIds,
      allUsers: (allUsersRes.status == true && allUsersRes.userData != null)
          ? allUsersRes.userData!
          : const <UserListData>[],
      cachedSavedContacts: inMemorySavedContacts,
    );

    final Object? remoteErr = firstRemoteError;
    if (remoteFailures == 3 && unfiltered.isEmpty && remoteErr != null) {
      throw remoteErr;
    }

    _lastContactPermissionGranted = contactResult.permissionGranted;
    if (me.isNotEmpty) {
      _cachedOwnerUserId = me;
      _cachedCandidates =
          List<ConnectedMemberCandidate>.unmodifiable(unfiltered);
    }

    return ConnectedMembersResult(
      candidates: _filterExcludedAndSort(
        unfiltered,
        myUserId: me,
        excludeUserIds: excludeUserIds,
      ),
      contactPermissionGranted: contactResult.permissionGranted,
      permissionOutcome: contactResult.outcome,
    );
  }
}

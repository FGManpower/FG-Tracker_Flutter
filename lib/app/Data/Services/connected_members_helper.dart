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
import 'package:flutter_contacts/flutter_contacts.dart';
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

class ConnectedMembersResult {
  final List<ConnectedMemberCandidate> candidates;
  final bool contactPermissionGranted;

  const ConnectedMembersResult({
    required this.candidates,
    required this.contactPermissionGranted,
  });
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

<<<<<<< HEAD
    if (NewChatController.cachedMatched!.isNotEmpty) {
      addSavedUsers(NewChatController.cachedMatched as Iterable<UserListData>);
=======
    final List<UserListData>? cachedMatched = NewChatController.cachedMatched;
    if (cachedMatched != null && cachedMatched.isNotEmpty) {
      addSavedUsers(cachedMatched);
>>>>>>> 2e0c376c4b0f05aa47ee7956c3383389ebbd0e9d
    }

    return _filterExcludedAndSort(
      byId.values,
      myUserId: me,
      excludeUserIds: excludeUserIds,
    );
  }

  static Future<({List<String> keys, bool permissionGranted})>
      _defaultLoadDeviceContacts({
    required bool requestContactPermission,
    required bool forceRefreshContacts,
  }) async {
    bool granted = false;
    try {
      PermissionStatus status = await Permission.contacts.status;
      if (!status.isGranted && !status.isLimited && requestContactPermission) {
        status = await Permission.contacts.request();
      }

      if (status.isGranted || status.isLimited) {
        granted = true;
        final keys = await ContactService()
            .getMobileNumbers(force: forceRefreshContacts);
        return (keys: keys, permissionGranted: true);
      }

      if (requestContactPermission) {
        final bool fcGranted =
            await FlutterContacts.requestPermission(readonly: true);
        if (fcGranted) {
          granted = true;
          final keys = await ContactService()
              .getMobileNumbers(force: forceRefreshContacts);
          return (keys: keys, permissionGranted: true);
        }
      }
    } catch (e) {
      log('ConnectedMembersHelper contact permission error: $e');
    }
    return (keys: const <String>[], permissionGranted: granted);
  }

  /// Fetches saved phonebook contacts + common group members concurrently,
  /// merges and caches them for the active user, and filters [excludeUserIds].
  static Future<ConnectedMembersResult> fetchConnectedMembers({
    String? myUserId,
    Set<String> excludeUserIds = const <String>{},
    bool requestContactPermission = true,
    bool forceRefreshContacts = false,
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

    Future<({List<String> keys, bool permissionGranted})> safeContacts() async {
      try {
        if (loadDeviceContacts != null) {
          return await loadDeviceContacts();
        }
        return await _defaultLoadDeviceContacts(
          requestContactPermission: requestContactPermission,
          forceRefreshContacts: forceRefreshContacts,
        );
      } catch (e) {
        log('ConnectedMembersHelper device contacts error: $e');
        return (
          keys: const <String>[],
          permissionGranted: _lastContactPermissionGranted,
        );
      }
    }

    Future<GroupMemberModel> safeAllGroupMembers() async {
      try {
        return await (loadAllGroupMembers ??
            () => TrackRepo.getGroupMember(filter: 'all', limit: 200))();
      } catch (e) {
        remoteFailures++;
        firstRemoteError ??= e;
        return GroupMemberModel(status: false);
      }
    }

    Future<List<int>> safeCoGroupMemberIds() async {
      try {
        return await (loadCoGroupMemberIds ?? GroupRepo.getCoGroupMemberIds)();
      } catch (e) {
        remoteFailures++;
        firstRemoteError ??= e;
        return const <int>[];
      }
    }

    Future<UserProfileListRes> safeAllUsers() async {
      try {
        return await (loadAllUsers ?? GroupRepo.getAllUserData)();
      } catch (e) {
        remoteFailures++;
        firstRemoteError ??= e;
        return UserProfileListRes(status: false);
      }
    }

    Future<List<UserListData>> safeDiskCachedContacts() async {
      try {
        if (loadDiskCachedContacts != null) {
          return await loadDiskCachedContacts();
        }
        return await AppCache.readAs(
          AppCache.fgContacts,
          (m) => UserListData.fromJson(m),
        );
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
<<<<<<< HEAD
      ...?NewChatController.cachedMatched,
=======
      if (cachedMatched != null) ...cachedMatched,
>>>>>>> 2e0c376c4b0f05aa47ee7956c3383389ebbd0e9d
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
    );
  }
}

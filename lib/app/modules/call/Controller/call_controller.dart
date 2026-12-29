import 'dart:async';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/Data/Services/app_cache.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/Data/Services/contact_services.dart';
import 'package:fgtracker/app/Model/CommonRes.dart';
import 'package:fgtracker/app/Model/GroupRes.dart';
import 'package:fgtracker/app/Model/recent_call.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Messages/Controller/newChat_controller.dart';
import 'package:fgtracker/app/modules/call/widget/call_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide navigator;
import 'contact_controller.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/l10n/l10n.dart';
class CallController extends GetxController {
  static CallController get instance => Get.isRegistered<CallController>()
      ? Get.find<CallController>()
      : Get.put(CallController());

  final GroupController _groupController = Get.isRegistered<GroupController>()
      ? Get.find<GroupController>()
      : Get.put(GroupController());

  final TextEditingController searchController = TextEditingController();

  final RxInt selectedTab = 0.obs;
  final RxString searchQuery = ''.obs;

  final RxBool isSearching = false.obs;
  final RxString responseError = "".obs;

  var allUserProfileData = <UserListData>[].obs;
  var filteredUsers = <UserListData>[].obs;

  final RxBool recentCallLoading = false.obs;
  final RxBool recentCallLoadingMore = false.obs;
  final RxString recentCallResponseError = "".obs;
  final RxInt pagination = 1.obs;
  final RxBool hasMoreRecentCalls = true.obs;
  final RxString recentCallFilter = 'All'.obs;
  final RxList<Map<String, String>> recentCallList =
      <Map<String, String>>[].obs;

  final RxBool isSelectionMode = false.obs;
  final RxSet<String> selectedCallIds = <String>{}.obs;
  final RxBool isDeletingMultiple = false.obs;
  final RxBool isClearingAll = false.obs;

  /// Multi-select names used by the Recent calls selection bar.
  /// Same objects as [isSelectionMode] / [selectedCallIds] (no rename).
  RxBool get isSelecting => isSelectionMode;
  RxSet<String> get selectedIds => selectedCallIds;

  final List<_RecentEntry> _recentRaw = <_RecentEntry>[];

  final RxBool isDialPadOpen = false.obs;
  final RxString dialNumber = ''.obs;
  final TextEditingController dialTextController = TextEditingController();
  final FocusNode dialFocusNode = FocusNode();
  Timer? _rebuildTimer;

  void _scheduleRebuild() {
    _rebuildTimer?.cancel();
    _rebuildTimer = Timer(const Duration(milliseconds: 150), () {
      if (_recentRaw.isNotEmpty) _rebuildRecentDisplay();
    });
  }

  @override
  void onInit() {
    super.onInit();

    loadGroups();
    getRecentCall();

    dialTextController.addListener(() {
      if (dialNumber.value != dialTextController.text) {
        dialNumber.value = dialTextController.text;
        filterUsers(_query);
      }
    });

    ever(_groupController.groupData, (_) => _scheduleRebuild());
    ever(allUserProfileData, (_) => _scheduleRebuild());
    // Gap fill (R4): calls made while the app was in the background.
    _lifecycle = AppLifecycleListener(onResume: _refreshOnResume);
  }

  AppLifecycleListener? _lifecycle;

  /// Silent page-1 reload on resume (no skeleton, no list wipe). Skipped
  /// while selecting / deleting or after older pages were loaded.
  void _refreshOnResume() {
    if (isClosed ||
        recentCallLoading.value ||
        recentCallLoadingMore.value ||
        isDeletingMultiple.value ||
        isSelectionMode.value ||
        pagination.value != 1) {
      return;
    }
    _showingCachedCalls = _recentRaw.isNotEmpty; // page 1 replaces it
    getRecentCall();
  }

  @override
  void onClose() {
    _lifecycle?.dispose();
    searchController.dispose();
    dialTextController.dispose();
    dialFocusNode.dispose();
    searchQuery.close();
    selectedTab.close();
    _rebuildTimer?.cancel();
    responseError.close();
    recentCallLoading.close();
    recentCallLoadingMore.close();
    recentCallResponseError.close();
    recentCallFilter.close();
    hasMoreRecentCalls.close();

    isDialPadOpen.close();
    dialNumber.close();
    isSelectionMode.close();
    selectedCallIds.close();
    isDeletingMultiple.close();
    isClearingAll.close();
    super.onClose();
  }

  UserListData? selectedDialUser;

  void toggleDialPad() {
    isDialPadOpen.value = !isDialPadOpen.value;
    if (isDialPadOpen.value) {
      FocusManager.instance.primaryFocus?.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        dialFocusNode.requestFocus();
      });
    } else {
      clearDialNumber();
      dialFocusNode.unfocus();
    }
    filterUsers(_query);
  }

  void selectUserToDial(UserListData user) {
    selectedDialUser = user;
    final String raw = (user.mobileNo ?? '').trim();
    final String digits = normalizePhone(raw);
    final String val = digits.isNotEmpty ? digits : raw;
    dialNumber.value = val;
    dialTextController.value = TextEditingValue(
      text: val,
      selection: TextSelection.collapsed(offset: val.length),
    );
    isDialPadOpen.value = true;
    filterUsers(_query);
  }

  void addDigit(String digit) {
    selectedDialUser = null;
    final text = dialTextController.text;
    if (text.length >= 15) return;

    final selection = dialTextController.selection;
    int start = selection.start;
    int end = selection.end;

    String newText;
    int newCursorPos;

    if (selection.isValid && start >= 0 && end >= 0) {
      if (start > end) {
        final temp = start;
        start = end;
        end = temp;
      }
      newText = text.replaceRange(start, end, digit);
      newCursorPos = start + digit.length;
    } else {
      newText = text + digit;
      newCursorPos = newText.length;
    }

    dialNumber.value = newText;
    dialTextController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursorPos),
    );
    filterUsers(_query);
  }

  void removeLastDigit() {
    selectedDialUser = null;
    final text = dialTextController.text;
    if (text.isEmpty) return;

    final selection = dialTextController.selection;
    int start = selection.start;
    int end = selection.end;

    if (selection.isValid && start >= 0 && end >= 0 && start != end) {
      if (start > end) {
        final temp = start;
        start = end;
        end = temp;
      }
      final newText = text.replaceRange(start, end, '');
      dialNumber.value = newText;
      dialTextController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: start),
      );
      filterUsers(_query);
      return;
    }

    int cursorPos = selection.isValid && start >= 0 ? start : text.length;
    if (cursorPos <= 0) return;

    final newText = text.replaceRange(cursorPos - 1, cursorPos, '');
    final newCursorPos = cursorPos - 1;

    dialNumber.value = newText;
    dialTextController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursorPos),
    );
    filterUsers(_query);
  }

  void clearDialNumber() {
    selectedDialUser = null;
    dialNumber.value = '';
    dialTextController.value = const TextEditingValue(
      text: '',
      selection: TextSelection.collapsed(offset: 0),
    );
    filterUsers(_query);
  }

  String _normalizeToCore10(String phone) {
    String digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length > 10 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) {
      digits = digits.substring(digits.length - 10);
    }
    return digits;
  }

  Future<void> makeCall({bool isVideo = false}) async {
    final String input = dialNumber.value.trim();
    if (input.isEmpty) {
      Utils().fluttertoast(appL10n.call_enterPhoneNumber);
      return;
    }

    if (!CallValidation.validateCall(destinationPhone: input)) {
      return;
    }

    final String inputDigits = normalizePhone(input);
    final String inputCore10 = _normalizeToCore10(input);
    final currentUserId =
    Global.storageServices.get(PrefConst.userId)?.toString();

    if (currentUserId == null || currentUserId.isEmpty) {
      Utils().fluttertoast(appL10n.call_loginToCall);
      return;
    }

    // Registered contacts pool merge
    final List<UserListData> contactPool = [
      ...allUserProfileData,
      if (Get.isRegistered<ContactController>())
        ...ContactController.instance.allUserProfileData,
      if (Get.isRegistered<NewChatController>())
        ...Get.find<NewChatController>().matchedUsers,
    ];

    UserListData? targetUser;

    // 1. Agar list se tap kiya hua user pehle se selected ho
    if (selectedDialUser != null) {
      final String selDigits = normalizePhone(selectedDialUser?.mobileNo ?? '');
      final String selCore = _normalizeToCore10(selectedDialUser?.mobileNo ?? '');
      if (selDigits == inputDigits || (inputCore10.isNotEmpty && selCore == inputCore10)) {
        targetUser = selectedDialUser;
      }
    }

    // 2. Contacts pool me exact ya 10-digit number match dhoondo
    targetUser ??= contactPool.firstWhereOrNull((u) {
      final String pDigits = normalizePhone(u.mobileNo ?? '');
      final String pCore = _normalizeToCore10(u.mobileNo ?? '');
      return pDigits == inputDigits ||
          (inputCore10.isNotEmpty && pCore == inputCore10);
    });

    // 3. Fallback: force-sync phonebook contacts with server in case user just saved the number
    if (targetUser == null || targetUser.userId == null) {
      final synced = await ContactService().syncContactsToServer(force: true);
      for (final item in synced) {
        final String pDigits = normalizePhone(item['mobileNo']?.toString() ?? '');
        final String pCore = _normalizeToCore10(item['mobileNo']?.toString() ?? '');
        if (pDigits == inputDigits || (inputCore10.isNotEmpty && pCore == inputCore10)) {
          targetUser = UserListData.fromJson(item);
          break;
        }
      }
    }

    // STRICT RULE: Agar contacts me nahi mila to call bilkul nahi jayegi
    if (targetUser == null || targetUser.userId == null) {
      Utils().fluttertoast(appL10n.call_notInContacts);
      return;
    }

    final String remoteUserId = targetUser.userId.toString();
    final String targetName = (targetUser.name?.trim().isNotEmpty == true)
        ? targetUser.name!.trim()
        : appL10n.call_user;

    if (!CallValidation.validateCall(
      destinationPhone: targetUser.mobileNo,
      destinationUserId: remoteUserId,
    )) {
      return;
    }

    isDialPadOpen.value = false;
    selectedDialUser = null;

    final ctx = Get.context;
    if (ctx != null) {
      CallService().startOutGoingCall(
        ctx,
        callerId: currentUserId,
        remoteUserId: remoteUserId,
        is_video: isVideo,
        callerName: targetName,
        callerProfile: targetUser.profileImage,
      );
    }
  }

  static const Map<String, String> _t9LetterToDigit = {
    'a': '2',
    'b': '2',
    'c': '2',
    'd': '3',
    'e': '3',
    'f': '3',
    'g': '4',
    'h': '4',
    'i': '4',
    'j': '5',
    'k': '5',
    'l': '5',
    'm': '6',
    'n': '6',
    'o': '6',
    'p': '7',
    'q': '7',
    'r': '7',
    's': '7',
    't': '8',
    'u': '8',
    'v': '8',
    'w': '9',
    'x': '9',
    'y': '9',
    'z': '9',
  };

  String _nameToT9(String text) {
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      final char = text[i].toLowerCase();
      buffer.write(_t9LetterToDigit[char] ?? '');
    }
    return buffer.toString();
  }

  bool _matchesT9(String name, String queryDigits) {
    if (queryDigits.isEmpty) return false;
    final nameLower = name.toLowerCase();
    final fullT9 = _nameToT9(nameLower);
    if (fullT9.contains(queryDigits)) return true;

    final words = nameLower.split(RegExp(r'\s+'));
    for (final word in words) {
      if (_nameToT9(word).startsWith(queryDigits)) return true;
    }
    return false;
  }

  void filterUsers(String value) {
    final trimmed = value.trim().toLowerCase();

    if (trimmed.isEmpty) {
      filteredUsers.value = allUserProfileData;
      return;
    }

    final String queryDigits = normalizePhone(trimmed);

    filteredUsers.value = allUserProfileData.where((user) {
      final String name = (user.name ?? '').toLowerCase();
      final String mobile = (user.mobileNo ?? '').toLowerCase();
      final bool nameTextMatch = name.contains(trimmed);
      final bool mobileMatch = mobile.contains(trimmed) ||
          (queryDigits.isNotEmpty &&
              normalizePhone(user.mobileNo ?? '').contains(queryDigits));
      final bool t9Match =
          queryDigits.isNotEmpty && _matchesT9(name, queryDigits);

      return nameTextMatch || mobileMatch || t9Match;
    }).toList();
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    filteredUsers.value = allUserProfileData;
  }

  // ---- App cache (doc 07): today's first page of calls shown at once ----

  /// "Couldn't refresh · Retry" over the calls already on screen.
  final RxBool recentRefreshFailed = false.obs;
  bool _callCacheReadDone = false;

  /// The rows on screen came from the cache: the first API page replaces
  /// them (server order, calls deleted on another phone gone).
  bool _showingCachedCalls = false;

  static String _localDay() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  /// Cached calls are kept only for the local day they were saved on: the
  /// server's "Today" / "Yesterday" sections would be wrong after midnight.
  Future<void> _showCachedRecentCalls(AppCachePerf perf) async {
    try {
      final maps = await AppCache.read(AppCache.callHistory);
      if (maps.isEmpty || _recentRaw.isNotEmpty) return;
      if (maps.first['d'] != _localDay()) {
        await AppCache.clearArea(AppCache.callHistory);
        return;
      }
      for (final m in maps) {
        final c = m['c'];
        if (c is! Map) continue;
        _addBucket(m['s']?.toString() ?? 'older',
            [CallingDetail.fromJson(Map<String, dynamic>.from(c))]);
      }
      if (_recentRaw.isEmpty) return;
      _showingCachedCalls = true;
      _rebuildRecentDisplay();
      perf.mark('cache shown', extra: '${_recentRaw.length} calls');
    } catch (_) {
    } finally {
      _callCacheReadDone = true;
    }
  }

  /// Write-through (R2/R5): every list change, delete and "clear all".
  void _scheduleRecentCacheSave() {
    if (!_callCacheReadDone) return;
    final day = _localDay();
    AppCache.scheduleWrite(
      AppCache.callHistory,
      () => [
        for (final e in _recentRaw.take(AppCache.callHistory.maxItems))
          {'d': day, 's': e.section, 'c': e.call.toJson()},
      ],
      allowEmpty: true, // "clear all" / last call deleted must stick
    );
  }

  Future<void> getRecentCall() async {
    if (recentCallLoading.value || recentCallLoadingMore.value) return;

    recentCallLoading.value = true;
    recentCallResponseError.value = "";

    final stopwatch = Stopwatch()..start();
    final perf = AppCachePerf('call_history')..mark('open');
    final isFirstPage = pagination.value == 1;
    if (isFirstPage && !_callCacheReadDone) {
      await _showCachedRecentCalls(perf);
    }

    try {
      final result = await CallRepo.getRecentCall(
        page: pagination.value.toString(),
      ).timeout(const Duration(seconds: 10)); // never an endless loader

      AppLog.d(
        "⏱️ Recent Calls API Time: ${stopwatch.elapsedMilliseconds} ms",
      );

      if (result.status == true) {
        final data = result.data;
        recentRefreshFailed.value = false;
        perf.mark('API done');
        if (_showingCachedCalls) {
          _recentRaw.clear(); // server page 1 replaces the cached first paint
          _showingCachedCalls = false;
        }

        if (data != null) {
          if (data.allSections.isNotEmpty) {
            data.allSections.forEach((sec, list) {
              _addBucket(sec, list);
            });
          } else {
            _addBucket('today', data.today);
            _addBucket('yesterday', data.yesterday);
            _addBucket('older', data.older);
          }

          _rebuildRecentDisplay();

          final meta = result.pagination;

          if (meta != null) {
            if (meta.currentPage != null) {
              pagination.value = meta.currentPage!;
            }
            if (meta.hasNextPage != null) {
              hasMoreRecentCalls.value = meta.hasNextPage!;
            } else if (meta.totalPages != null) {
              hasMoreRecentCalls.value =
                  (meta.currentPage ?? pagination.value) < meta.totalPages!;
            } else if (meta.totalRecords != null) {
              hasMoreRecentCalls.value =
                  recentCallList.length < meta.totalRecords!;
            }
          } else {
            hasMoreRecentCalls.value =
            (data.older != null && data.older!.isNotEmpty);
          }
        } else {
          hasMoreRecentCalls.value = false;
          _rebuildRecentDisplay();
        }
        perf.markAfterFrame('rendered');
      } else {
        _onRecentLoadFailed(
            result.message ?? appL10n.common_somethingWentWrong);
      }
    } catch (e) {
      _onRecentLoadFailed(e.toString());
    } finally {
      stopwatch.stop();
      recentCallLoading.value = false;
    }
  }

  /// Calls on screen stay with a small retry bar; only an empty screen gets
  /// the full error view (as before).
  void _onRecentLoadFailed(String message) {
    if (recentCallList.isNotEmpty) {
      recentRefreshFailed.value = true;
    } else {
      recentCallResponseError.value = message;
    }
  }

  Future<void> loadMoreRecentCalls() async {
    if (recentCallLoading.value ||
        recentCallLoadingMore.value ||
        !hasMoreRecentCalls.value) {
      return;
    }
    recentCallLoadingMore.value = true;
    try {
      final int nextPage = pagination.value + 1;
      final result = await CallRepo.getRecentCall(
        page: nextPage.toString(),
      );
      if (result.status == true) {
        final int before = _recentRaw.length;
        final data = result.data;
        if (data != null) {
          final List<CallingDetail> newOlderCalls = [];
          if (data.older != null && data.older!.isNotEmpty) {
            newOlderCalls.addAll(data.older!);
          }
          if (data.allSections.isNotEmpty) {
            data.allSections.forEach((sec, list) {
              final lower = sec.toLowerCase().trim();
              if (lower != 'today' && lower != 'yesterday' && lower != 'older') {
                newOlderCalls.addAll(list);
              }
            });
          }
          if (newOlderCalls.isNotEmpty) {
            _addBucket('older', newOlderCalls, allowTodayYesterday: false);
          }
        }
        if (_recentRaw.length == before) {
          hasMoreRecentCalls.value = false;
        } else {
          pagination.value = result.pagination?.currentPage ?? nextPage;
          _rebuildRecentDisplay();
          final meta = result.pagination;
          if (meta != null) {
            if (meta.hasNextPage != null) {
              hasMoreRecentCalls.value = meta.hasNextPage!;
            } else if (meta.totalPages != null) {
              hasMoreRecentCalls.value =
                  (meta.currentPage ?? nextPage) < meta.totalPages!;
            } else {
              hasMoreRecentCalls.value = _recentRaw.length > before;
            }
          } else {
            hasMoreRecentCalls.value = _recentRaw.length > before;
          }
        }
      } else {
        hasMoreRecentCalls.value = false;
      }
    } catch (_) {
    } finally {
      recentCallLoadingMore.value = false;
    }
  }

  Future<void> refreshRecentCalls() async {
    // Multi-select: don't reload the list while a bulk delete is running.
    if (isDeletingMultiple.value) return;
    _recentRaw.clear();
    recentCallList.clear();
    pagination.value = 1;
    hasMoreRecentCalls.value = true;
    recentCallLoading.value = false;
    recentCallLoadingMore.value = false;
    await getRecentCall();
  }

  void _addBucket(String section, List<CallingDetail>? items,
      {bool allowTodayYesterday = true}) {
    if (items == null || items.isEmpty) return;
    final lowerSec = section.toLowerCase().trim();
    if (!allowTodayYesterday &&
        (lowerSec == 'today' || lowerSec == 'yesterday')) {
      return;
    }
    final Set<String> existingKeys = _recentRaw
        .map((e) {
      final id = (e.call.id ?? '').trim();
      if (id.isNotEmpty) return id;
      return '${e.call.calledAt}_${e.call.callerId}_${e.call.type}'.trim();
    })
        .where((k) => k.isNotEmpty)
        .toSet();

    for (final CallingDetail call in items) {
      final String id = (call.id ?? '').trim();
      final String fallbackKey =
      '${call.calledAt}_${call.callerId}_${call.type}'.trim();
      final String checkKey = id.isNotEmpty ? id : fallbackKey;
      if (checkKey.isNotEmpty && existingKeys.contains(checkKey)) {
        continue;
      }
      if (checkKey.isNotEmpty) {
        existingKeys.add(checkKey);
      }
      _recentRaw.add(_RecentEntry(section, call));
    }
  }

  void _rebuildRecentDisplay() {
    recentCallList.value = _recentRaw.map(_buildRow).toList();
    _scheduleRecentCacheSave();
    _pruneSelection();
  }

  /// Multi-select: drop selected ids whose rows are no longer in the list
  /// (refresh / pagination). New rows are never auto-selected.
  void _pruneSelection() {
    if (selectedCallIds.isEmpty || isDeletingMultiple.value) return;
    final Set<String> present = recentCallList
        .map((e) => (e['callId'] ?? e['id'] ?? '').trim())
        .toSet();
    selectedCallIds.removeWhere((id) => !present.contains(id));
    if (selectedCallIds.isEmpty) isSelectionMode.value = false;
  }

  Map<String, String> _buildRow(_RecentEntry entry) {
    final CallingDetail call = entry.call;
    final RecentContact? contact = call.contact;
    final String rawCallId = (call.id ?? '').trim();

    String name = [
      contact?.firstName,
      contact?.lastName,
    ].whereType<String>().join(' ').trim();

    String mobileNo = (contact?.phoneNumber ?? '').trim();
    String avatar = (contact?.avatar ?? '').trim();

    final currentUserId =
        Global.storageServices.get(PrefConst.userId)?.toString() ?? '';

    String callerId = (contact?.id ?? '').trim();
    if (callerId.isEmpty || callerId == currentUserId) {
      if ((call.callerId ?? '').isNotEmpty && call.callerId != currentUserId) {
        callerId = call.callerId!.trim();
      } else if ((call.receiverId ?? '').isNotEmpty &&
          call.receiverId != currentUserId) {
        callerId = call.receiverId!.trim();
      } else {
        callerId = (call.callerId ?? call.receiverId ?? '').trim();
      }
    }

    final String targetGroupId =
        (call.groupId ?? contact?.groupId ?? '').trim();
    final String callTypeStr = (call.callType ?? '').trim().toLowerCase();
    final bool isDirectOrEscalatedGroup =
        targetGroupId.startsWith('direct_') ||
        (call.isGroup == true && targetGroupId.isEmpty);

    final bool isExplicitPrivate = call.isGroup == false ||
        callTypeStr == 'private' ||
        (call.type ?? '').toLowerCase() == 'private' ||
        (!isDirectOrEscalatedGroup &&
            call.isGroup != true &&
            (targetGroupId.isEmpty || targetGroupId == '0'));

    GroupsResData? matchedGroup;
    if (!isExplicitPrivate &&
        targetGroupId.isNotEmpty &&
        targetGroupId != '0' &&
        !targetGroupId.startsWith('direct_')) {
      final int? gId = int.tryParse(targetGroupId);
      matchedGroup = _groupController.groupData.firstWhereOrNull(
        (g) =>
            (g.id != null && g.id == gId) || g.id?.toString() == targetGroupId,
      );
    }

    final bool isGroupCall = !isExplicitPrivate &&
        (matchedGroup != null ||
            call.isGroup == true ||
            contact?.isGroup == true ||
            targetGroupId.startsWith('direct_') ||
            callTypeStr == 'group' ||
            (call.groupName != null && call.groupName!.trim().isNotEmpty) ||
            (contact?.groupName != null &&
                contact!.groupName!.trim().isNotEmpty));

    String resolvedGroupId = '';
    String memberCount = '0';

    if (isGroupCall) {
      resolvedGroupId = matchedGroup?.id?.toString() ??
          (targetGroupId.isNotEmpty ? targetGroupId : callerId);

      final String groupNameFound = (matchedGroup?.groupName ??
          call.groupName ??
          contact?.groupName ??
          '')
          .trim();

      if (groupNameFound.isNotEmpty) {
        name = groupNameFound;
      } else if (name.isEmpty || name.toLowerCase() == 'unknown') {
        name = resolvedGroupId.isNotEmpty
            ? appL10n.call_groupWithId(resolvedGroupId)
            : appL10n.call_kindGroupCall;
      }

      final String groupImg =
      (matchedGroup?.groupProfile ?? call.groupProfile ?? '').trim();
      if (groupImg.isNotEmpty) {
        avatar = groupImg;
      }

      memberCount = matchedGroup?.memberCount?.toString() ??
          call.memberCount?.toString() ??
          '0';
    } else {
      UserListData? matchedUser;
      if (callerId.isNotEmpty) {
        final int? contactUserId = int.tryParse(callerId);
        if (contactUserId != null) {
          matchedUser = allUserProfileData.firstWhereOrNull(
                (user) => user.userId == contactUserId,
          );
        }
      }

      if (matchedUser == null && mobileNo.isNotEmpty) {
        final String normMobile = normalizePhone(mobileNo);
        if (normMobile.isNotEmpty) {
          matchedUser = allUserProfileData.firstWhereOrNull(
                (user) => normalizePhone(user.mobileNo ?? '') == normMobile,
          );
        }
      }

      if (matchedUser != null) {
        if (mobileNo.isEmpty) {
          mobileNo = (matchedUser.mobileNo ?? '').trim();
        }

        if ((name.isEmpty || name.toLowerCase() == 'unknown') &&
            (matchedUser.name ?? '').isNotEmpty) {
          name = matchedUser.name!.trim();
        }

        if (avatar.isEmpty && (matchedUser.profileImage ?? '').isNotEmpty) {
          avatar = matchedUser.profileImage!.trim();
        }
      }

      if ((name.isEmpty || name.toLowerCase() == 'unknown') &&
          (call.callerName ?? '').trim().isNotEmpty &&
          call.callerId != currentUserId) {
        name = call.callerName!.trim();
      }

      if (name.isEmpty || name.toLowerCase() == 'unknown') {
        if (mobileNo.isNotEmpty) {
          name = formatPhoneForDisplay(mobileNo);
        } else if (callerId.isNotEmpty) {
          name = appL10n.call_userWithId(callerId);
        } else {
          name = appL10n.call_unknown;
        }
      }
    }

      final List<String> otherParticipantIds = <String>{
        for (final pId in (call.participantIds ?? const <String>[]))
          if (pId.trim().isNotEmpty && pId.trim() != currentUserId) pId.trim(),
      }.toList();

      return {
      'name': name.isEmpty ? appL10n.call_unknown : name,
      'phone': mobileNo.isNotEmpty ? mobileNo : callerId,
      // Stable English label: used for filter / icon logic only.
      'type': _composeTypeLabel(call, isGroup: isGroupCall),
      // Stable parts for the translated label (recentCallTypeLabel).
      ..._composeTypeParts(call, isGroup: isGroupCall),
      'time': _composeTimeLabel(entry),
      'avatar': avatar,
      'callType': (call.type ?? '').trim(),
      'recordCallType': callTypeStr,
      'linkToken': (call.linkToken ?? '').trim(),
      'callerId': callerId,
      'receiverId': (call.receiverId ?? '').trim(),
      'participantIds': otherParticipantIds.join(','),
      'mobileNo': mobileNo,
      'section': (call.section ?? entry.section).trim(),
      'isGroup': isGroupCall ? 'true' : 'false',
      'groupId': resolvedGroupId,
      'memberCount': memberCount,
      'localEntryId': entry.localId,
      'id': rawCallId,
      'callId': rawCallId,
      'apiTime': (call.time ?? '').trim(),
      'apiDate': (call.date ?? '').trim(),
      'apiDay': (call.day ?? '').trim(),
      'apiWeek': (call.week ?? '').trim(),
      'displayTime': (call.displayTime ?? '').trim(),
      'calledAt': (call.calledAt ?? '').trim(),
      'duration': _resolveDurationLabel(call),
      'rawDuration': (call.duration ?? '').trim(),
    };
  }

  String _resolveDurationLabel(CallingDetail call) {
    final String formatted = (call.formattedDuration ?? '').trim();
    if (formatted.isNotEmpty &&
        formatted != '0' &&
        formatted != '0s' &&
        formatted != '00:00') {
      return formatted;
    }
    final String raw = (call.duration ?? '').trim();
    if (raw.isEmpty || raw == '0' || raw == '00:00' || raw == '0s') return '';
    final int? sec = int.tryParse(raw);
    if (sec == null) return raw;
    if (sec <= 0) return '';
    final int mins = sec ~/ 60;
    final int rem = sec % 60;
    if (mins > 0) {
      return '${mins.toString().padLeft(2, '0')}:${rem.toString().padLeft(2, '0')}';
    }
    return '${sec}s';
  }

  String _composeTypeLabel(CallingDetail call, {bool isGroup = false}) {
    final String type = (call.type ?? '').trim().toLowerCase();
    final String direction = (call.direction ?? '').trim().toLowerCase();
    final String status = (call.status ?? '').trim().toLowerCase();

    String kind;
    if (type.contains('video')) {
      kind = 'Video';
    } else if (type.contains('audio')) {
      kind = 'Audio';
    } else {
      kind = type.isEmpty ? 'Call' : _capitalize(type);
    }

    final bool showGroupTag = isGroup && !kind.toLowerCase().contains('group');
    final String groupTag = showGroupTag ? 'Group ' : '';

    final bool isOutgoing = direction == 'outgoing' ||
        direction == 'out' ||
        direction == 'outbound';
    final bool isIncoming =
        direction == 'incoming' || direction == 'in' || direction == 'inbound';

    if (status.contains('missed')) return 'Missed $groupTag$kind Call';
    if (status.contains('busy') || status.contains('on_another_call')) {
      return 'Busy $groupTag$kind Call';
    }
    if (status.contains('cancel') ||
        status.contains('reject') ||
        status.contains('declin')) {
      return 'Rejected $groupTag$kind Call';
    }
    if (isOutgoing) return 'Outgoing $groupTag$kind Call';
    if (isIncoming) return 'Incoming $groupTag$kind Call';
    return '$groupTag$kind Call';
  }

  /// Stable (English, lower-case) parts of the call type, used by
  /// [recentCallTypeLabel] to show the translated label.
  Map<String, String> _composeTypeParts(CallingDetail call,
      {bool isGroup = false}) {
    final String type = (call.type ?? '').trim().toLowerCase();
    final String direction = (call.direction ?? '').trim().toLowerCase();
    final String status = (call.status ?? '').trim().toLowerCase();

    String kind;
    if (type.contains('video')) {
      kind = 'video';
    } else if (type.contains('audio')) {
      kind = 'audio';
    } else {
      kind = type.isEmpty ? 'call' : _capitalize(type);
    }
    final bool showGroupTag = isGroup && !kind.toLowerCase().contains('group');

    String typeStatus = '';
    if (status.contains('missed')) {
      typeStatus = 'missed';
    } else if (status.contains('busy') || status.contains('on_another_call')) {
      typeStatus = 'busy';
    } else if (status.contains('cancel') ||
        status.contains('reject') ||
        status.contains('declin')) {
      typeStatus = 'rejected';
    } else if (direction == 'outgoing' ||
        direction == 'out' ||
        direction == 'outbound') {
      typeStatus = 'outgoing';
    } else if (direction == 'incoming' ||
        direction == 'in' ||
        direction == 'inbound') {
      typeStatus = 'incoming';
    }
    return {
      'typeStatus': typeStatus,
      'typeKind': kind,
      'typeGroup': showGroupTag ? 'true' : 'false',
    };
  }

  String _composeTimeLabel(_RecentEntry entry) {
    final CallingDetail call = entry.call;

    if ((call.displayTime ?? '').trim().isNotEmpty) {
      String dt = call.displayTime!.trim();
      final bool isToday = entry.section.toLowerCase() == 'today' ||
          (call.date ?? '').toLowerCase().contains('today') ||
          (call.day ?? '').toLowerCase().contains('today');
      if (isToday) {
        dt = dt
            .replaceAll(RegExp(r'^today,?\s*', caseSensitive: false), '')
            .trim();
      }
      final bool isYesterday = entry.section.toLowerCase() == 'yesterday' ||
          (call.date ?? '').toLowerCase().contains('yesterday') ||
          (call.day ?? '').toLowerCase().contains('yesterday');
      if (isYesterday) {
        dt = dt
            .replaceAll(RegExp(r'^yesterday,?\s*', caseSensitive: false), '')
            .trim();
      }
      return dt;
    }

    final String apiTime = (call.time ?? '').trim();
    final String apiDate = (call.date ?? '').trim();
    final String apiDay = (call.day ?? '').trim();
    final String apiWeek = (call.week ?? '').trim();
    final String sec = (call.section ?? entry.section).trim().toLowerCase();

    String cleanTime = apiTime
        .replaceAll(
        RegExp(r'^(today|yesterday),?\s*', caseSensitive: false), '')
        .trim();

    if (cleanTime.isEmpty && (call.calledAt ?? '').isNotEmpty) {
      final DateTime? dt = DateTime.tryParse(call.calledAt!);
      if (dt != null) {
        cleanTime = appTime(dt);
      }
    }

    final bool isToday = sec == 'today' ||
        apiDate.toLowerCase().contains('today') ||
        apiDay.toLowerCase().contains('today');

    if (isToday) {
      return cleanTime.isNotEmpty ? cleanTime : apiTime;
    }

    final bool isYesterday = sec == 'yesterday' ||
        apiDate.toLowerCase().contains('yesterday') ||
        apiDay.toLowerCase().contains('yesterday');

    if (isYesterday) {
      cleanTime = cleanTime
          .replaceAll(RegExp(r'^yesterday,?\s*', caseSensitive: false), '')
          .trim();
      if (cleanTime.isNotEmpty) {
        return cleanTime;
      }
      final String timeWithoutYesterday = apiTime
          .replaceAll(RegExp(r'^yesterday,?\s*', caseSensitive: false), '')
          .trim();
      return timeWithoutYesterday.isNotEmpty
          ? timeWithoutYesterday
          : appL10n.common_yesterday;
    }

    if (apiDay.isNotEmpty &&
        apiDay.toLowerCase() != 'today' &&
        apiDay.toLowerCase() != 'yesterday') {
      final String dayTitle = _capitalize(apiDay);
      return cleanTime.isNotEmpty ? '$dayTitle, $cleanTime' : dayTitle;
    }

    if (apiDate.isNotEmpty) {
      final String formattedDate = _formatDate(apiDate);
      return cleanTime.isNotEmpty
          ? '$formattedDate, $cleanTime'
          : formattedDate;
    }

    if (apiWeek.isNotEmpty) {
      return cleanTime.isNotEmpty ? '$apiWeek, $cleanTime' : apiWeek;
    }

    if ((call.calledAt ?? '').isNotEmpty) {
      final String formattedDate = _formatDate(call.calledAt!);
      return cleanTime.isNotEmpty
          ? '$formattedDate, $cleanTime'
          : formattedDate;
    }

    return cleanTime.isNotEmpty ? cleanTime : apiTime;
  }

  String _formatDate(String raw) {
    final DateTime? dt = DateTime.tryParse(raw);
    if (dt != null) {
      return appDateFormat('d MMM').format(dt);
    }
    return raw;
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  void setRecentCallFilter(String value) {
    if (recentCallFilter.value == value) return;
    recentCallFilter.value = value;
  }

  List<Map<String, String>> get filteredRecentCalls {
    final String query = _query;
    final String filter = recentCallFilter.value;
    final String queryDigits = normalizePhone(query);

    return recentCallList.where((call) {
      final String name = (call['name'] ?? '').toLowerCase().trim();
      final String type = (call['type'] ?? '').toLowerCase();
      final String callerId = (call['callerId'] ?? '').trim();
      final String mobileNo = (call['mobileNo'] ?? '').trim();
      final String groupId = (call['groupId'] ?? '').trim();
      final String day = (call['apiDay'] ?? '').toLowerCase().trim();
      final String date = (call['apiDate'] ?? '').toLowerCase().trim();
      final String week = (call['apiWeek'] ?? '').toLowerCase().trim();
      final String phone = (call['phone'] ?? '').trim();

      final String normalizedCallerId = normalizePhone(callerId);
      final String normalizedMobileNo = normalizePhone(mobileNo);
      final String normalizedPhone = normalizePhone(phone);

      final bool nameMatch = query.isNotEmpty && name.contains(query);

      final bool callerIdMatch = (query.isNotEmpty &&
          callerId.contains(query)) ||
          (queryDigits.isNotEmpty && normalizedCallerId.contains(queryDigits));

      final bool mobileMatch = (query.isNotEmpty &&
          (mobileNo.contains(query) || phone.contains(query))) ||
          (queryDigits.isNotEmpty &&
              (normalizedMobileNo.contains(queryDigits) ||
                  normalizedPhone.contains(queryDigits)));

      final bool t9Match =
          queryDigits.isNotEmpty && _matchesT9(name, queryDigits);

      final bool groupMatch =
          query.isNotEmpty && (groupId.contains(query) || name.contains(query));

      final bool apiDateMatch = query.isNotEmpty &&
          (day.contains(query) || date.contains(query) || week.contains(query));

      final bool matchQuery = query.isEmpty ||
          nameMatch ||
          callerIdMatch ||
          mobileMatch ||
          t9Match ||
          groupMatch ||
          apiDateMatch ||
          type.contains(query);

      bool matchFilter = filter == 'All';

      if (filter == 'Missed') {
        matchFilter = type.contains('missed');
      } else if (filter == 'Outgoing') {
        matchFilter = type.contains('outgoing');
      } else if (filter == 'Incoming') {
        matchFilter = type.contains('incoming');
      }

      return matchQuery && matchFilter;
    }).toList();
  }

  Map<String, List<Map<String, String>>> get groupedRecentCalls {
    final Map<String, List<Map<String, String>>> groups = {};

    for (final call in filteredRecentCalls) {
      final String rawSec = (call['section'] ?? '').trim();
      final String secTitle = formatSectionTitle(rawSec);

      groups.putIfAbsent(secTitle, () => <Map<String, String>>[]).add(call);
    }

    return groups;
  }

  List<GroupsResData> get filteredGroups {
    final String query = _query;
    if (query.isEmpty) return _groupController.groupData;
    return _groupController.groupData.where((group) {
      final String name = (group.groupName ?? '').toLowerCase();
      final String code = (group.groupCode ?? '').toLowerCase();
      return name.contains(query) || code.contains(query);
    }).toList();
  }

  bool get isGroupsLoading => _groupController.groupDataLoading.value;
  String get groupsError => _groupController.responseError.value;
  List<GroupsResData> get groups => _groupController.groupData;

  String get _query {
    if (isDialPadOpen.value && dialNumber.value.trim().isNotEmpty) {
      return dialNumber.value.trim().toLowerCase();
    }
    return searchQuery.value.trim().toLowerCase();
  }

  void switchTab(int index) {
    if (selectedTab.value != index) {
      selectedTab.value = index;
      exitSelectionMode();
    }
    if (isDialPadOpen.value) {
      isDialPadOpen.value = false;
    }
    clearDialNumber();
    clearSearch();
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
    filterUsers(value);
  }

  void loadGroups() => _groupController.getGroupData();

  List<UserListData> get dialSuggestions {
    final input = dialNumber.value.trim();
    if (input.isEmpty) return [];

    final String queryDigits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (queryDigits.isEmpty) return [];

    final List<UserListData> allSources = [];
    allSources.addAll(allUserProfileData);
    if (Get.isRegistered<ContactController>()) {
      final contactCtrl = Get.find<ContactController>();
      allSources.addAll(contactCtrl.allUserProfileData);
      allSources.addAll(contactCtrl.inviteUsers);
    } else {
      try {
        final contactCtrl = ContactController.instance;
        allSources.addAll(contactCtrl.allUserProfileData);
        allSources.addAll(contactCtrl.inviteUsers);
      } catch (_) {}
    }

    final Set<String> seen = {};
    final List<UserListData> results = [];

    for (final user in allSources) {
      final String rawPhone = (user.mobileNo ?? '').trim();
      final String digitsOnly = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
      if (digitsOnly.isEmpty && (user.name ?? '').isEmpty) continue;

      final String normPhone = normalizePhone(rawPhone);
      final String key =
      (user.userId != null) ? 'u_${user.userId}' : 'p_$normPhone';
      if (!seen.add(key)) continue;

      final bool phoneMatch =
          digitsOnly.contains(queryDigits) || normPhone.contains(queryDigits);
      final bool t9Match =
          queryDigits.length >= 2 && _matchesT9(user.name ?? '', queryDigits);

      if (phoneMatch || t9Match) {
        results.add(user);
        if (results.length >= 10) break;
      }
    }

    return results;
  }

  final Set<String> _deletingCallIds = <String>{};
  bool isDeletingCall(String callId) => _deletingCallIds.contains(callId);

  Future<bool> deleteRecentCall(
      Map<String, String> call, {
        @visibleForTesting
        Future<CommonResponse> Function({required String callId})? apiCall,
      }) async {
    final String localEntryId = call['localEntryId'] ?? '';
    final String callId = (call['callId'] ?? call['id'] ?? '').trim();

    if (callId.isEmpty) {
      Utils().fluttertoast(appL10n.call_callIdNotFound);
      return false;
    }

    if (_deletingCallIds.contains(callId)) {
      return false;
    }
    _deletingCallIds.add(callId);

    try {
      final CommonResponse response = apiCall != null
          ? await apiCall(callId: callId)
          : await CallRepo.deleteSingleCallHistory(callId: callId);

      if (response.status == true) {
        if (localEntryId.isNotEmpty) {
          _recentRaw.removeWhere((e) => e.localId == localEntryId);
          recentCallList.removeWhere((e) => e['localEntryId'] == localEntryId);
        } else {
          final idx =
          _recentRaw.indexWhere((e) => (e.call.id ?? '').trim() == callId);
          if (idx != -1) {
            _recentRaw.removeAt(idx);
          }
          recentCallList.removeWhere((e) => (e['callId'] ?? e['id']) == callId);
        }

        if (_recentRaw.isNotEmpty) {
          _rebuildRecentDisplay();
        } else {
          _scheduleRecentCacheSave(); // last call removed: save the empty list
        }

        Utils().fluttertoast(response.message?.isNotEmpty == true
            ? response.message!
            : appL10n.call_entryDeleted);
        return true;
      } else {
        Utils().fluttertoast(response.message?.isNotEmpty == true
            ? response.message!
            : appL10n.call_entryDeleteFailed);
        return false;
      }
    } catch (e) {
      Utils().fluttertoast(appL10n.call_entryDeleteFailedError(e.toString()));
      return false;
    } finally {
      _deletingCallIds.remove(callId);
    }
  }

  void enterSelectionMode() {
    isSelectionMode.value = true;
    selectedCallIds.clear();
  }

  void exitSelectionMode() {
    isSelectionMode.value = false;
    selectedCallIds.clear();
  }

  void toggleCallSelection(String callId) {
    final cleanId = callId.trim();
    if (cleanId.isEmpty) return;
    if (selectedCallIds.contains(cleanId)) {
      selectedCallIds.remove(cleanId);
      // Multi-select: last row unselected → leave selection mode.
      if (selectedCallIds.isEmpty) isSelectionMode.value = false;
    } else {
      selectedCallIds.add(cleanId);
    }
  }

  void selectAllCalls() {
    final allIds = recentCallList
        .map((e) => (e['callId'] ?? e['id'] ?? '').trim())
        .where((id) => id.isNotEmpty);
    selectedCallIds.addAll(allIds);
  }

  /// Multi-select: "Unselect all" → n becomes 0 → selection mode ends.
  void clearSelection() {
    selectedCallIds.clear();
    isSelectionMode.value = false;
  }

  // ---------------------------------------------------------------------------
  // Multi-select (Recent calls): long-press → select → bulk delete.
  // ---------------------------------------------------------------------------

  /// Long-press on a row → selection mode with that row selected.
  void startSelection(String callId) {
    final cleanId = callId.trim();
    if (cleanId.isEmpty || isDeletingMultiple.value) return;
    selectedCallIds
      ..clear()
      ..add(cleanId);
    isSelectionMode.value = true;
  }

  void toggle(String callId) => toggleCallSelection(callId);

  /// Ids of the rows currently visible (respects search / filter), so
  /// "Select all" never picks calls the user can't see.
  List<String> get _visibleRecentCallIds => filteredRecentCalls
      .map((e) => (e['callId'] ?? e['id'] ?? '').trim())
      .where((id) => id.isNotEmpty)
      .toList();

  bool get areAllVisibleSelected {
    final ids = _visibleRecentCallIds;
    return ids.isNotEmpty && ids.every(selectedCallIds.contains);
  }

  void selectAll() {
    if (isDeletingMultiple.value) return;
    selectedCallIds.addAll(_visibleRecentCallIds);
  }

  void _showSnackbar(String message, {bool isError = false}) {
    if (Get.context == null) return;
    Get.closeCurrentSnackbar();
    Get.rawSnackbar(
      message: message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor:
          isError ? const Color(0xFFDC2626) : const Color(0xFF1E1B4B),
      margin: const EdgeInsets.all(12),
      borderRadius: 12,
      duration: const Duration(seconds: 2),
    );
  }

  /// Optimistic bulk delete with the existing bulk endpoint
  /// (DELETE /history, body {"callIds": [...]}). Rows disappear at once;
  /// the bulk call is all-or-nothing, so on failure every row comes back
  /// in its old place and stays selected for a retry.
  Future<void> deleteSelected({
    @visibleForTesting
    Future<CommonResponse> Function({required List<String> callIds})? apiCall,
  }) async {
    if (selectedCallIds.isEmpty || isDeletingMultiple.value) return;
    isDeletingMultiple.value = true;

    final List<String> ids = selectedCallIds.toList();
    final Set<String> idSet = ids.toSet();
    final List<_RecentEntry> before = List<_RecentEntry>.of(_recentRaw);

    _recentRaw.removeWhere((e) => idSet.contains((e.call.id ?? '').trim()));
    _rebuildRecentDisplay();

    bool ok = false;
    try {
      final CommonResponse response = apiCall != null
          ? await apiCall(callIds: ids)
          : await CallRepo.deleteMultipleCallHistory(callIds: ids);
      ok = response.status == true;
    } catch (_) {
      ok = false;
    }

    if (!ok) {
      // Restore the removed rows in place; keep rows that arrived meanwhile
      // (pagination) after them.
      final Set<_RecentEntry> current = _recentRaw.toSet();
      final Set<_RecentEntry> beforeSet = before.toSet();
      final List<_RecentEntry> restored = <_RecentEntry>[
        for (final e in before)
          if (current.contains(e) || idSet.contains((e.call.id ?? '').trim()))
            e,
        for (final e in _recentRaw)
          if (!beforeSet.contains(e)) e,
      ];
      _recentRaw
        ..clear()
        ..addAll(restored);
    }

    isDeletingMultiple.value = false;
    _rebuildRecentDisplay();

    final int n = ids.length;
    if (ok) {
      exitSelectionMode();
      _showSnackbar(appL10n.call_callsDeleted(n));
    } else {
      selectedCallIds
        ..clear()
        ..addAll(ids);
      isSelectionMode.value = true;
      _showSnackbar(appL10n.call_callsDeleteFailed(n), isError: true);
    }
  }

  Future<bool> deleteSelectedRecentCalls({
    @visibleForTesting
    Future<CommonResponse> Function({required List<String> callIds})? apiCall,
  }) async {
    if (selectedCallIds.isEmpty || isDeletingMultiple.value) return false;
    isDeletingMultiple.value = true;
    final List<String> idsToDelete = selectedCallIds.toList();

    try {
      final CommonResponse response = apiCall != null
          ? await apiCall(callIds: idsToDelete)
          : await CallRepo.deleteMultipleCallHistory(callIds: idsToDelete);

      if (response.status == true) {
        final Set<String> toRemove = idsToDelete.toSet();
        _recentRaw
            .removeWhere((e) => toRemove.contains((e.call.id ?? '').trim()));
        recentCallList.removeWhere(
                (e) => toRemove.contains((e['callId'] ?? e['id'] ?? '').trim()));

        if (_recentRaw.isNotEmpty) {
          _rebuildRecentDisplay();
        } else {
          _scheduleRecentCacheSave(); // last call removed: save the empty list
        }

        selectedCallIds.clear();
        isSelectionMode.value = false;

        Utils().fluttertoast(response.message?.isNotEmpty == true
            ? response.message!
            : appL10n.call_selectedDeleted);
        return true;
      } else {
        Utils().fluttertoast(response.message?.isNotEmpty == true
            ? response.message!
            : appL10n.call_selectedDeleteFailed);
        return false;
      }
    } catch (e) {
      Utils().fluttertoast(appL10n.call_selectedDeleteFailedError(e.toString()));
      return false;
    } finally {
      isDeletingMultiple.value = false;
    }
  }

  Future<bool> clearAllRecentCalls({
    @visibleForTesting
    Future<CommonResponse> Function()? apiCall,
  }) async {
    if (isClearingAll.value) return false;
    isClearingAll.value = true;

    try {
      final CommonResponse response = apiCall != null
          ? await apiCall()
          : await CallRepo.clearAllCallHistory();

      if (response.status == true) {
        _recentRaw.clear();
        recentCallList.clear();
        _scheduleRecentCacheSave(); // no ghost calls after a restart (R5)
        selectedCallIds.clear();
        isSelectionMode.value = false;
        hasMoreRecentCalls.value = false;

        Utils().fluttertoast(response.message?.isNotEmpty == true
            ? response.message!
            : appL10n.call_historyCleared);
        return true;
      } else {
        Utils().fluttertoast(response.message?.isNotEmpty == true
            ? response.message!
            : appL10n.call_historyClearFailed);
        return false;
      }
    } catch (e) {
      Utils().fluttertoast(appL10n.call_historyClearFailedError(e.toString()));
      return false;
    } finally {
      isClearingAll.value = false;
    }
  }
}

class _RecentEntry {
  _RecentEntry(this.section, this.call)
      : localId = '${call.id ?? ""}_${_counter++}';

  static int _counter = 0;
  final String localId;
  final String section;
  final CallingDetail call;
}
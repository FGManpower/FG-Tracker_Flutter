import 'dart:async';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/modules/call/widget/call_widget.dart'
    show normalizePhone;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../Data/Repositories/GetMessageRepo.dart';
import '../../../Data/Services/Share/app_share_service.dart';
import '../../../Data/Services/Share/share_payload.dart';
import '../../../Data/Services/Share/share_validation_service.dart';
import '../../../Data/Services/Socket/Socket_Message_Services.dart';
import '../../../Data/Services/app_cache.dart';
import '../../../Model/GetMessage.dart';
import '../../../Model/ForwardMessageModel.dart';
import '../../../Model/MemberDataRes.dart';
import '../../../Core/util/chat_navigation.dart';
import '../../call/Controller/contact_controller.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:flutter/foundation.dart'
    show kDebugMode; // TODO(fwd-diagnostics)

class ForwardMessageController extends GetxController {
  ForwardMessageController({
    Future<ForwardListResponse> Function()? fetchForwardList,
    Map<String, String> Function()? phoneBookReader,
    Future<List<Map<String, dynamic>>> Function()? readDiskCache,
    Future<bool> Function(List<Map<String, dynamic>> items, {String? uid})?
        writeDiskCache,
    String Function()? userIdReader,
  })  : _fetchForwardListOverride = fetchForwardList,
        _phoneBookReader = phoneBookReader,
        _readDiskCacheOverride = readDiskCache,
        _writeDiskCacheOverride = writeDiskCache,
        _userIdReader = userIdReader;

  final Future<ForwardListResponse> Function()? _fetchForwardListOverride;
  final Map<String, String> Function()? _phoneBookReader;
  final Future<List<Map<String, dynamic>>> Function()? _readDiskCacheOverride;
  final Future<bool> Function(List<Map<String, dynamic>> items, {String? uid})?
      _writeDiskCacheOverride;
  final String Function()? _userIdReader;

  // Session memory cache so re-opening Share / Forward renders on frame 0.
  static ForwardListResponse? _cachedResponse;
  static DateTime? _cachedAt;
  static String? _cachedForUserId;
  static bool _logoutHooked = false;
  static Future<void>? _inFlightPreWarm;
  static const Duration _sessionFreshWindow = Duration(seconds: 45);
  static const Duration _searchDebounceDelay = Duration(milliseconds: 120);

  /// Clears in-memory Forward list session cache (called on logout / account switch).
  static void clearSessionCache() {
    _cachedResponse = null;
    _cachedAt = null;
    _cachedForUserId = null;
    _inFlightPreWarm = null;
  }

  static void _ensureLogoutListener() {
    if (_logoutHooked) return;
    _logoutHooked = true;
    AppCache.addLogoutListener(clearSessionCache);
  }

  static String _defaultUserIdReader() {
    try {
      return Global.storageServices.get(PrefConst.userId)?.toString().trim() ??
          '';
    } catch (_) {
      return '';
    }
  }

  String _currentUserId() => (_userIdReader ?? _defaultUserIdReader)();

  /// Silently warms disk & network caches in the background so opening Share /
  /// Forward has data ready on Frame 0. Deduplicates concurrent calls.
  static Future<void> preWarm({
    Future<ForwardListResponse> Function()? fetchForwardList,
    Future<List<Map<String, dynamic>>> Function()? readDiskCache,
    Future<bool> Function(List<Map<String, dynamic>> items, {String? uid})?
        writeDiskCache,
    String Function()? userIdReader,
  }) {
    _ensureLogoutListener();
    final existing = _inFlightPreWarm;
    if (existing != null) return existing;

    final future = _doPreWarm(
      fetchForwardList: fetchForwardList,
      readDiskCache: readDiskCache,
      writeDiskCache: writeDiskCache,
      userIdReader: userIdReader,
    ).whenComplete(() => _inFlightPreWarm = null);

    _inFlightPreWarm = future;
    return future;
  }

  static Future<void> _doPreWarm({
    Future<ForwardListResponse> Function()? fetchForwardList,
    Future<List<Map<String, dynamic>>> Function()? readDiskCache,
    Future<bool> Function(List<Map<String, dynamic>> items, {String? uid})?
        writeDiskCache,
    String Function()? userIdReader,
  }) async {
    try {
      final uid = (userIdReader ?? _defaultUserIdReader)();
      if (uid.isEmpty) return;

      final cachedAt = _cachedAt;
      if (_cachedResponse != null &&
          _cachedForUserId == uid &&
          cachedAt != null &&
          DateTime.now().difference(cachedAt) < _sessionFreshWindow) {
        return;
      }

      if (_cachedForUserId != null && _cachedForUserId != uid) {
        clearSessionCache();
      }

      // 1) Warm RAM from encrypted local Hive cache first.
      if (_cachedResponse == null) {
        final rows = await (readDiskCache != null
            ? readDiskCache()
            : AppCache.read(AppCache.forwardList));
        final diskResp = _deserializeFromCache(rows);
        if (diskResp != null && _currentUidMatches(uid, userIdReader)) {
          _cachedResponse = diskResp;
          _cachedAt ??= DateTime.fromMillisecondsSinceEpoch(0);
          _cachedForUserId = uid;
        }
      }

      // 2) Refresh quietly from network in background.
      final fresh = await (fetchForwardList ?? MessageRepo.getForwardList)();
      if (fresh.status == true && _currentUidMatches(uid, userIdReader)) {
        _cachedResponse = fresh;
        _cachedAt = DateTime.now();
        _cachedForUserId = uid;
        final encoded = _serializeForCache(fresh);
        if (encoded.isNotEmpty) {
          unawaited(
            writeDiskCache != null
                ? writeDiskCache(encoded, uid: uid)
                : AppCache.write(AppCache.forwardList, encoded, uid: uid),
          );
        }
      }
    } catch (_) {}
  }

  static bool _currentUidMatches(
    String expectedUid,
    String Function()? userIdReader,
  ) {
    final nowUid = (userIdReader ?? _defaultUserIdReader)();
    return nowUid == expectedUid && expectedUid.isNotEmpty;
  }

  static List<Map<String, dynamic>> _serializeForCache(
    ForwardListResponse response,
  ) {
    return [
      for (final d in response.recentChats)
        <String, dynamic>{'_section': 'recent', ...d.toJson()},
      for (final d in response.destinations)
        <String, dynamic>{'_section': 'dest', ...d.toJson()},
    ];
  }

  static ForwardListResponse? _deserializeFromCache(
    List<Map<String, dynamic>> rows,
  ) {
    if (rows.isEmpty) return null;
    final recent = <ForwardDestination>[];
    final destinations = <ForwardDestination>[];
    for (final row in rows) {
      final section = row['_section']?.toString();
      final dest = ForwardDestination.fromJson(row);
      if (section == 'recent') {
        recent.add(dest);
      } else {
        destinations.add(dest);
      }
    }
    if (recent.isEmpty && destinations.isEmpty) return null;
    return ForwardListResponse(
      status: true,
      recentChats: recent,
      destinations: destinations,
    );
  }

  late MessageData message;
  List<MessageData> messages = <MessageData>[];
  SharePayload? sharePayload;

  bool get isShareMode => sharePayload != null;

  final TextEditingController searchController = TextEditingController();

  final RxList<ForwardDestination> destinations = <ForwardDestination>[].obs;
  final RxList<ForwardDestination> filteredDestinations =
      <ForwardDestination>[].obs;
  final RxList<ForwardDestination> selectedDestinations =
      <ForwardDestination>[].obs;
  final RxSet<String> selectedKeys = <String>{}.obs;
  final RxList<ForwardDestination> recentChats = <ForwardDestination>[].obs;

  final RxList<ForwardDestination> allGroups = <ForwardDestination>[].obs;

  final RxList<ForwardDestination> myContacts = <ForwardDestination>[].obs;

  final RxList<ForwardDestination> otherContacts = <ForwardDestination>[].obs;

  final List<ForwardDestination> _allRecentChats = [];
  final List<ForwardDestination> _allGroups = [];
  final List<ForwardDestination> _allMyContacts = [];
  final List<ForwardDestination> _allOtherContacts = [];
  final RxBool isLoading = false.obs;
  final RxBool isForwarding = false.obs;
  late String sourceType;
  bool isSingleMediaSubset = false;
  final RxString responseError = ''.obs;

  ForwardListResponse? _latestServerResponse;
  Timer? _searchDebounce;
  Worker? _contactLoadWorker;
  bool _contactRefreshInFlight = false;

  @override
  void onInit() {
    super.onInit();

    final arguments = Get.arguments;

    if (arguments == null) {
      Get.back();
      return;
    }

    if (arguments["sharePayload"] is SharePayload) {
      if (!ShareValidationService.isUserAuthenticated()) {
        AppShareService.instance
            .savePendingShare(arguments["sharePayload"] as SharePayload);
        Get.back();
        return;
      }
      sharePayload = arguments["sharePayload"] as SharePayload;
      sourceType = arguments["sourceType"]?.toString() ?? sharePayload!.source;
      loadForwardList();
      return;
    }

    if (arguments["message"] == null) {
      Get.back();
      return;
    }

    message = arguments["message"] as MessageData;
    if (arguments["messages"] is List) {
      messages = (arguments["messages"] as List)
          .whereType<MessageData>()
          .toList();
    }
    if (messages.isEmpty) {
      messages = [message];
    }
    sourceType = arguments["sourceType"] ?? "private";
    isSingleMediaSubset = arguments["isSingleMediaSubset"] == true;

    loadForwardList();
  }

  Map<String, String> _readPhoneBook() {
    if (_phoneBookReader != null) return _phoneBookReader();
    return ContactController.instance.phoneContactNameMap;
  }

  ForwardDestination _cloneDestination(
    ForwardDestination d, {
    String? name,
  }) {
    return ForwardDestination(
      id: d.id,
      userId: d.userId,
      groupId: d.groupId,
      type: d.type,
      name: name ?? d.name,
      mobileNo: d.mobileNo,
      image: d.image,
      profileImage: d.profileImage,
      groupProfile: d.groupProfile,
      isPinned: d.isPinned,
      lastActivityAt: d.lastActivityAt,
    );
  }

  void _applyResponse(
    ForwardListResponse response,
    Map<String, String> phoneBook,
  ) {
    _latestServerResponse = response;

    ForwardDestination? matchContactCopy(ForwardDestination user) {
      final phone = normalizePhone(user.mobileNo ?? '');
      if (phone.isEmpty) return null;
      final contactName = phoneBook[phone];
      if (contactName == null || contactName.trim().isEmpty) return null;
      return _cloneDestination(user, name: contactName.trim());
    }

    final List<ForwardDestination> matchedUsers = [];
    final List<ForwardDestination> groupList = [];
    for (final item in response.destinations) {
      if (item.isGroup) {
        groupList.add(item);
      } else {
        final matched = matchContactCopy(item);
        if (matched != null) {
          matchedUsers.add(matched);
        }
      }
    }

    final List<ForwardDestination> enrichedRecent = [
      for (final item in response.recentChats)
        item.isGroup ? item : (matchContactCopy(item) ?? item),
    ];
    final List<ForwardDestination> matchedRecent =
        _sortLikeChatList(_dedupeByChatKey(enrichedRecent));

    destinations.assignAll([...groupList, ...matchedUsers]);
    filteredDestinations.assignAll([...groupList, ...matchedUsers]);

    _allRecentChats
      ..clear()
      ..addAll(matchedRecent);

    _allGroups
      ..clear()
      ..addAll(groupList);

    _allMyContacts
      ..clear()
      ..addAll(matchedUsers);

    _allOtherContacts.clear();

    _applyForwardSearch(searchController.text);
  }

  void _startBackgroundContactRefresh() {
    if (_phoneBookReader != null || _contactRefreshInFlight || isClosed) return;
    _contactRefreshInFlight = true;
    unawaited(_runBackgroundContactRefresh());
  }

  Future<void> _runBackgroundContactRefresh() async {
    try {
      final contactController = ContactController.instance;
      if (contactController.phoneContactNameMap.isEmpty) {
        if (!contactController.isContactPermissionGranted.value) {
          await contactController.checkContactPermission(prompt: false);
        } else if (!contactController.contactLoading.value) {
          await contactController.getRegisteredContacts();
        }
        if (contactController.contactLoading.value && !isClosed) {
          await _waitForContactLoadDone(contactController);
        }
      }
      if (isClosed) return;
      final latest = _latestServerResponse;
      final phoneBook = _readPhoneBook();
      if (latest != null && phoneBook.isNotEmpty) {
        _applyResponse(latest, phoneBook);
      }
    } catch (_) {
    } finally {
      _contactRefreshInFlight = false;
    }
  }

  Future<void> _waitForContactLoadDone(
    ContactController contactController,
  ) async {
    if (!contactController.contactLoading.value) return;
    final completer = Completer<void>();
    late final Worker worker;
    worker = ever<bool>(contactController.contactLoading, (loading) {
      if (!loading && !completer.isCompleted) {
        completer.complete();
      }
    });
    _contactLoadWorker = worker;
    try {
      await completer.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () {},
      );
    } finally {
      worker.dispose();
      if (identical(_contactLoadWorker, worker)) {
        _contactLoadWorker = null;
      }
    }
  }

  Future<void> loadForwardList() async {
    _ensureLogoutListener();
    final uid = _currentUserId();
    responseError.value = '';
    bool hasShownData = false;

    try {
      // Layer 1: In-memory session cache (0ms, frame-0 render)
      if (_cachedResponse != null && _cachedForUserId == uid) {
        _applyResponse(_cachedResponse!, _readPhoneBook());
        isLoading.value = false;
        hasShownData = true;
      } else {
        if (_cachedForUserId != null && _cachedForUserId != uid) {
          clearSessionCache();
        }
        isLoading.value = true;

        // Layer 2: Encrypted Hive disk cache
        final rows = await (_readDiskCacheOverride != null
            ? _readDiskCacheOverride()
            : AppCache.read(AppCache.forwardList));
        if (isClosed) return;
        final diskResp = _deserializeFromCache(rows);
        if (diskResp != null && _currentUserId() == uid) {
          _cachedResponse = diskResp;
          _cachedAt ??= DateTime.fromMillisecondsSinceEpoch(0);
          _cachedForUserId = uid;
          _applyResponse(diskResp, _readPhoneBook());
          isLoading.value = false;
          hasShownData = true;
        }
      }

      // Start phonebook warm-up concurrently without blocking list render
      if (_readPhoneBook().isEmpty) {
        _startBackgroundContactRefresh();
      }

      // Layer 3: Fresh network fetch (JSON decoded in background isolate)
      final response =
          await (_fetchForwardListOverride ?? MessageRepo.getForwardList)();
      if (isClosed) return;
      _fwdLogResponse(response); // TODO(fwd-diagnostics)

      if (response.status == false) {
        if (!hasShownData) {
          responseError.value =
              response.message ?? appL10n.chatList_forwardListLoadFailed;
          destinations.clear();
          filteredDestinations.clear();
          _clearDisplayLists();
        }
        return;
      }

      final phoneBook = _readPhoneBook();
      _applyResponse(response, phoneBook);
      isLoading.value = false;
      hasShownData = true;

      if (_currentUserId() == uid) {
        _cachedResponse = response;
        _cachedAt = DateTime.now();
        _cachedForUserId = uid;
        final encoded = _serializeForCache(response);
        if (encoded.isNotEmpty) {
          unawaited(
            _writeDiskCacheOverride != null
                ? _writeDiskCacheOverride(encoded, uid: uid)
                : AppCache.write(AppCache.forwardList, encoded, uid: uid),
          );
        }
      }

      if (phoneBook.isEmpty) {
        _startBackgroundContactRefresh();
      }
    } catch (e) {
      if (!hasShownData) {
        responseError.value = appL10n.chatList_forwardListLoadFailed;
        destinations.clear();
        filteredDestinations.clear();
        _clearDisplayLists();
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// One row per chat: "group_<id>" / "private_<id>", so a private chat and a
  /// group with the same id are never merged. Rows without an id are kept.
  List<ForwardDestination> _dedupeByChatKey(List<ForwardDestination> items) {
    final seen = <String>{};
    return [
      for (final d in items)
        if (d.targetId == null || seen.add('${d.type}_${d.targetId}')) d,
    ];
  }

  /// Chat List order: pinned first, then newest activity. Rows without a
  /// time keep the server's order (stable sort).
  List<ForwardDestination> _sortLikeChatList(List<ForwardDestination> items) {
    DateTime? at(ForwardDestination d) =>
        DateTime.tryParse(d.lastActivityAt ?? '')?.toUtc();
    final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
    indexed.sort((a, b) {
      if (a.$2.isPinned != b.$2.isPinned) return a.$2.isPinned ? -1 : 1;
      final ta = at(a.$2);
      final tb = at(b.$2);
      if (ta != null && tb != null && ta != tb) return tb.compareTo(ta);
      return a.$1.compareTo(b.$1);
    });
    return [for (final e in indexed) e.$2];
  }

  /// TEMPORARY [FWD] diagnostics (debug builds only).
  /// TODO(fwd-diagnostics): remove after the fix is confirmed.
  void _fwdLogResponse(ForwardListResponse r) {
    if (!kDebugMode) return;
    String row(ForwardDestination d) =>
        '{type=${d.type} id=${d.id} userId=${d.userId} groupId=${d.groupId} '
        'targetId=${d.targetId} name=${d.name} mobileNo=${d.mobileNo}}';
    debugPrint('[FWD] GET /forward/list (no page/limit) status=${r.status} '
        'recentChats=${r.recentChats.length} destinations=${r.destinations.length}');
    for (final d in r.recentChats.take(3)) {
      debugPrint('[FWD] recent sample ${row(d)}');
    }
  }

  void _clearDisplayLists() {
    _allRecentChats.clear();
    _allGroups.clear();
    _allMyContacts.clear();
    _allOtherContacts.clear();

    recentChats.clear();
    allGroups.clear();
    myContacts.clear();
    otherContacts.clear();
  }

  void _applyForwardSearch(String value) {
    final query = value.trim().toLowerCase();

    bool matches(ForwardDestination item) {
      return item.displayName.toLowerCase().contains(query) ||
          (item.mobileNo ?? '').toLowerCase().contains(query);
    }

    recentChats.assignAll(
      _allRecentChats.where(matches),
    );

    allGroups.assignAll(
      _allGroups.where(matches),
    );

    myContacts.assignAll(
      _allMyContacts.where(matches),
    );

    otherContacts.assignAll(
      _allOtherContacts.where(matches),
    );

    filteredDestinations.assignAll(
      destinations.where(matches),
    );
  }

  Future<void> refreshForwardList() async {
    await loadForwardList();
  }

  void search(String value) {
    _searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      _applyForwardSearch('');
      return;
    }
    _searchDebounce = Timer(_searchDebounceDelay, () {
      if (!isClosed) {
        _applyForwardSearch(value);
      }
    });
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchController.clear();
    _applyForwardSearch('');
  }

  bool isSelected(ForwardDestination destination) {
    if (destination.targetId == null) return false;
    return selectedKeys.contains(destination.chatKey);
  }

  void toggleDestination(ForwardDestination destination) {
    final targetId = destination.targetId;
    if (targetId == null) return;

    final key = destination.chatKey;
    if (selectedKeys.remove(key)) {
      selectedDestinations.removeWhere(
        (selected) => selected.chatKey == key,
      );
    } else {
      selectedKeys.add(key);
      selectedDestinations.add(destination);
    }
  }

  int get selectedCount => selectedDestinations.length;

  bool get hasSelection => selectedDestinations.isNotEmpty;

  bool _hasName(ForwardDestination destination) {
    return ('${destination.name ?? ''}').trim().isNotEmpty;
  }

  List<ForwardDestination> get users {
    return filteredDestinations
        .where((destination) => !destination.isGroup && _hasName(destination))
        .toList();
  }

  List<ForwardDestination> get groups {
    return filteredDestinations
        .where((destination) => destination.isGroup)
        .toList();
  }

  List<ForwardDestination> get numberUsers {
    return filteredDestinations
        .where((destination) => !destination.isGroup && !_hasName(destination))
        .toList();
  }

  Future<void> forwardMessage() async {
    if (isForwarding.value) return;

    if (!hasSelection) {
      Get.snackbar(
        appL10n.chatList_selectDestination,
        appL10n.chatList_selectDestinationMsg,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (isShareMode) {
      try {
        isForwarding.value = true;
        final selected = List<ForwardDestination>.from(selectedDestinations);
        final ok = await AppShareService.instance.dispatchShareToDestinations(
          payload: sharePayload!,
          destinations: selected,
        );
        if (!ok) return;

        Utils().fluttertoast(appL10n.share_sentSuccess);
        _navigateAfterForward(selected);
      } catch (e) {
        Get.snackbar(
          appL10n.common_error,
          appL10n.share_failed,
          snackPosition: SnackPosition.BOTTOM,
        );
      } finally {
        isForwarding.value = false;
      }
      return;
    }

    if (message.id == null) {
      Get.snackbar(
        appL10n.common_error,
        appL10n.chatList_messageIdMissing,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isForwarding.value = true;

      final selected = List<ForwardDestination>.from(selectedDestinations);

      if (isSingleMediaSubset) {
        final socketService = SocketMessageService.instance;
        final currentUserId = _currentUserId();
        final hasPrivateTargets =
            selected.any((d) => !d.isGroup && d.targetId != null);
        if (hasPrivateTargets &&
            !socketService.isPrivateChatSocketConnected &&
            currentUserId.isNotEmpty) {
          final firstPrivateId = selected
              .firstWhere((d) => !d.isGroup && d.targetId != null)
              .targetId!;
          await socketService.initPrivateChat(
            ConstRes.socketUrl,
            userId: currentUserId,
            receiverId: firstPrivateId.toString(),
          );
          for (int i = 0;
              i < 40 && !socketService.isPrivateChatSocketConnected;
              i++) {
            await Future.delayed(const Duration(milliseconds: 100));
          }
        }

        final msgType = message.messageType?.toString() ?? 'image';
        final content = message.content?.toString() ?? '';
        final imgs = message.images;
        final vids = message.videos?.map((v) => v.toJson()).toList();
        final cap = message.caption?.toString();

        for (final dest in selected) {
          final targetId = dest.targetId;
          if (targetId == null) continue;
          if (dest.isGroup) {
            socketService.sendGroupMessage(
              groupId: targetId,
              content: content,
              messageType: msgType,
              images: imgs,
              videos: vids,
              caption: cap,
            );
          } else {
            socketService.sendPrivateMessage(
              receiverId: targetId.toString(),
              content: content,
              messageType: msgType,
              images: imgs,
              videos: vids,
              caption: cap,
            );
          }
        }

        Utils().fluttertoast(appL10n.chatList_messageForwarded);
        _navigateAfterForward(selected);
        return;
      }

      final targets = selected
          .where((destination) => destination.targetId != null)
          .map(
            (destination) => ForwardTarget(
              type: destination.isGroup ? "group" : "private",
              userId: destination.isGroup ? null : destination.targetId!,
              groupId: destination.isGroup ? destination.targetId! : null,
            ),
          )
          .toList();

      for (final msgToForward in messages) {
        if (msgToForward.id == null) continue;
        final response = await MessageRepo.forwardMessage(
          messageId: msgToForward.id!,
          sourceType: sourceType,
          targets: targets,
          content: msgToForward.content?.toString(),
          messageType: msgToForward.messageType?.toString(),
          images: msgToForward.images,
          videos: msgToForward.videos?.map((v) => v.toJson()).toList(),
          caption: msgToForward.caption?.toString(),
        );

        if (response.status == false) {
          Get.snackbar(
            appL10n.common_error,
            response.message ?? appL10n.chatList_forwardFailed,
            snackPosition: SnackPosition.BOTTOM,
          );
          return;
        }

        // Proactively broadcast real-time socket events to recipients so they receive full message data instantly
        for (final dest in selected) {
          try {
            if (dest.isGroup && dest.targetId != null) {
              SocketMessageService.instance.forwardMessage(
                messageId: msgToForward.id!,
                groupId: dest.targetId,
                content: msgToForward.content,
                messageType: msgToForward.messageType,
                images: msgToForward.images,
                videos: msgToForward.videos?.map((v) => v.toJson()).toList(),
                caption: msgToForward.caption,
              );
            } else if (!dest.isGroup && dest.targetId != null) {
              SocketMessageService.instance.forwardMessage(
                messageId: msgToForward.id!,
                receiverId: dest.targetId!.toString(),
                content: msgToForward.content,
                messageType: msgToForward.messageType,
                images: msgToForward.images,
                videos: msgToForward.videos?.map((v) => v.toJson()).toList(),
                caption: msgToForward.caption,
              );
            }
          } catch (socketErr) {
            AppLog.d("Failed to emit forwardMessage socket event: $socketErr");
          }
        }
      }

      Utils().fluttertoast(appL10n.chatList_messageForwarded);

      _navigateAfterForward(selected);
    } catch (e) {
      Get.snackbar(
        appL10n.common_error,
        appL10n.chatList_forwardFailed,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isForwarding.value = false;
    }
  }

  void _navigateAfterForward(List<ForwardDestination> selected) {
    final bool isSingle = selected.length == 1;

    if (isSingle) {
      final target = selected.first;
      Get.back();

      // ChatNavigation: forwarding from inside a chat to another chat of
      // the same type used to be ignored (duplicate route).
      if (target.isGroup) {
        ChatNavigation.openGroupChat({
          "groupId": target.targetId,
          "groupName": target.displayName,
          "groupProfile": target.displayImage,
          "groupImage": target.displayImage,
        });
      } else {
        final userData = MemberData(
          userId: target.targetId!,
          name: target.displayName,
          profileImage: target.displayImage,
          groupId: 0,
        );
        ChatNavigation.openPrivateChat({
          "userData": userData,
          "type": "chatScreen",
          "chatType": "private",
        });
      }
    } else {
      Get.back();
    }
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    _contactLoadWorker?.dispose();
    _contactLoadWorker = null;
    searchController.dispose();
    super.onClose();
  }
}

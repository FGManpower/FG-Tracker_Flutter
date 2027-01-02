import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Core/util/last_seen_formatter.dart';
import 'package:fgtracker/app/Data/Services/Tracking.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/DateTime_Format.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/GetMessageRepo.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart'
    show HttpGetException;
import 'package:fgtracker/app/Data/Services/CallStateTracker.dart';
import 'package:fgtracker/app/Model/ContactMessage.dart';
import 'package:fgtracker/app/Model/GetMessage.dart';
import 'package:fgtracker/app/Model/LocationMessage.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Data/Services/disappearing_messages_service.dart';
import 'package:fgtracker/app/modules/Messages/Controller/media_upload_tracker.dart';
import 'package:fgtracker/app/modules/Messages/widgets/videoThumbnailWidget.dart';
import 'package:fgtracker/app/modules/Track/Controller/GroupTrackController.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import 'package:location/location.dart' as loc_pkg;
import '../../Track/Controller/SocketServices.dart';
import '../../../Data/Services/Socket/Socket_Message_Services.dart';
import '../../../Data/Services/chat_message_cache.dart';
import '../../../Core/util/refresh_bar_log.dart';
import '../../../Data/Services/chat_translation_service.dart';
import '../../../Data/Services/scheduled_message_service.dart';
import '../../../Data/Services/active_chat_tracker.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'chat_list_controller.dart';
import 'chat_screen_logic.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Core/util/rt_attachment_log.dart'; // TODO(rt-diagnostics)

void log(String message,
    {Object? error, StackTrace? stackTrace, String? name}) {
  if (kDebugMode) {
    developer.log(message,
        error: error,
        stackTrace: stackTrace,
        name: name ?? 'MessageController');
  }
}

class MessageController extends GetxController with WidgetsBindingObserver {
  final socketService = SocketMessageService.instance;
  final ItemScrollController itemScrollController = ItemScrollController();

  final ItemPositionsListener itemPositionsListener =
      ItemPositionsListener.create();
  final List<MessageData> _messages = [];

  TextEditingController textEditingController = TextEditingController();
  final RxBool showScrollToBottom = false.obs;
  final RxInt unreadBelowCount = 0.obs;
  bool _wasKeyboardOpen = false;
  bool _wasAtBottom = true;

  final StreamController<List<MessageData>> _messageStreamController =
      StreamController<List<MessageData>>.broadcast();

  Stream<List<MessageData>> get messageStream =>
      _messageStreamController.stream;

  List<MessageData> get currentVisibleMessages {
    final chatKey =
        DisappearingMessagesService.privateChatKey(memberData.userId);
    final pendingUploads =
        MediaUploadTracker.instance.pendingMessagesForChat(chatKey);
    if (pendingUploads.isNotEmpty) {
      final existingClientIds =
          _messages.map((m) => m.clientMessageId).whereType<String>().toSet();
      for (final pending in pendingUploads) {
        final cid = pending.clientMessageId;
        if (cid != null && !existingClientIds.contains(cid)) {
          _messages.add(pending);
          existingClientIds.add(cid);
        }
      }
    }

    final visible = _messages
        .where((m) => !DisappearingMessagesService.instance
            .isMessageExpired(chatKey, m.timestamp, expiresAt: m.expiresAt))
        .toList();
    return List.unmodifiable(visible);
  }

  void _purgeExpiredMessages() {
    final chatKey =
        DisappearingMessagesService.privateChatKey(memberData.userId);
    _messages.removeWhere((m) => DisappearingMessagesService.instance
        .isMessageExpired(chatKey, m.timestamp, expiresAt: m.expiresAt));
  }

  void updateMessageStream() {
    if (_messageStreamController.isClosed) return;

    _purgeExpiredMessages();
    _messageStreamController.add(currentVisibleMessages);
    _scheduleCacheSave();
  }

  Worker? _disappearingWorker;
  Timer? _disappearingExpiryTimer;
  StreamSubscription<Map<String, dynamic>>? _disappearingExpiredSub;

  // ---- Multi-message selection (WhatsApp-style forward/select) ----
  final RxBool isSelectionMode = false.obs;
  final RxList<MessageData> selectedMessages = <MessageData>[].obs;
  final RxSet<String> selectedMessageKeys = <String>{}.obs;

  String messageSelectionKey(MessageData m) {
    final id = m.id?.toString() ?? '';
    if (id.isNotEmpty && id != 'null') return 'id:$id';
    final cid = m.clientMessageId?.toString() ?? '';
    if (cid.isNotEmpty) return 'cid:$cid';
    return 'ts:${m.timestamp ?? ''}:${m.hashCode}';
  }

  bool isMessageSelected(MessageData m) =>
      selectedMessageKeys.contains(messageSelectionKey(m));

  void toggleMessageSelection(MessageData m) {
    final key = messageSelectionKey(m);
    if (selectedMessageKeys.contains(key)) {
      selectedMessageKeys.remove(key);
      selectedMessages.removeWhere((e) => messageSelectionKey(e) == key);
      if (selectedMessageKeys.isEmpty) {
        isSelectionMode.value = false;
      }
    } else {
      isSelectionMode.value = true;
      selectedMessageKeys.add(key);
      selectedMessages.add(m);
    }
  }

  void clearSelectionMode() {
    isSelectionMode.value = false;
    selectedMessageKeys.clear();
    selectedMessages.clear();
  }

  // ---- Local copy of the chat (Hive, see ChatMessageCache) ----
  Timer? _cacheSaveTimer;

  /// What the cache held when the chat opened (oldest first).
  List<MessageData> _cachedCopy = const [];
  ChatOpenPerf? _perf;

  void _scheduleCacheSave() {
    final peer = _privatePeerId;
    // Private chats only. After Back the list is emptied, and a late API
    // response must not overwrite the 50 saved messages with a partial list.
    if (peer == null || isClosed || _leftChat) return;
    // Snapshot now: leaving the chat clears [_messages] before the timer
    // fires, and that must not lose the last second of changes.
    final chatKey =
        DisappearingMessagesService.privateChatKey(memberData.userId);
    final snapshot = _messages
        .where((m) => !DisappearingMessagesService.instance
            .isMessageExpired(chatKey, m.timestamp, expiresAt: m.expiresAt))
        .toList();
    final chatId = privateChatId.value;
    _cacheSaveTimer?.cancel();
    _cacheSaveTimer = Timer(const Duration(seconds: 1), () {
      ChatMessageCache.save(ChatMessageCache.privateKey(peer), snapshot,
          chatId: chatId);
    });
  }

  /// Shows the cached copy at once (no spinner); the API result is merged
  /// into it later by id, in whichever order the two arrive.
  Future<void> _showCachedMessages(String peerId) async {
    try {
      await _showCachedMessagesNow(peerId);
    } finally {
      if (!_cacheRead.isCompleted) _cacheRead.complete();
    }
  }

  Future<void> _showCachedMessagesNow(String peerId) async {
    final cached =
        await ChatMessageCache.load(ChatMessageCache.privateKey(peerId));
    if (isClosed || _leftChat || cached.isEmpty) return;
    _cachedCopy = cached;
    final hadMessages = _messages.isNotEmpty;
    final merged = ChatScreenRules.merge(_messages, cached);
    _messages
      ..clear()
      ..addAll(merged.messages);
    updateMessageStream();
    if (!hadMessages) scrollToBottom(instant: true);
    _perf?.mark('cache shown', extra: '${cached.length} msgs');
  }

  /// History is newest first. When a block is in place and the server sends
  /// no messages (a block must not erase the chat), show the saved copy.
  List<MessageData> _historyOrCache(List<MessageData> fromServer) {
    if (fromServer.isNotEmpty || _messages.isNotEmpty || !isBlocked.value) {
      return fromServer;
    }
    final cached = _cachedCopy;
    if (cached.isEmpty) return fromServer;
    log("BLOCKED CHAT => server sent no history, showing ${cached.length} saved messages");
    return cached.reversed.toList();
  }

  // ---- "Couldn't refresh · Retry" bar rules (F-1.2.8) ----
  // The bar used to appear ~10 s after opening a chat whose history request
  // was slow (timeout) or failed once, although the socket kept the chat
  // live; a late failure could also show it after another load had already
  // succeeded. Now:
  //  1. once a history load succeeded, a later failure never shows it;
  //  2. with messages on screen, the first failure retries quietly (2 s);
  //     the bar shows only if that retry fails too;
  //  3. an empty chat still gets the full error view at once.
  //  (F-1.2.9) The rules now live in RefreshBarState, shared with the group
  //  chat and the chat list: only "server not reached" counts, each attempt
  //  counts once, background loads never raise it, any success clears it.
  late final RefreshBarState _bar = RefreshBarState(onChanged: (v, reason) {
    historyLoadFailed.value = v;
    refreshBarLog('chat_private', 'private_${_privatePeerId ?? '?'}', reason,
        'FLAG historyLoadFailed -> $v (msgs=${_messages.length})');
  });

  /// Completes when the cache read of onInit has finished (S3).
  final Completer<void> _cacheRead = Completer<void>();

  /// The latest history attempt (join timeout / "joined" without chatId
  /// report against it, so one attempt counts once, S4).
  int _lastAttempt = 0;

  /// The first socket "joined" belongs to opening the chat (foreground);
  /// later ones are reconnects (background).
  bool _joinedOnce = false;

  @visibleForTesting
  int debugHistoryFailures = 0;
  @visibleForTesting
  int debugHistoryRequests = 0;

  /// Tests: runs right after a successful history answer.
  @visibleForTesting
  void Function()? debugAfterApi;

  Future<void> _onHistoryFailed(
    Object error, {
    required int attempt,
    bool background = false,
    bool userRetry = false,
  }) async {
    debugHistoryFailures++;
    if (isClosed || _leftChat) return;
    if (_messages.isEmpty && !_cacheRead.isCompleted) {
      await _cacheRead.future
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      if (isClosed || _leftChat) return;
    }
    final action = _bar.failure(
      error: error,
      foreground: !background,
      hasData: _messages.isNotEmpty,
      userRetry: userRetry,
      attempt: attempt,
    );
    if (action == RefreshBarAction.quietRetry) {
      Timer(RefreshBarState.quietRetryDelay, _retryHistoryQuietly);
    }
  }

  void _retryHistoryQuietly() {
    if (isClosed || _leftChat || _bar.loadedOnce) return;
    // A soft-timed-out request is still running: its late answer decides.
    if (_historyRequestInFlight) return;
    if (privateChatId.value.isNotEmpty) {
      getPrivateMessageHistory(privateChatId.value, quiet: true);
    } else if (_privatePeerId != null) {
      getPrivateMessageHistoryByPeer(_privatePeerId!, quiet: true);
    }
  }

  /// Logs "list rendered" after the frame that shows the API result.
  void _markRenderedAfterFrame() {
    final perf = _perf;
    if (perf == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => perf.mark('list rendered', extra: '${_messages.length} msgs'),
    );
  }

  List<MessageData> get messageData => _messages;
  RxList<File> imagePaths = <File>[].obs;
  RxList<String> videoPaths = <String>[].obs;
  RxString documentPath = "".obs;
  RxBool isSending = false.obs;
  RxString messageText = "".obs;
  final RxBool isUploadingVideo = false.obs;
  final RxDouble uploadProgress = 0.0.obs;
  late MemberData memberData;
  Map<String, dynamic>? arguments;
  RxBool isCreator = false.obs;
  final Rxn<MessageData> pinnedMessage = Rxn<MessageData>();
  final RxBool showPinnedBanner = true.obs;
  RxList<Uint8List?> videoThumbnails = <Uint8List?>[].obs;
  RxList<String> videoDurations = <String>[].obs;
  Rx<MessageData?> replyMessage = Rx<MessageData?>(null);
  RxInt highlightedMessageId = (-1).obs;
  final RxBool showEmoji = false.obs;
  final RxBool isSearching = false.obs;
  final RxString searchQuery = "".obs;
  final RxList<int> searchResultIds = <int>[].obs;
  final RxInt currentSearchIndex = (-1).obs;
  final RxSet<int> uploadingVideoIndexes = <int>{}.obs;
  final RxMap<int, double> videoUploadProgress = <int, double>{}.obs;
  final RxString floatingDate = "".obs;
  final RxBool showFloatingDate = false.obs;
  final Rxn<MessageData> editingMessage = Rxn<MessageData>();
  final RxBool isBlocking = false.obs;
  final RxBool isUnblocking = false.obs;
  final RxBool isBlocked = false.obs;
  final RxBool blockedByMe = false.obs;
  RxBool isPeerOnline = false.obs;
  // Blank until chat history API returns, so "Offline" doesn't flash first
  final RxString peerLastSeen = "".obs;
  final RxBool isPeerTyping = false.obs;
  final Set<int> _pendingDeliveredIds = <int>{};
  DateTime? _lastTypingEmitTime;
  Timer? _typingDebounceTimer;
  Timer? _peerTypingResetTimer;
  RxString privateChatId = "".obs;

  RxInt privateCurrentPage = 1.obs;
  RxBool isLoadingOlderMessages = false.obs;
  RxBool hasMoreOlderMessages = true.obs;
  RxBool isLoadingInitialMessages = false.obs;
  final RxnInt firstUnreadMessageId = RxnInt();
  final RxInt unreadCount = 0.obs;

  Timer? _floatingDateTimer;

  @override
  void onInit() {
    super.onInit();
    textEditingController = TextEditingController();
    arguments = Get.arguments is Map
        ? Map<String, dynamic>.from(Get.arguments as Map)
        : null;
    final initialMsg = arguments?['initialMessage']?.toString() ?? '';
    if (initialMsg.isNotEmpty) {
      textEditingController.text = initialMsg;
      messageText.value = initialMsg;
    }

    log("CHAT ROUTE ARGUMENTS => $arguments");
    log("CHAT ROUTE chatId => ${arguments?['chatId']}");
    log("CHAT ROUTE userData => ${arguments?['userData']}");

    _disappearingWorker = ever<Map<String, int>>(
      DisappearingMessagesService.instance.durations,
      (_) {
        if (!isClosed) updateMessageStream();
      },
    );
    _disappearingExpiredSub =
        DisappearingMessagesService.instance.expiredStream.listen((evt) {
      if (isClosed || evt['chatType'] != 'private') return;
      final evtChatId = evt['chatId']?.toString();
      final evtPeerId = evt['peerUserId']?.toString();
      final myChatId = privateChatId.value.toString();
      final myPeerId = memberData.userId?.toString();
      if ((evtChatId != null && myChatId != null && evtChatId != myChatId) &&
          (evtPeerId == null || evtPeerId != myPeerId)) {
        return;
      }
      final ids =
          (evt['messageIds'] as List?)?.map((e) => e.toString()).toSet() ??
              const <String>{};
      if (ids.isEmpty) return;
      final before = _messages.length;
      _messages.removeWhere((m) => ids.contains(m.id?.toString()));
      if (_messages.length != before) {
        updateMessageStream();
      }
    });
    _disappearingExpiryTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (isClosed) return;
        final chatKey =
            DisappearingMessagesService.privateChatKey(memberData.userId);
        if (DisappearingMessagesService.instance.durationFor(chatKey) > 0) {
          updateMessageStream();
        }
      },
    );

    log("========== CHAT DEBUG 1: onInit START ==========");

    WidgetsBinding.instance.addPostFrameCallback((_) {
      log("========== CHAT DEBUG 2: POST FRAME CALLBACK ==========");

      if (!isClosed) {
        log("========== CHAT DEBUG 3: RESET VISIBILITY START ==========");

        try {
          ChatTranslationService.instance.resetVisibility();
          log("========== CHAT DEBUG 4: RESET VISIBILITY SUCCESS ==========");
        } catch (e, stackTrace) {
          log("CHAT DEBUG: RESET VISIBILITY ERROR => $e");
          log("$stackTrace");
        }
      } else {
        log("CHAT DEBUG: Controller already closed");
      }
    });

    log("========== CHAT DEBUG 5: ADD OBSERVER ==========");

    WidgetsBinding.instance.addObserver(this);

    log("========== CHAT DEBUG 6: GET ARGUMENTS ==========");
    log("CHAT ARGUMENTS => $arguments");

    memberData = arguments?['userData'];

    final privateChatKey =
        DisappearingMessagesService.privateChatKey(memberData.userId);
    ChatTranslationService.instance.setActiveChatKey(privateChatKey);
    unawaited(
      DisappearingMessagesService.instance.syncFromServer(
        privateChatKey,
      ),
    );

    if (Get.isRegistered<ChatListController>()) {
      Get.find<ChatListController>().clearManualUnreadForPrivate(
        userId: memberData.userId,
        chatId: arguments?['chatId'],
      );
    }

    log("========== CHAT DEBUG 7: MEMBER DATA ==========");
    log("MEMBER DATA => $memberData");
    log("MEMBER USER ID => ${memberData.userId}");

    log("========== CHAT DEBUG 8: BEFORE INITIALIZE ==========");

    try {
      _initializeChat();

      log("========== CHAT DEBUG 9: INITIALIZE CALLED ==========");
    } catch (e, stackTrace) {
      log("CHAT DEBUG: INITIALIZE ERROR => $e");
      log("$stackTrace");
    }

    log("========== CHAT DEBUG 10: ADD SCROLL LISTENERS ==========");

    itemPositionsListener.itemPositions.addListener(
      _onScrollDateChanged,
    );

    itemPositionsListener.itemPositions.addListener(
      _onScrollForOlderMessages,
    );

    itemPositionsListener.itemPositions.addListener(
      _updateScrollBottomState,
    );

    log("========== CHAT DEBUG 11: onInit COMPLETE ==========");
  }

  // ---- Read state for messages arriving while the private chat is open ----
  String? _privatePeerId;
  Timer? _markReadTimer;
  bool _markReadPending = false;

  /// Debounced chat-list read (`mark_private_chat_read`), so a burst of
  /// messages sends one event. In the background it waits for resume.
  void _scheduleMarkPrivateRead() {
    if (isClosed || _privatePeerId == null) return;
    if (!ActiveChatTracker.isAppInForeground) {
      _markReadPending = true;
      return;
    }
    _markReadTimer?.cancel();
    _markReadTimer = Timer(const Duration(milliseconds: 400), () {
      if (!isClosed) _emitPrivateRead();
    });
  }

  void _emitPrivateRead() {
    _markReadPending = false;
    final peerId = _privatePeerId;
    final chatId = privateChatId.value;
    final userId = Global.storageServices.get(PrefConst.userId)?.toString();
    if (peerId == null || chatId.isEmpty || userId == null) return;
    socketService.markPrivateSeen(
      chatId: chatId,
      userId: userId,
      otherUserId: peerId,
    );
    socketService.markPrivateChatRead(userId: userId, chatId: chatId);
    unreadCount.value = 0;
    firstUnreadMessageId.value = null;
  }

  // ---- Block / unblock in real time ----
  StreamSubscription<BlockStatusEvent>? _blockSub;
  Timer? _blockRefreshTimer;

  /// Applies a block change for this pair at once, then confirms it with the
  /// server (the same change can arrive on several sockets, and an unblock
  /// by one side doesn't clear a block by the other).
  void _onBlockStatusEvent(BlockStatusEvent e) {
    if (isClosed) return;
    final me = Global.storageServices.get(PrefConst.userId)?.toString();
    final peer = memberData.userId?.toString();
    if (me == null || peer == null) return;

    if (e.blockerId == peer && e.blockedId == me) {
      // The contact blocked / unblocked me.
      isBlocked.value = e.isBlocked || blockedByMe.value;
    } else if (e.blockerId == me && e.blockedId == peer) {
      // I blocked / unblocked them (e.g. from another device).
      blockedByMe.value = e.isBlocked;
      if (e.isBlocked) isBlocked.value = true;
    } else {
      return;
    }
    log("BLOCK STATE => isBlocked=${isBlocked.value} blockedByMe=${blockedByMe.value}");
    _scheduleBlockStatusRefresh();
  }

  /// Re-reads `blockStatus` from the history API (one message), debounced.
  void _scheduleBlockStatusRefresh() {
    if (isClosed || _privatePeerId == null) return; // private chats only
    _blockRefreshTimer?.cancel();
    _blockRefreshTimer = Timer(const Duration(milliseconds: 400), () {
      if (!isClosed) _refreshBlockStatus();
    });
  }

  bool _blockRefreshInFlight = false;

  Future<void> _refreshBlockStatus() async {
    final chatId = privateChatId.value;
    if (chatId.isEmpty || !_historyLoaded || _blockRefreshInFlight) return;
    _blockRefreshInFlight = true;
    try {
      final result = await MessageRepo.privateChatHistory(
        chatId: chatId,
        page: 1,
        limit: 1,
      );
      if (isClosed || result.status != true) return;
      final status = result.blockStatus;
      isBlocked.value = status?.isBlocked == true;
      blockedByMe.value = status?.blockedByMe == true;
      log("BLOCK STATE (server) => isBlocked=${isBlocked.value} blockedByMe=${blockedByMe.value}");
    } catch (e) {
      log("Block status refresh error: $e");
    } finally {
      _blockRefreshInFlight = false;
    }
  }

  /// While the chat is open and the app in front, re-check the block every
  /// 4 s, so the person who gets blocked sees it without sending first.
  /// Stop-gap until the backend pushes `user_blocked` (#25): one tiny
  /// request (`limit=1`); skipped in the background.
  Timer? _blockPollTimer;
  StreamSubscription<String>? _chatTouchedSub;

  void _startBlockPolling() {
    _blockPollTimer?.cancel();
    _blockPollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (isClosed || _leftChat) return;
      if (!ActiveChatTracker.isAppInForeground) return;
      _refreshBlockStatus();
    });
    // A chat-list event naming this chat (sent after a block / unblock
    // too) → re-check now instead of waiting for the next tick.
    _chatTouchedSub?.cancel();
    _chatTouchedSub = socketService.privateChatTouched.listen((chatId) {
      if (!isClosed && !_leftChat && chatId == privateChatId.value) {
        _scheduleBlockStatusRefresh();
      }
    });
  }

  /// Stops block tracking. The local copy is not touched here: the pending
  /// save already holds its own snapshot (see [_scheduleCacheSave]).
  void _stopBlockTracking() {
    _blockSub?.cancel();
    _blockSub = null;
    _chatTouchedSub?.cancel();
    _chatTouchedSub = null;
    _blockRefreshTimer?.cancel();
    _blockPollTimer?.cancel();
  }

  @override
  void onClose() {
    _disappearingWorker?.dispose();
    _disappearingExpiryTimer?.cancel();
    _disappearingExpiredSub?.cancel();
    _liveLocationTimer?.cancel();
    // Everything shown in this chat has been read: send it once more (covers
    // a pending debounce) and clear the list badge locally.
    _markReadTimer?.cancel();
    _joinTimeout?.cancel();
    _stopBlockTracking();
    final peerId = _privatePeerId;
    if (peerId != null) {
      if (ActiveChatTracker.isAppInForeground) _emitPrivateRead();
      ActiveChatTracker.closePrivate(peerId);
      if (Get.isRegistered<ChatListController>()) {
        Get.find<ChatListController>().clearUnreadForOpenedChat(
          chatId: privateChatId.value,
          peerUserId: peerId,
        );
      }
      _syncChatListPreview();
    }
    ChatTranslationService.instance.resetVisibility();
    ChatTranslationService.instance.stopAudio();
    WidgetsBinding.instance.removeObserver(this);
    itemPositionsListener.itemPositions.removeListener(_onScrollDateChanged);
    itemPositionsListener.itemPositions
        .removeListener(_onScrollForOlderMessages);
    itemPositionsListener.itemPositions
        .removeListener(_updateScrollBottomState);
    // Note: textEditingController is left for GC to avoid crashing widget
    // builds during the 500ms route pop transition.
    _messageStreamController.close();
    _floatingDateTimer?.cancel();
    _sendPrivateStopTypingNow();
    _peerTypingResetTimer?.cancel();
    final currentUserId =
        Global.storageServices.get(PrefConst.userId)?.toString();
    final receiverId = memberData.userId?.toString();
    if (currentUserId != null && receiverId != null) {
      socketService.leavePrivateChat(
        userId: currentUserId,
        receiverId: receiverId,
      );
    }
    socketService.releasePrivateChatEvents(this);
    super.onClose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    try {
      final views = WidgetsBinding.instance.platformDispatcher.views;
      if (views.isNotEmpty) {
        final bottomInset = views.first.viewInsets.bottom;
        final isKeyboardOpen = bottomInset > 0;
        if (isKeyboardOpen != _wasKeyboardOpen) {
          _wasKeyboardOpen = isKeyboardOpen;
          if (isKeyboardOpen) {
            // Keep latest messages visible if user was at the bottom
            if (_wasAtBottom) {
              scrollToBottom(instant: false);
            }
          }
        }
      }
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _sendPrivateStopTypingNow();
    }
    if (state == AppLifecycleState.resumed) {
      if (_markReadPending) _emitPrivateRead();
      final peerId = _privatePeerId;
      final currentUserId =
          Global.storageServices.get(PrefConst.userId)?.toString();
      if (peerId != null &&
          currentUserId != null &&
          privateChatId.value.isNotEmpty) {
        socketService.markPrivateSeen(
          chatId: privateChatId.value,
          userId: currentUserId,
          otherUserId: peerId,
        );
      }
      // Messages may have arrived while the app was in the background.
      syncNewerMessages();
      // So may a block / unblock.
      _scheduleBlockStatusRefresh();
      final picker = ImagePicker();
      try {
        final LostDataResponse response = await picker.retrieveLostData();
        if (!response.isEmpty && response.files != null) {
          // Android may kill the activity while the picker is open; restore
          // what was picked as the right kind (it used to always be video).
          for (final picked in response.files!) {
            final file = File(picked.path);
            if (!await file.exists()) continue;
            final isVideo = response.type == RetrieveType.video ||
                RegExp(r'\.(mp4|mov|mkv|3gp|webm|avi)$', caseSensitive: false)
                    .hasMatch(file.path);
            if (isVideo) {
              await addVideo(file.path);
            } else if (!imagePaths.any((f) => f.path == file.path)) {
              imagePaths.add(file);
            }
          }
        } else if (response.exception != null) {
          AppLog.d("Lost data exception: ${response.exception}");
        }
      } catch (e) {
        AppLog.d("retrieveLostData error: $e");
      }
    }
  }

  Future<void> addVideos(List<String> paths) async {
    for (final path in paths) {
      await addVideo(path);
    }
  }

  Future<void> addVideo(String path) async {
    videoPaths.add(path);
    videoThumbnails.add(null);
    videoDurations.add('');

    final index = videoPaths.length - 1;

    try {
      final thumb = await VideoThumbnail.thumbnailData(
        video: path,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 400,
        quality: 80,
      );

      final controller = VideoPlayerController.file(File(path));
      await controller.initialize();
      final duration = controller.value.duration;
      final durationStr = formatDuration(duration);
      await controller.dispose();

      if (index < videoThumbnails.length) {
        videoThumbnails[index] = thumb;
        videoDurations[index] = durationStr;
        videoThumbnails.refresh();
        videoDurations.refresh();
      }
    } catch (e) {
      AppLog.d("Video preview error: $e");
    }
  }

  void removeVideo(int index) {
    if (index < videoPaths.length) videoPaths.removeAt(index);
    if (index < videoThumbnails.length) videoThumbnails.removeAt(index);
    if (index < videoDurations.length) videoDurations.removeAt(index);
  }

  void clearVideos() {
    videoPaths.clear();
    videoThumbnails.clear();
    videoDurations.clear();
  }

  void toggleEmoji() {
    showEmoji.toggle();
  }

  void hideEmoji() {
    showEmoji.value = false;
  }

  void onInputTextChanged(String text) {
    final currentUserId =
        Global.storageServices.get(PrefConst.userId)?.toString() ?? "";
    final currentUserName =
        Global.storageServices.get(PrefConst.userName)?.toString() ?? "Someone";
    final receiverId = memberData.userId?.toString() ?? "";

    if (receiverId.isEmpty || currentUserId.isEmpty) return;

    final trimmed = text.trim();
    if (trimmed.isNotEmpty) {
      final now = DateTime.now();
      // Throttle: emit immediately, then re-emit at most once every 2.5 seconds while typing continues
      if (_lastTypingEmitTime == null ||
          now.difference(_lastTypingEmitTime!).inMilliseconds >= 2500) {
        _lastTypingEmitTime = now;
        socketService.sendPrivateTyping(
          chatId: privateChatId.value,
          userId: currentUserId,
          otherUserId: receiverId,
          userName: currentUserName,
        );
      }

      // Debounce: reset inactivity timer. After 2.5s without typing, emit stop typing
      _typingDebounceTimer?.cancel();
      _typingDebounceTimer = Timer(const Duration(milliseconds: 2500), () {
        _sendPrivateStopTypingNow();
      });
    } else {
      _sendPrivateStopTypingNow();
    }
  }

  void _sendPrivateStopTypingNow() {
    _typingDebounceTimer?.cancel();
    _lastTypingEmitTime = null;
    final currentUserId =
        Global.storageServices.get(PrefConst.userId)?.toString() ?? "";
    final currentUserName =
        Global.storageServices.get(PrefConst.userName)?.toString() ?? "Someone";
    final receiverId = memberData.userId?.toString() ?? "";
    if (receiverId.isNotEmpty && currentUserId.isNotEmpty) {
      socketService.sendPrivateStopTyping(
        chatId: privateChatId.value,
        userId: currentUserId,
        otherUserId: receiverId,
        userName: currentUserName,
      );
    }
  }

  void onInputFocusLost() {
    _sendPrivateStopTypingNow();
  }

  MessageData? _latestMessage;

  /// Pushes this chat's real last message to the chat list row (after a
  /// delete, a clear, and on close). Only once history is loaded, so a
  /// failed load never blanks the row.
  void _syncChatListPreview() {
    if (!_historyLoaded || !Get.isRegistered<ChatListController>()) return;
    final lastMsg = _messages.isNotEmpty ? _messages.last : _latestMessage;
    if (lastMsg == null) return;
    Get.find<ChatListController>().syncLastMessageFromChat(
      chatId: privateChatId.value,
      peerUserId: _privatePeerId,
      last: lastMsg,
    );
  }

  /// Loaded message with [id], used to build reply previews.
  MessageData? findMessageById(dynamic id) {
    final key = id?.toString().trim() ?? '';
    if (key.isEmpty || key == 'null') return null;
    for (final m in currentVisibleMessages) {
      if (m.id?.toString() == key) return m;
    }
    return null;
  }

  Future<void> scrollToMessage(int messageId) async {
    var index = currentVisibleMessages.indexWhere((e) => e.id == messageId);

    if (index == -1) {
      // Original not loaded yet (reply to an old message): page back.
      final rawIndex = await _loadOlderUntilFound(messageId);
      if (rawIndex == -1) {
        if (!isClosed) Utils().fluttertoast(appL10n.chat_messageNotAvailable);
        return;
      }
      index = currentVisibleMessages.indexWhere((e) => e.id == messageId);
      if (index == -1) {
        if (!isClosed) Utils().fluttertoast(appL10n.chat_messageNotAvailable);
        return;
      }
    }

    if (!itemScrollController.isAttached) return;

    highlightedMessageId.value = messageId;

    try {
      await itemScrollController.scrollTo(
        index: index,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );

      await Future.delayed(const Duration(seconds: 2));

      if (!isClosed) {
        highlightedMessageId.value = -1;
      }
    } catch (e) {
      log("Scroll to message error: $e");
    }
  }

  void _initializeChat() {
    final stopwatch = Stopwatch()..start();

    final currentUserId =
        Global.storageServices.get(PrefConst.userId).toString();

    final receiverId = memberData.userId.toString();

    // This route is always a one-to-one chat (groups use GroupChatScreen).
    // It used to be inferred from `type`/`groupId`, so opening a member from
    // Group > Members or Search Members (type "", member's real groupId)
    // fell into an empty branch: no history, no socket, an empty chat.
    final bool isPrivateChat = arguments?['chatType']?.toString() != 'group';

    log("=================================");
    log("CHAT TYPE => ${isPrivateChat ? 'PRIVATE' : 'GROUP'}");
    log("CURRENT USER ID => $currentUserId");
    log("RECEIVER ID => $receiverId");
    log("GROUP ID => ${memberData.groupId}");
    log("=================================");
    log("[CHAT-PERF] 1. Initialization started: ${stopwatch.elapsedMilliseconds} ms");

    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        GroupTrackingController.instance.initializeLocation();
        log("[CHAT-PERF] Location initialization called: ${stopwatch.elapsedMilliseconds} ms");
      } catch (e) {
        log("==============MessageException======${e.toString()}");
      }
    });

    ChatStateTracker.isChatCallScreenOpen = true;
    // This screen now owns the /privateChat listeners (see releasePrivateChatEvents).
    socketService.claimPrivateChatEvents(this);

    if (isPrivateChat) {
      String? passedChatId = arguments?['chatId']?.toString();
      _privatePeerId = receiverId;

      // Real-time block / unblock (backend event or a BLOCKED send ack).
      _blockSub?.cancel();
      _blockSub = socketService.blockStatusEvents.listen(_onBlockStatusEvent);
      _startBlockPolling();

      // Auto-resolve chatId from ChatListController if caller didn't supply it
      if ((passedChatId == null ||
              passedChatId.isEmpty ||
              passedChatId == 'null') &&
          Get.isRegistered<ChatListController>()) {
        final existing =
            Get.find<ChatListController>().findPrivateChatByUserId(receiverId);
        final resolved =
            existing?.chatId ?? existing?.conversationId ?? existing?.id;
        if (resolved != null && resolved.toString().isNotEmpty) {
          passedChatId = resolved.toString();
          if (arguments != null) {
            arguments!['chatId'] = passedChatId;
          }
        }
      }

      ActiveChatTracker.openPrivate(
          peerUserId: receiverId, chatId: passedChatId);

      // Cached messages first (async, never blocks the UI); the API below
      // runs at the same time and does not wait for it or for the socket.
      _perf = ChatOpenPerf('private_$receiverId')..mark('open');
      _showCachedMessages(receiverId);

      isLoadingInitialMessages.value = true;
      final hasPassedChatId = passedChatId != null &&
          passedChatId.isNotEmpty &&
          passedChatId != 'null';

      if (!hasPassedChatId) {
        _startJoinTimeout();
        getPrivateMessageHistoryByPeer(receiverId);
      }
      if (hasPassedChatId) {
        final effectiveChatId = passedChatId;
        privateChatId.value = effectiveChatId;

        getPrivateMessageHistory(effectiveChatId).then((_) {
          if (!isClosed) {
            _scheduleMarkPrivateRead();
          }
        });
      }

      log("[CHAT-PERF] 2. Private chat socket initialization starting: ${stopwatch.elapsedMilliseconds} ms");

      socketService.initPrivateChat(
        ConstRes.socketUrl,
        userId: currentUserId,
        receiverId: receiverId,
        onJoined: (data) async {
          log("[CHAT-PERF] 3. Socket joined after: ${stopwatch.elapsedMilliseconds} ms");

          final chatId = data["chatId"]?.toString() ??
              socketService.privateChatId?.toString();

          if (chatId == null || chatId.isEmpty) {
            log("[CHAT-PERF] ERROR: PRIVATE CHAT ID NOT FOUND after ${stopwatch.elapsedMilliseconds} ms");
            // Not an extra failure: reported against the same attempt as
            // the load, so it counts once (S4). A running load decides.
            if (!_historyLoaded && !_historyRequestInFlight) {
              isLoadingInitialMessages.value = false;
              _onHistoryFailed(StateError('joined without chatId'),
                  attempt: _lastAttempt);
            }
            return;
          }

          _joinTimeout?.cancel();
          privateChatId.value = chatId;
          ActiveChatTracker.setPrivateChatId(receiverId, chatId);

          log("PRIVATE CHAT ID => $chatId");

          // "joined" also fires after every socket reconnect: then only
          // fetch what was missed while offline.
          final reconnect = _joinedOnce;
          _joinedOnce = true;
          if (_historyLoaded) {
            await syncNewerMessages(); // clears the bar when it succeeds
            // A block / unblock may have happened while offline.
            _scheduleBlockStatusRefresh();
          } else if (!_historyRequestInFlight) {
            // A re-join is a background load: it may clear the bar only.
            await getPrivateMessageHistory(chatId, background: reconnect);
          }

          _scheduleMarkPrivateRead();
        },
      );

      // socketService.initPrivateChatListSocket(
      //   ConstRes.socketUrl,
      //   userId: currentUserId,
      // );
      // socketService.listenPrivateChatListUpdated(
      //   callback: (data) {
      //     log("CHAT SCREEN PRESENCE EVENT => $data");
      //
      //     if (data is! Map) return;
      //
      //     final payload = Map<String, dynamic>.from(data);
      //
      //     final user = payload['user'] is Map
      //         ? Map<String, dynamic>.from(payload['user'])
      //         : <String, dynamic>{};
      //
      //     final updatedUserId =
      //         (user['id'] ?? payload['userId'] ?? '').toString();
      //
      //     final receiverId = memberData.userId.toString();
      //
      //     if (updatedUserId.isNotEmpty && updatedUserId != receiverId) {
      //       return;
      //     }
      //
      //     final onlineValue = payload['isOnline'] ?? user['isOnline'];
      //
      //     if (onlineValue is bool) {
      //       isPeerOnline.value = onlineValue;
      //       memberData.isOnline = onlineValue;
      //     } else if (onlineValue is num) {
      //       isPeerOnline.value = onlineValue != 0;
      //       memberData.isOnline = onlineValue != 0;
      //     } else if (onlineValue is String) {
      //       final value = onlineValue.toLowerCase().trim();
      //
      //       if (['true', '1', 'yes'].contains(value)) {
      //         isPeerOnline.value = true;
      //         memberData.isOnline = true;
      //       } else if (['false', '0', 'no'].contains(value)) {
      //         isPeerOnline.value = false;
      //         memberData.isOnline = false;
      //       }
      //     }
      //
      //     final lastSeenValue = payload['lastSeen'] ?? user['lastSeen'];
      //
      //     if (lastSeenValue != null) {
      //       memberData.lastSeen = lastSeenValue.toString();
      //     }
      //
      //     peerLastSeen.value = isPeerOnline.value
      //         ? 'Online'
      //         : (memberData.lastSeen?.trim().isNotEmpty == true
      //             ? memberData.lastSeen!.trim()
      //             : 'Offline');
      //
      //     log(
      //       'PRIVATE CHAT PRESENCE UPDATED => '
      //       'userId=$updatedUserId, '
      //       'isOnline=${isPeerOnline.value}, '
      //       'lastSeen=${peerLastSeen.value}',
      //     );
      //   },
      // );

      socketService.receivePrivateMessage(
        senderId: currentUserId,
        receiverId: receiverId,
        callback: (message) {
          try {
            final messageData =
                MessageData.fromJson(Map<String, dynamic>.from(message));

            if (messageData.groupId != null) {
              log("MESSAGE IGNORED IN PRIVATE CHAT SCREEN => HAS GROUP ID (${messageData.groupId})");
              return;
            }
            // Live messages often carry no sender name: the quote of a reply
            // to them (and the replySender we send) was then blank. In a
            // private chat the other person is known.
            final hasName =
                (messageData.senderName?.toString().trim() ?? '').isNotEmpty &&
                    messageData.senderName?.toString() != 'null';
            if (!hasName &&
                messageData.senderId?.toString() == receiverId.toString()) {
              messageData.senderName = memberData.name;
            }

            final incomingClientId =
                messageData.clientMessageId?.toString().trim() ?? '';
            var existingIndex = _messages.indexWhere(
              (msg) => msg.id == messageData.id && messageData.id != null,
            );
            if (existingIndex == -1 && incomingClientId.isNotEmpty) {
              existingIndex = _messages.indexWhere(
                (msg) => msg.clientMessageId == incomingClientId,
              );
              if (existingIndex != -1) {
                final existing = _messages[existingIndex];
                existing.id = messageData.id;
                existing.content = messageData.content;
                existing.messageType = messageData.messageType;
                existing.images = messageData.images;
                existing.videos = messageData.videos;
                existing.thumbnail = messageData.thumbnail;
                existing.timestamp = messageData.timestamp;
                existing.isDelivered = messageData.isDelivered;
                MediaUploadTracker.instance.markCompleted(incomingClientId);
                updateMessageStream();
              }
            }
            rtModel('private socket', messageData,
                extra:
                    'alreadyInList=${existingIndex != -1}'); // TODO(rt-diagnostics)

            if (existingIndex != -1) {
              final existing = _messages[existingIndex];
              final hasOldContent =
                  (existing.content?.toString().trim().isNotEmpty ?? false) ||
                      (existing.caption?.toString().trim().isNotEmpty ??
                          false) ||
                      (existing.images?.isNotEmpty ?? false) ||
                      (existing.videos?.isNotEmpty ?? false);
              final hasNewContent =
                  (messageData.content?.toString().trim().isNotEmpty ??
                          false) ||
                      (messageData.caption?.toString().trim().isNotEmpty ??
                          false) ||
                      (messageData.images?.isNotEmpty ?? false) ||
                      (messageData.videos?.isNotEmpty ?? false);
              if (!hasOldContent && hasNewContent) {
                existing.content = messageData.content;
                existing.caption = messageData.caption;
                existing.images = messageData.images;
                existing.videos = messageData.videos;
                existing.messageType = messageData.messageType;
                existing.thumbnail = messageData.thumbnail;
                updateMessageStream();
              }
              // receive_message arrives twice for the same id: the first
              // event can lack the attachment (images / video / audio URL),
              // and the content check above then skipped the second one, so
              // the media only showed after re-opening. Fill what's missing.
              if (existing.mergeAttachmentFrom(messageData)) {
                updateMessageStream();
              }

              // Sync delivery / seen status if the echoed/merged payload carries newer receipt state.
              bool receiptUpdated = false;
              if (messageData.isDelivered && !existing.isDelivered) {
                existing.isDelivered = true;
                receiptUpdated = true;
              }
              if (existing.id != null &&
                  _pendingDeliveredIds.remove(existing.id) &&
                  !existing.isDelivered) {
                existing.isDelivered = true;
                receiptUpdated = true;
              }
              final inSeen =
                  int.tryParse(messageData.seenCount?.toString() ?? '') ?? 0;
              final exSeen =
                  int.tryParse(existing.seenCount?.toString() ?? '') ?? 0;
              if (inSeen > exSeen) {
                existing.seenCount = inSeen;
                if (!existing.isDelivered) existing.isDelivered = true;
                receiptUpdated = true;
              }
              if (receiptUpdated) {
                updateMessageStream();
              }

              // WHATSAPP PARITY: Synchronize Edited Message in Real-Time
              final isEditUpdate = (messageData.isEdited == true ||
                      messageData.isEdited?.toString() == 'true' ||
                      messageData.isEdited?.toString() == '1' ||
                      messageData.edited == true ||
                      messageData.edited?.toString() == 'true' ||
                      messageData.edited?.toString() == '1') ||
                  (messageData.caption != null &&
                      messageData.caption.toString().trim().isNotEmpty &&
                      messageData.caption.toString().trim() !=
                          (existing.caption?.toString().trim() ?? '')) ||
                  (!ChatScreenRules.isAttachment(
                          existing.messageType, existing) &&
                      messageData.content != null &&
                      messageData.content.toString().trim().isNotEmpty &&
                      messageData.content.toString().trim() !=
                          (existing.content?.toString().trim() ?? ''));

              if (isEditUpdate) {
                final isAtt = ChatScreenRules.isAttachment(
                    existing.messageType, existing);
                if (isAtt) {
                  final newCap = messageData.caption?.toString().trim();
                  if (newCap != null && newCap.isNotEmpty) {
                    existing.caption = newCap;
                  } else if (messageData.content != null &&
                      !ChatScreenRules.looksLikeMediaUrl(
                          messageData.content.toString())) {
                    existing.caption = messageData.content.toString().trim();
                  }
                } else {
                  final newTxt = messageData.content?.toString().trim() ??
                      messageData.caption?.toString().trim();
                  if (newTxt != null && newTxt.isNotEmpty) {
                    existing.content = newTxt;
                  }
                }
                existing.isEdited = true;
                existing.edited = true;
                if (messageData.editedAt != null &&
                    messageData.editedAt.toString().trim().isNotEmpty) {
                  existing.editedAt = messageData.editedAt;
                } else {
                  existing.editedAt = DateTime.now().toUtc().toIso8601String();
                }
                updateMessageStream();
              }
              rtDecision('private list', messageData,
                  'MERGED into index $existingIndex (contentUpdated=${!hasOldContent && hasNewContent}) listLength=${_messages.length}'); // TODO(rt-diagnostics)
            } else {
              final wasAtBottom = isUserAtBottom();
              final isMyMessage =
                  messageData.senderId?.toString() == currentUserId.toString();

              final hasContent =
                  (messageData.content?.toString().trim().isNotEmpty ??
                          false) ||
                      (messageData.caption?.toString().trim().isNotEmpty ??
                          false) ||
                      (messageData.images?.isNotEmpty ?? false) ||
                      (messageData.videos?.isNotEmpty ?? false);

              if (messageData.isForwarded == true && !hasContent) {
                final fromId = messageData.forwardedFromMessageId;
                if (fromId != null) {
                  final source = _messages.firstWhereOrNull(
                    (m) =>
                        m.id == fromId || m.id?.toString() == fromId.toString(),
                  );
                  if (source != null) {
                    messageData.content = source.content;
                    messageData.caption = source.caption;
                    messageData.images = source.images;
                    messageData.videos = source.videos;
                    messageData.messageType = source.messageType;
                    messageData.thumbnail = source.thumbnail;
                  }
                }

                if ((messageData.content?.toString().trim().isEmpty ?? true) &&
                    (messageData.caption?.toString().trim().isEmpty ?? true) &&
                    (messageData.images?.isEmpty ?? true) &&
                    (messageData.videos?.isEmpty ?? true)) {
                  _resolveForwardedMessageContent(messageData);
                }
              }

              _messages.add(messageData);
              final sorted = ChatScreenRules.sortOldestFirst(_messages);
              _messages
                ..clear()
                ..addAll(sorted);
              updateMessageStream();
              rtDecision('private list', messageData,
                  'ADDED listLength=${_messages.length} streamEmitted=true'); // TODO(rt-diagnostics)

              if (isMyMessage || wasAtBottom) {
                scrollToBottom();
              } else {
                unreadBelowCount.value++;
                showScrollToBottom.value = true;
              }
            }

            // Receipts are only for the peer's messages: never mark my own
            // message delivered/seen by me.
            final fromPeer =
                messageData.senderId?.toString() != currentUserId.toString();

            if (messageData.id != null && fromPeer) {
              socketService.markPrivateDelivered(
                messageIds: [messageData.id!],
                userId: currentUserId,
                otherUserId: receiverId,
              );
            }

            // Resolve privateChatId if not resolved yet (e.g. opened from Profile)
            if (privateChatId.value.isEmpty) {
              final eventChatId = (message["chatId"] ??
                      message["chat_id"] ??
                      message["conversationId"])
                  ?.toString();
              if (eventChatId != null && eventChatId.isNotEmpty) {
                privateChatId.value = eventChatId;
                ActiveChatTracker.setPrivateChatId(receiverId, eventChatId);
              }
            }

            // "Seen" while the user is actively viewing this chat
            if (fromPeer && ActiveChatTracker.isAppInForeground) {
              final activeChatId = privateChatId.value.isNotEmpty
                  ? privateChatId.value
                  : (message["chatId"] ??
                          message["chat_id"] ??
                          message["conversationId"])
                      ?.toString();
              if (activeChatId != null && activeChatId.isNotEmpty) {
                socketService.markPrivateSeen(
                  chatId: activeChatId,
                  userId: currentUserId,
                  otherUserId: receiverId,
                );
              }
            }

            // The user is in this chat: also clear the chat-list unread count.
            if (messageData.senderId?.toString() != currentUserId.toString()) {
              _scheduleMarkPrivateRead();
            }
          } catch (e) {
            log("Error handling private socket message: $e");
          }
        },
      );

      socketService.listenPrivateChatCleared(
        handlePrivateChatCleared,
      );

      socketService.listenPrivateMessagesDelivered(
        callback: (data) {
          if (data == null) return;
          final dataChatId = (data is Map) ? data["chatId"]?.toString() : null;

          if (privateChatId.value.isNotEmpty &&
              dataChatId != null &&
              dataChatId != privateChatId.value) {
            return;
          }

          final currentUid =
              Global.storageServices.get(PrefConst.userId)?.toString();
          final deliveredBy = (data is Map)
              ? (data["userId"] ?? data["user_id"] ?? data["receiverId"])
                  ?.toString()
              : null;
          if (currentUid != null &&
              deliveredBy != null &&
              deliveredBy == currentUid) {
            return;
          }

          final List updatedIds = (data is Map)
              ? (data["messageIds"] is List
                  ? data["messageIds"]
                  : data["messageId"] != null
                      ? [data["messageId"]]
                      : [])
              : [];

          for (final rawId in updatedIds) {
            final parsed = int.tryParse(rawId?.toString() ?? '');
            if (parsed != null) _pendingDeliveredIds.add(parsed);
          }

          bool changed = false;
          for (var msg in _messages) {
            if (msg.id != null && _pendingDeliveredIds.contains(msg.id)) {
              _pendingDeliveredIds.remove(msg.id);
            }
            if (updatedIds.isEmpty ||
                (msg.id != null &&
                    updatedIds.any(
                      (id) => id.toString() == msg.id.toString(),
                    ))) {
              if (!msg.isDelivered) {
                msg.isDelivered = true;
                changed = true;
              }
            }
          }

          if (changed) {
            updateMessageStream();
          }
        },
      );

      socketService.listenPrivateMessagesSeenUpdate(
        callback: (data) {
          if (data is! Map) return;
          final dataChatId = data["chatId"]?.toString();

          if (privateChatId.value.isNotEmpty &&
              dataChatId != null &&
              dataChatId != privateChatId.value) {
            return;
          }

          final List updatedIds =
              data["messageIds"] is List ? data["messageIds"] : const [];
          final readerId = (data["seenBy"] ??
                  data["readerId"] ??
                  data["userId"] ??
                  data["user_id"])
              ?.toString();

          // Only my messages can be seen, only by the peer, and only once
          // (the old "+1 per event" inflated the count).
          final changed = ChatScreenRules.applyPrivateSeen(
            _messages,
            messageIds: updatedIds,
            readerId: readerId,
            currentUserId:
                Global.storageServices.get(PrefConst.userId)?.toString(),
          );
          if (changed) updateMessageStream();
        },
      );

      socketService.listenPrivateTyping(
        onTyping: (data) {
          try {
            if (data is! Map) return;
            final dataMap = Map<String, dynamic>.from(data);
            final inner = dataMap['message'] is Map
                ? Map<String, dynamic>.from(dataMap['message'])
                : (dataMap['data'] is Map
                    ? Map<String, dynamic>.from(dataMap['data'])
                    : dataMap);

            final currentUserId =
                Global.storageServices.get(PrefConst.userId)?.toString();
            final targetUserId = memberData.userId?.toString();

            // Ignore group typing events so typing in a group never shows in a 1-to-1 chat.
            final rawGroupId = inner["groupId"] ??
                inner["group_id"] ??
                dataMap["groupId"] ??
                dataMap["group_id"];
            final rawChatType = (inner["chatType"] ?? dataMap["chatType"])
                ?.toString()
                .toLowerCase();
            final isGroupEvent = (rawGroupId != null &&
                    rawGroupId.toString().trim().isNotEmpty &&
                    rawGroupId.toString().trim() != 'null' &&
                    rawGroupId.toString().trim() != '0') ||
                inner["isGroup"] == true ||
                dataMap["isGroup"] == true ||
                rawChatType == 'group';
            if (isGroupEvent) return;

            final senderId = (inner["userId"] ??
                    inner["user_id"] ??
                    inner["senderId"] ??
                    inner["sender_id"] ??
                    dataMap["userId"] ??
                    dataMap["senderId"])
                ?.toString();

            final receiverId = (inner["receiverId"] ??
                    inner["otherUserId"] ??
                    dataMap["receiverId"] ??
                    dataMap["otherUserId"])
                ?.toString();

            final eventChatId = (inner["chatId"] ??
                    inner["chat_id"] ??
                    dataMap["chatId"] ??
                    dataMap["chat_id"])
                ?.toString();

            // Ignore events sent by myself
            if (senderId != null && senderId == currentUserId) return;

            // If event targets a specific receiver, ensure it's me
            if (receiverId != null &&
                receiverId.isNotEmpty &&
                receiverId != 'null' &&
                currentUserId != null &&
                receiverId != currentUserId) {
              return;
            }

            // Match if senderId is the peer we are chatting with (and if chatId is known on both sides, it must match)
            final bool chatIdMatches = privateChatId.value.isNotEmpty &&
                eventChatId != null &&
                eventChatId.isNotEmpty &&
                eventChatId != 'null' &&
                eventChatId == privateChatId.value;
            final bool chatIdConflicts = privateChatId.value.isNotEmpty &&
                eventChatId != null &&
                eventChatId.isNotEmpty &&
                eventChatId != 'null' &&
                eventChatId != privateChatId.value;
            if (chatIdConflicts) return;

            final isForThisChat = (targetUserId != null &&
                    targetUserId.isNotEmpty &&
                    senderId == targetUserId) ||
                chatIdMatches;

            if (isForThisChat) {
              AppLog.d(
                  "[TYPING] Peer typing started: $targetUserId in chat ${privateChatId.value}");
              isPeerTyping.value = true;
              _peerTypingResetTimer?.cancel();
              _peerTypingResetTimer =
                  Timer(const Duration(milliseconds: 4000), () {
                if (!isClosed) {
                  AppLog.d("[TYPING] Peer typing reset timer expired");
                  isPeerTyping.value = false;
                }
              });
            }
          } catch (e) {
            log("Error in onTyping listener: $e");
          }
        },
        onStopTyping: (data) {
          try {
            if (data is Map) {
              final dataMap = Map<String, dynamic>.from(data);
              final inner = dataMap['message'] is Map
                  ? Map<String, dynamic>.from(dataMap['message'])
                  : (dataMap['data'] is Map
                      ? Map<String, dynamic>.from(dataMap['data'])
                      : dataMap);

              final rawGroupId = inner["groupId"] ??
                  inner["group_id"] ??
                  dataMap["groupId"] ??
                  dataMap["group_id"];
              final rawChatType = (inner["chatType"] ?? dataMap["chatType"])
                  ?.toString()
                  .toLowerCase();
              final isGroupEvent = (rawGroupId != null &&
                      rawGroupId.toString().trim().isNotEmpty &&
                      rawGroupId.toString().trim() != 'null' &&
                      rawGroupId.toString().trim() != '0') ||
                  inner["isGroup"] == true ||
                  dataMap["isGroup"] == true ||
                  rawChatType == 'group';
              if (isGroupEvent) return;

              final targetUserId = memberData.userId?.toString();
              final senderId = (inner["userId"] ??
                      inner["user_id"] ??
                      inner["senderId"] ??
                      inner["sender_id"] ??
                      dataMap["userId"] ??
                      dataMap["senderId"])
                  ?.toString();

              final eventChatId = (inner["chatId"] ??
                      inner["chat_id"] ??
                      dataMap["chatId"] ??
                      dataMap["chat_id"])
                  ?.toString();

              final bool chatIdConflicts = privateChatId.value.isNotEmpty &&
                  eventChatId != null &&
                  eventChatId.isNotEmpty &&
                  eventChatId != 'null' &&
                  eventChatId != privateChatId.value;
              if (chatIdConflicts) return;

              final isForThisChat = (targetUserId != null &&
                      targetUserId.isNotEmpty &&
                      senderId == targetUserId) ||
                  (privateChatId.value.isNotEmpty &&
                      eventChatId != null &&
                      eventChatId == privateChatId.value);

              if (isForThisChat) {
                AppLog.d(
                    "[TYPING] Peer typing stopped: $targetUserId in chat ${privateChatId.value}");
                _peerTypingResetTimer?.cancel();
                isPeerTyping.value = false;
              }
            } else {
              AppLog.d("[TYPING] Peer typing stopped (data not map)");
              _peerTypingResetTimer?.cancel();
              isPeerTyping.value = false;
            }
          } catch (_) {
            _peerTypingResetTimer?.cancel();
            isPeerTyping.value = false;
          }
        },
      );

      socketService.listenMessageEdited(
        scope: ChatSocketScope.private,
        callback: (data) {
          try {
            AppLog.d("PRIVATE MESSAGE EDITED EVENT RECEIVED => $data");
            Map<String, dynamic>? map;
            if (data is Map) {
              map = Map<String, dynamic>.from(data);
            } else if (data is String) {
              try {
                final decoded = jsonDecode(data);
                if (decoded is Map) map = Map<String, dynamic>.from(decoded);
              } catch (_) {}
            }
            if (map == null) return;

            final gid = map['groupId'] ?? map['group_id'];
            if (gid != null &&
                gid.toString() != 'null' &&
                gid.toString().isNotEmpty) {
              return;
            }

            final applied = ChatScreenRules.applyEdit(_messages, map);
            if (applied) {
              updateMessageStream();
              AppLog.d(
                  "PRIVATE MESSAGE EDITED APPLIED IN UI => messageId=${map['messageId'] ?? map['id']}");
            }
          } catch (e) {
            log("Private edit event error: $e");
          }
        },
      );

      // ==========================================
      // WHATSAPP PARITY: MESSAGE REACTIONS
      // ==========================================
      socketService.listenMessageReactionUpdated(
        scope: ChatSocketScope.private,
        callback: (data) {
          try {
            final targetMsgId =
                MessageData.parseIntOrNull(data['messageId'] ?? data['id']);
            if (targetMsgId == null) return;

            final currentUid =
                Global.storageServices.get(PrefConst.userId)?.toString();
            final eventUserId = data['userId']?.toString();
            final rawReactions = data['reactions'];

            bool found = false;
            for (var msg in _messages) {
              if (msg.id == targetMsgId) {
                if (rawReactions is List) {
                  msg.reactions = rawReactions
                      .whereType<Map>()
                      .map((r) => MessageReactionModel.fromJson(
                          Map<String, dynamic>.from(r)))
                      .toList();
                }
                if (currentUid != null && eventUserId == currentUid) {
                  msg.userReaction = data['userReaction']?.toString();
                }
                found = true;
                break;
              }
            }

            if (found) {
              updateMessageStream();
            }
          } catch (e) {
            log("Private reaction event error: $e");
          }
        },
      );

      socketService.listenMessageDeleted(
        scope: ChatSocketScope.private,
        callback: (data) {
          if (data is! Map) {
            return;
          }

          try {
            final messageId = int.tryParse(
              data["messageId"]?.toString() ?? "",
            );

            final deleteType = data["deleteType"]?.toString();

            if (messageId == null) {
              return;
            }

            final index = _messages.indexWhere(
              (message) => message.id == messageId,
            );

            if (index == -1) {
              return;
            }

            final me = Global.storageServices.get(PrefConst.userId)?.toString();
            if (deleteType == "for_me") {
              // Only the user who deleted it loses it.
              if (!ChatScreenRules.isDeleteForMeByMe(data, me)) return;
              _messages.removeAt(index);
            } else if (deleteType == "for_everyone") {
              ChatScreenRules.markDeletedForEveryone(_messages[index]);
            }

            if (pinnedMessage.value?.id == messageId) {
              pinnedMessage.value = null;
              showPinnedBanner.value = false;
            }

            updateMessageStream();
            // The chat list row must not keep showing the deleted message.
            _syncChatListPreview();
          } catch (e) {}
        },
      );

      socketService.listenMessageSent(
        scope: ChatSocketScope.private,
        callback: (data) {
          final clientMsgId = data['clientMessageId']?.toString();
          final serverId = int.tryParse(
            data['id']?.toString() ?? data['messageId']?.toString() ?? '',
          );
          if (serverId == null) return;

          final rawStatus = data['status']?.toString().toLowerCase() ?? '';
          final isSeenInPayload = rawStatus == 'seen' ||
              rawStatus == 'read' ||
              (int.tryParse(data['seenCount']?.toString() ?? '') ?? 0) > 0;
          final isDeliveredInPayload = data['isDelivered'] == true ||
              data['isDelivered']?.toString() == 'true' ||
              data['isDelivered']?.toString() == '1' ||
              rawStatus == 'delivered' ||
              isSeenInPayload ||
              _pendingDeliveredIds.remove(serverId);

          bool updated = false;
          for (final msg in _messages) {
            if ((clientMsgId != null &&
                    clientMsgId.isNotEmpty &&
                    msg.clientMessageId == clientMsgId) ||
                (msg.id == serverId)) {
              msg.id = serverId;
              if (isDeliveredInPayload) {
                msg.isDelivered = true;
              }
              if (isSeenInPayload) {
                final curSeen =
                    int.tryParse(msg.seenCount?.toString() ?? '') ?? 0;
                if (curSeen < 1) msg.seenCount = 1;
              }
              updated = true;
              break;
            }
          }
          if (updated) updateMessageStream();
        },
      );
    } else {}

    socketService.listenPinMessage(
      scope: ChatSocketScope.private,
      callback: (data) {
        final messageId = int.tryParse(
          data["messageId"].toString(),
        );

        if (messageId == null) return;

        if (data["chatType"] != "private") return;

        final currentUserId =
            Global.storageServices.get(PrefConst.userId).toString();

        final otherUserId = memberData.userId.toString();

        final senderId = data["senderId"]?.toString();
        final receiverId = data["receiverId"]?.toString();

        if (senderId != null && receiverId != null) {
          final isSameChat =
              (senderId == currentUserId && receiverId == otherUserId) ||
                  (senderId == otherUserId && receiverId == currentUserId);

          if (!isSameChat) return;
        }

        final msg = _messages.firstWhereOrNull(
          (e) => e.id == messageId,
        );

        if (msg != null) {
          pinnedMessage.value = msg;
          showPinnedBanner.value = true;

          updateMessageStream();
        }
      },
    );

    socketService.listenUnpinMessage(
      scope: ChatSocketScope.private,
      callback: (data) {
        if (data["chatType"] != "private") return;

        final currentUserId =
            Global.storageServices.get(PrefConst.userId).toString();

        final otherUserId = memberData.userId.toString();

        // Same rule as pin: only filter when both ids are present
        // (`"null"` used to make every unpin without senderId a no-op).
        final senderId = data["senderId"]?.toString();
        final receiverId = data["receiverId"]?.toString();

        if (senderId != null && receiverId != null) {
          final isSameChat =
              (senderId == currentUserId && receiverId == otherUserId) ||
                  (senderId == otherUserId && receiverId == currentUserId);
          if (!isSameChat) return;
        } else {
          final eventMessageId = MessageData.parseIntOrNull(data["messageId"]);
          if (eventMessageId != null &&
              pinnedMessage.value?.id != eventMessageId) {
            return;
          }
        }

        pinnedMessage.value = null;
        showPinnedBanner.value = false;

        updateMessageStream();
      },
    );

    log("[CHAT-PERF] Initialization method completed: ${stopwatch.elapsedMilliseconds} ms");
  }

  bool isUserAtBottom() {
    if (_messages.isEmpty) return true;

    final positions = itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) return true;

    final visible = positions
        .where((e) => e.itemTrailingEdge > 0 && e.itemLeadingEdge < 1.0)
        .toList();

    if (visible.isEmpty) return true;

    final maxVisible =
        visible.map((e) => e.index).reduce((a, b) => a > b ? a : b);

    return maxVisible >= _messages.length - 2;
  }

  void _updateScrollBottomState() {
    if (_messages.isEmpty) {
      if (showScrollToBottom.value) showScrollToBottom.value = false;
      if (unreadBelowCount.value != 0) unreadBelowCount.value = 0;
      _wasAtBottom = true;
      return;
    }

    final atBottom = isUserAtBottom();
    _wasAtBottom = atBottom;

    if (atBottom) {
      if (showScrollToBottom.value) showScrollToBottom.value = false;
      if (unreadBelowCount.value != 0) unreadBelowCount.value = 0;
    } else {
      if (!showScrollToBottom.value) showScrollToBottom.value = true;
    }
  }

  Future<void> sendMessage({
    required TextEditingController textController,
  }) async {
    if (isSending.value) return;
    _sendPrivateStopTypingNow();

    final text = textController.text.trim();

    final bool hasImages = imagePaths.isNotEmpty;
    final bool hasVideos = videoPaths.isNotEmpty;
    final bool hasDocument = documentPath.value.isNotEmpty;
    final bool hasMedia = hasImages || hasVideos || hasDocument;

    if (hasMedia && !_ensurePrivateSocketOnline()) return;
    if (!hasMedia && text.isEmpty) return;

    isSending.value = true;
    var keepDraft = false;

    try {
      if (hasImages || hasVideos) {
        final imagesCopy = List<File>.from(imagePaths);
        final videosCopy = List<String>.from(videoPaths);
        final thumbsCopy = List<Uint8List?>.from(videoThumbnails);
        final durationsCopy = List<String>.from(videoDurations);

        imagePaths.clear();
        videoPaths.clear();
        videoThumbnails.clear();
        videoDurations.clear();
        textController.clear();
        messageText.value = "";

        _dispatchPreparedMedia(
          imagesCopy: imagesCopy,
          videosCopy: videosCopy,
          thumbsCopy: thumbsCopy,
          durationsCopy: durationsCopy,
          caption: text,
        );
      }

      if (hasDocument) {
        final ok = await uploadDocument(documentPath.value, text);
        if (ok) {
          documentPath.value = "";
        }
      }

      if (!hasMedia && text.isNotEmpty) {
        final currentUserId =
            Global.storageServices.get(PrefConst.userId)?.toString();
        final clientMsgId =
            'c_${DateTime.now().microsecondsSinceEpoch}_${currentUserId ?? ''}';
        final optMsg = MessageData(
          id: null,
          clientMessageId: clientMsgId,
          senderId: currentUserId,
          messageType: "text",
          content: text,
          timestamp: DateTime.now().toUtc().toIso8601String(),
          isDelivered: false,
          seenCount: 0,
          replyId: replyMessage.value?.id,
          replyMessage: replyMessage.value?.content,
          replyType: replyMessage.value?.messageType,
          replySenderName: replyMessage.value?.senderName,
        );
        final isConnected = socketService.isPrivateChatSocketConnected;
        optMsg.isFailed = !isConnected;
        _messages.add(optMsg);
        updateMessageStream();

        if (isConnected) {
          socketService.sendPrivateMessage(
            messageType: "text",
            receiverId: memberData.userId.toString(),
            content: text,
            replyId: replyMessage.value?.id,
            replyMessage: replyMessage.value?.content,
            replyType: replyMessage.value?.messageType,
            replySender: replyMessage.value?.senderName,
            clientMessageId: clientMsgId,
          );
          _scheduleMessageAckTimeout(optMsg);
        }
      }

      if (!keepDraft) {
        textController.clear();
        messageText.value = "";
        clearReply();
      }
      scrollToBottom();
    } catch (e) {
      log("Error sending message: $e");
    } finally {
      isSending.value = false;
    }
  }

  void _scheduleMessageAckTimeout(MessageData optMsg) {
    Timer(const Duration(seconds: 10), () {
      if (isClosed) return;
      if (optMsg.id == null && !optMsg.isFailed && _messages.contains(optMsg)) {
        optMsg.isFailed = true;
        updateMessageStream();
      }
    });
  }

  /// Retries sending a failed optimistic text message without duplicating it.
  void retryFailedMessage(MessageData msg) {
    if (!msg.isFailed) return;
    if (!socketService.isPrivateChatSocketConnected) {
      Utils().fluttertoast(appL10n.chat_unableToOpen);
      return;
    }
    msg.isFailed = false;
    updateMessageStream();

    socketService.sendPrivateMessage(
      messageType: msg.messageType?.toString() ?? "text",
      receiverId: memberData.userId.toString(),
      content: msg.content?.toString() ?? "",
      replyId: msg.replyId,
      replyMessage: msg.replyMessage?.toString(),
      replyType: msg.replyType?.toString(),
      replySender: msg.replySenderName?.toString(),
      clientMessageId: msg.clientMessageId,
    );
    _scheduleMessageAckTimeout(msg);
  }

  /// Sends media directly from the WhatsApp-style preview screen.
  void sendMediaFromPreview({
    required List<File> images,
    required List<String> videos,
    required List<Uint8List?> videoThumbnails,
    required List<String> videoDurations,
    required String caption,
  }) {
    if (images.isEmpty && videos.isEmpty) return;
    if (!_ensurePrivateSocketOnline()) return;
    _sendPrivateStopTypingNow();
    _dispatchPreparedMedia(
      imagesCopy: images,
      videosCopy: videos,
      thumbsCopy: videoThumbnails,
      durationsCopy: videoDurations,
      caption: caption,
    );
  }

  void _dispatchPreparedMedia({
    required List<File> imagesCopy,
    required List<String> videosCopy,
    required List<Uint8List?> thumbsCopy,
    required List<String> durationsCopy,
    required String caption,
  }) {
    final replySnap = replyMessage.value;
    clearReply();

    final clientMsgId = 'c_${DateTime.now().microsecondsSinceEpoch}';
    final currentUserId =
        Global.storageServices.get(PrefConst.userId)?.toString();
    final currentUserName =
        Global.storageServices.get(PrefConst.userName)?.toString();
    final currentUserAvatar =
        Global.storageServices.get(PrefConst.profileImage)?.toString();

    final isMixedOrMultiVideo =
        (imagesCopy.isNotEmpty && videosCopy.isNotEmpty) ||
            videosCopy.length > 1;
    final optType = isMixedOrMultiVideo
        ? "media"
        : (imagesCopy.isNotEmpty ? "image" : "video");

    final optVideos = List<MessageVideo>.generate(
      videosCopy.length,
      (i) => MessageVideo(
        videoUrl: videosCopy[i],
        duration: i < durationsCopy.length ? durationsCopy[i] : null,
      ),
    );

    _messages.add(
      MessageData(
        clientMessageId: clientMsgId,
        senderId: currentUserId,
        receiverId: memberData.userId,
        messageType: optType,
        content: optType == "video" && videosCopy.isNotEmpty
            ? "${videosCopy.first}||||${durationsCopy.isNotEmpty ? durationsCopy.first : ''}"
            : "",
        caption: caption,
        images: imagesCopy.map((f) => f.path).toList(),
        videos: optVideos,
        replyId: replySnap?.id,
        replyMessage: replySnap?.content,
        replyType: replySnap?.messageType,
        replySenderName: replySnap?.senderName,
        senderName: currentUserName ?? "You",
        senderImage: currentUserAvatar,
        timestamp: DateTime.now().toIso8601String(),
        isDelivered: false,
      ),
    );
    updateMessageStream();
    scrollToBottom();

    unawaited(
      _uploadAndSendPrivateBulkMedia(
        clientMsgId: clientMsgId,
        imagesCopy: imagesCopy,
        videosCopy: videosCopy,
        thumbsCopy: thumbsCopy,
        caption: caption,
        replySnap: replySnap,
      ),
    );
  }

  Future<void> _uploadAndSendPrivateBulkMedia({
    required String clientMsgId,
    required List<File> imagesCopy,
    required List<String> videosCopy,
    required List<Uint8List?> thumbsCopy,
    required String caption,
    MessageData? replySnap,
  }) async {
    final totalFiles = imagesCopy.length + videosCopy.length;
    if (totalFiles == 0) return;

    void retry() {
      unawaited(
        _uploadAndSendPrivateBulkMedia(
          clientMsgId: clientMsgId,
          imagesCopy: imagesCopy,
          videosCopy: videosCopy,
          thumbsCopy: thumbsCopy,
          caption: caption,
          replySnap: replySnap,
        ),
      );
    }

    MediaUploadTracker.instance.startUpload(
      clientMessageId: clientMsgId,
      totalFiles: totalFiles,
      localImages: imagesCopy,
      localVideoPaths: videosCopy,
      localVideoThumbnails: thumbsCopy,
      onRetry: retry,
    );

    final uploadedImages = <String>[];
    final uploadedVideos = <Map<String, dynamic>>[];
    int completedCount = 0;

    for (int i = 0; i < imagesCopy.length; i++) {
      final image = imagesCopy[i];
      final fileIdx = i + 1;
      MediaUploadTracker.instance.updateProgress(
        clientMessageId: clientMsgId,
        completedFiles: completedCount,
        currentFileIndex: fileIdx,
        currentFileProgress: 0.0,
      );
      try {
        final result = await MessageRepo.uploadChatImage(
          image,
          onSendProgress: (sent, total) {
            if (total > 0) {
              MediaUploadTracker.instance.updateProgress(
                clientMessageId: clientMsgId,
                completedFiles: completedCount,
                currentFileIndex: fileIdx,
                currentFileProgress: sent / total,
              );
            }
          },
        );
        if (result.status == true && result.filename != null) {
          uploadedImages.add(result.filename!);
        } else {
          CommonDialog.errorMessage(appL10n.chat_uploadFileFailed(image.path));
        }
      } catch (e) {
        log("Private image upload error: $e");
        CommonDialog.errorMessage(appL10n.chat_uploadFileFailed(image.path));
      }
      completedCount++;
      MediaUploadTracker.instance.updateProgress(
        clientMessageId: clientMsgId,
        completedFiles: completedCount,
        currentFileIndex: fileIdx,
        currentFileProgress: 1.0,
      );
    }

    for (int i = 0; i < videosCopy.length; i++) {
      final path = videosCopy[i];
      final fileIdx = imagesCopy.length + i + 1;
      MediaUploadTracker.instance.updateProgress(
        clientMessageId: clientMsgId,
        completedFiles: completedCount,
        currentFileIndex: fileIdx,
        currentFileProgress: 0.0,
      );
      try {
        final thumbnailPath = await generateThumbnailFile(path);
        if (thumbnailPath == null) {
          CommonDialog.errorMessage(appL10n.chat_videoThumbnailFailed);
        } else {
          final result = await MessageRepo.uploadChatVideo(
            videoPath: path,
            thumbnailPath: thumbnailPath,
            onSendProgress: (sent, total) {
              if (total > 0) {
                MediaUploadTracker.instance.updateProgress(
                  clientMessageId: clientMsgId,
                  completedFiles: completedCount,
                  currentFileIndex: fileIdx,
                  currentFileProgress: sent / total,
                );
              }
            },
          );
          if (result.status == true && result.videoUrl != null) {
            uploadedVideos.add({
              "videoUrl": result.videoUrl,
              "thumbnail": result.thumbnail,
              "duration": result.duration,
            });
          } else {
            CommonDialog.errorMessage(appL10n.chat_videoUploadFailed);
          }
        }
      } catch (e) {
        log("Private video upload error: $e");
      }
      completedCount++;
      MediaUploadTracker.instance.updateProgress(
        clientMessageId: clientMsgId,
        completedFiles: completedCount,
        currentFileIndex: fileIdx,
        currentFileProgress: 1.0,
      );
    }

    if (uploadedImages.isEmpty && uploadedVideos.isEmpty) {
      MediaUploadTracker.instance.markFailed(
        clientMsgId,
        errorMessage: 'Upload failed',
        onRetry: retry,
      );
      return;
    }

    final isMixedOrMultiVideo =
        (uploadedImages.isNotEmpty && uploadedVideos.isNotEmpty) ||
            uploadedVideos.length > 1;

    if (isMixedOrMultiVideo) {
      socketService.sendPrivateMessage(
        messageType: "media",
        receiverId: memberData.userId.toString(),
        content: "",
        images: uploadedImages,
        videos: uploadedVideos,
        caption: caption,
        clientMessageId: clientMsgId,
        replyId: replySnap?.id,
        replyMessage: replySnap?.content,
        replyType: replySnap?.messageType,
        replySender: replySnap?.senderName,
      );
    } else if (uploadedImages.isNotEmpty) {
      socketService.sendPrivateMessage(
        messageType: "image",
        receiverId: memberData.userId.toString(),
        content: uploadedImages.first,
        images: uploadedImages,
        caption: caption,
        clientMessageId: clientMsgId,
        replyId: replySnap?.id,
        replyMessage: replySnap?.content,
        replyType: replySnap?.messageType,
        replySender: replySnap?.senderName,
      );
    } else if (uploadedVideos.isNotEmpty) {
      final v = uploadedVideos.first;
      socketService.sendPrivateMessage(
        messageType: "video",
        receiverId: memberData.userId.toString(),
        content: v['videoUrl']?.toString() ?? '',
        videos: uploadedVideos,
        caption: caption,
        clientMessageId: clientMsgId,
        replyId: replySnap?.id,
        replyMessage: replySnap?.content,
        replyType: replySnap?.messageType,
        replySender: replySnap?.senderName,
      );
    }

    MediaUploadTracker.instance.markCompleted(clientMsgId);
  }

  /// Schedules a 1-to-1 text message for future automatic dispatch.
  Future<void> scheduleTextMessage({
    required String text,
    required DateTime scheduledAt,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final receiverId = memberData.userId?.toString() ?? '';
    if (receiverId.isEmpty) return;

    await ScheduledMessageService.instance.scheduleMessage(
      receiverId: receiverId,
      receiverName: memberData.name?.toString() ?? '',
      content: clean,
      scheduledAt: scheduledAt,
      replyId: replyMessage.value?.id,
      replyMessage: replyMessage.value?.content,
      replyType: replyMessage.value?.messageType,
      replySender: replyMessage.value?.senderName,
    );
    clearReply();
  }

  /// Private messages go over the socket (and are queued in socketService if connecting).
  bool _ensurePrivateSocketOnline() {
    if (socketService.isPrivateChatSocketConnected) return true;
    socketService.connectPrivateChat();
    return true;
  }

  Future<void> uploadAudio(String path) async {
    if (!_ensurePrivateSocketOnline()) return;
    var result = await MessageRepo.uploadChatAudio(path);

    final filename = result.filename?.toString() ?? "";
    if (result.status == true && filename.isEmpty) {
      Utils().fluttertoast(appL10n.chat_voiceUploadFailed);
      return;
    }
    if (result.status == true) {
      socketService.sendPrivateMessage(
        messageType: "audio",
        receiverId: memberData.userId.toString(),
        content: filename,
        replyId: replyMessage.value?.id,
        replyMessage: replyMessage.value?.content,
        replyType: replyMessage.value?.messageType,
        replySender: replyMessage.value?.senderName,
      );
      clearReply();
      scrollToBottom();
    }
  }

  Future<bool> uploadVideoAtIndex(
    String path,
    String caption,
    int index,
  ) async {
    try {
      final thumbnailPath = await generateThumbnailFile(path);

      if (thumbnailPath == null) {
        return false;
      }

      var result = await MessageRepo.uploadChatVideo(
        videoPath: path,
        thumbnailPath: thumbnailPath,
        onSendProgress: (sent, total) {
          if (total > 0) {
            videoUploadProgress[index] = sent / total;
            videoUploadProgress.refresh();
          }
        },
      );

      if (result.status == true) {
        socketService.sendPrivateMessage(
          messageType: "video",
          receiverId: memberData.userId.toString(),
          content:
              "${result.videoUrl}||${result.thumbnail}||${result.duration}",
          caption: caption,
          replyId: replyMessage.value?.id,
          replyMessage: replyMessage.value?.content,
          replyType: replyMessage.value?.messageType,
          replySender: replyMessage.value?.senderName,
        );
        return true;
      }
      return false;
    } catch (e) {
      log("Upload error: $e");
      return false;
    }
  }

  Future<void> uploadVideo(String path, String caption) async {
    try {
      isUploadingVideo.value = true;

      final thumbnailPath = await generateThumbnailFile(path);
      log("Thumbnail: $thumbnailPath");

      if (thumbnailPath == null) {
        isUploadingVideo.value = false;
        return;
      }

      var result = await MessageRepo.uploadChatVideo(
        videoPath: path,
        thumbnailPath: thumbnailPath,
        onSendProgress: (sent, total) {
          if (total > 0) {
            uploadProgress.value = sent / total;
            log("Progress: ${(sent / total * 100).toInt()}%");
          }
        },
      );

      if (result.status == true) {
        socketService.sendPrivateMessage(
          messageType: "video",
          receiverId: memberData.userId.toString(),
          content:
              "${result.videoUrl}||${result.thumbnail}||${result.duration}",
          caption: caption,
          replyId: replyMessage.value?.id,
          replyMessage: replyMessage.value?.content,
          replyType: replyMessage.value?.messageType,
          replySender: replyMessage.value?.senderName,
        );
      }
    } catch (e) {
    } finally {
      isUploadingVideo.value = false;
      clearReply();
    }
  }

  Future<bool> uploadDocument(String path, String caption) async {
    try {
      uploadProgress.value = 0.0;
      var result = await MessageRepo.uploadChatDocument(
        path,
        onSendProgress: (sent, total) {
          if (total > 0) {
            uploadProgress.value = sent / total;
          }
        },
      );

      if (result.status == true) {
        final filename = result.filename ?? "";
        final originalName =
            result.originalName ?? path.split(RegExp(r'[\\/]')).last;
        socketService.sendPrivateMessage(
          messageType: "document",
          receiverId: memberData.userId.toString(),
          content: "$filename||$originalName",
          caption: caption,
          replyId: replyMessage.value?.id,
          replyMessage: replyMessage.value?.content,
          replyType: replyMessage.value?.messageType,
          replySender: replyMessage.value?.senderName,
        );
        clearReply();
        return true;
      } else {
        final name = path.split(RegExp(r'[\\/]')).last;
        Utils().fluttertoast(appL10n.chat_uploadFileFailed(name));
        return false;
      }
    } catch (e) {
      log("Document upload error: $e");
      final name = path.split(RegExp(r'[\\/]')).last;
      Utils().fluttertoast(appL10n.chat_uploadFileFailed(name));
      return false;
    } finally {
      uploadProgress.value = 0.0;
    }
  }

  Timer? _liveLocationTimer;

  Future<void> sendLocation({
    required LocationMessage location,
  }) async {
    if (!_ensurePrivateSocketOnline()) return;
    try {
      final msgType = location.isLive ? "live_location" : "location";
      socketService.sendPrivateMessage(
        receiverId: memberData.userId.toString(),
        content: location.toContent(),
        messageType: msgType,
        replyId: replyMessage.value?.id,
        replyMessage: replyMessage.value?.content,
        replyType: replyMessage.value?.messageType,
        replySender: replyMessage.value?.senderName,
      );

      clearReply();
      scrollToBottom();

      if (location.isLive) {
        _startLiveLocationTracking(location);
      }
    } catch (e) {
      log("LOCATION SEND ERROR => $e");
    }
  }

  void _startLiveLocationTracking(LocationMessage initialLocation) {
    _liveLocationTimer?.cancel();
    final endTime = initialLocation.endTime;
    if (endTime == null) return;

    final myUserId = Global.storageServices.get(PrefConst.userId)?.toString();
    if (myUserId == null) return;

    _liveLocationTimer =
        Timer.periodic(const Duration(seconds: 15), (timer) async {
      if (DateTime.now().isAfter(endTime)) {
        timer.cancel();
        return;
      }
      try {
        final loc = await loc_pkg.Location().getLocation();
        if (loc.latitude != null && loc.longitude != null) {
          SocketService.instance.emitLocation(
            myUserId,
            loc.latitude!,
            loc.longitude!,
          );
        }
      } catch (_) {}
    });
  }

  Future<void> stopLiveLocation(MessageData message) async {
    _liveLocationTimer?.cancel();
    try {
      if (message.content != null && message.id != null) {
        final loc = LocationMessage.fromContent(message.content!);
        final updated = loc.copyWith(isLive: false);
        message.content = updated.toContent();
        updateMessageStream();

        final myUserId =
            Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
        final otherId = memberData.userId.toString();
        socketService.editMessage(
          messageId: message.id!,
          userId: myUserId,
          otherUserId: otherId,
          content: message.content!,
        );
      }
    } catch (e) {
      log("STOP LIVE LOCATION ERROR => $e");
    }
  }

  Future<void> sendContact({
    required ContactMessage contact,
  }) async {
    if (!_ensurePrivateSocketOnline()) return;
    try {
      socketService.sendPrivateMessage(
        receiverId: memberData.userId.toString(),
        content: contact.toContent(),
        messageType: "contact",
        replyId: replyMessage.value?.id,
        replyMessage: replyMessage.value?.content,
        replyType: replyMessage.value?.messageType,
        replySender: replyMessage.value?.senderName,
      );

      clearReply();
      scrollToBottom();
    } catch (e) {
      log("CONTACT SEND ERROR => $e");
    }
  }

  Future<void> deleteMessage({
    required int messageId,
    required String deleteType,
  }) async {
    final currentUserId =
        Global.storageServices.get(PrefConst.userId).toString();

    final otherUserId = memberData.userId.toString();

    log("========== PRIVATE DELETE START ==========");
    log("MESSAGE ID: $messageId");
    log("DELETE TYPE: $deleteType");
    log("CURRENT USER: $currentUserId");
    log("OTHER USER: $otherUserId");
    log("PRIVATE SOCKET CONNECTED: "
        "${socketService.isPrivateChatSocketConnected}");

    socketService.deleteMessage(
      messageId: messageId,
      userId: currentUserId,
      deleteType: deleteType,
      otherUserId: otherUserId,
    );

    final idx = _messages.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      if (deleteType == "for_everyone") {
        ChatScreenRules.markDeletedForEveryone(_messages[idx]);
      } else {
        _messages.removeAt(idx);
      }
      updateMessageStream();
      _syncChatListPreview();
    }

    log("PRIVATE DELETE EMIT CALLED");
  }

  Future<void> _resolveForwardedMessageContent(MessageData target) async {
    try {
      GetMessage? history;
      if (privateChatId.value.isNotEmpty) {
        history = await MessageRepo.privateChatHistory(
          chatId: privateChatId.value,
          page: 1,
          limit: 10,
        );
      } else if (memberData.userId != null) {
        history = await MessageRepo.MessageHistory(
          recieverId: memberData.userId.toString(),
          groupId: 0,
        );
      }

      if (history?.status == true && history?.messageData != null) {
        final found = history!.messageData!.firstWhereOrNull(
          (m) =>
              (target.id != null && m.id == target.id) ||
              (target.forwardedFromMessageId != null &&
                  m.id?.toString() ==
                      target.forwardedFromMessageId?.toString()),
        );

        if (found != null) {
          final idx = _messages.indexWhere((m) => m.id == target.id);
          if (idx != -1) {
            final m = _messages[idx];
            m.content = found.content ?? m.content;
            m.caption = found.caption ?? m.caption;
            m.images = found.images ?? m.images;
            m.videos = found.videos ?? m.videos;
            m.messageType = found.messageType ?? m.messageType;
            m.thumbnail = found.thumbnail ?? m.thumbnail;
            updateMessageStream();
          }
        }
      }
    } catch (e) {
      log("Error resolving forwarded message content in MessageController: $e");
    }
  }

  Future<void> getMessageHistory(
    String recieverId,
    int groupId,
  ) async {
    try {
      var result = await MessageRepo.MessageHistory(
        recieverId: recieverId,
        groupId: groupId,
      );

      if (result.status == true) {
        _messages
          ..clear()
          ..addAll(result.messageData ?? []);

        final pinnedId = result.pinnedMessageId;

        if (pinnedId != null) {
          final pinned = _messages.firstWhereOrNull(
            (message) => message.id == pinnedId,
          );

          if (pinned != null) {
            pinnedMessage.value = pinned;
            showPinnedBanner.value = true;
          } else {
            pinnedMessage.value = null;
            showPinnedBanner.value = false;
          }
        } else {
          pinnedMessage.value = null;
          showPinnedBanner.value = false;
        }

        firstUnreadMessageId.value = result.firstUnreadMessageId;
        unreadCount.value = result.unreadCount ?? 0;

        updateMessageStream();
        isCreator.value = result.isCreator ?? false;

        final unreadIdx = firstUnreadMessageId.value != null
            ? _messages.indexWhere((m) => m.id == firstUnreadMessageId.value)
            : -1;
        if (unreadIdx != -1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (itemScrollController.isAttached) {
              itemScrollController.scrollTo(
                index: unreadIdx,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
              );
            }
          });
        } else {
          scrollToBottom(instant: true);
        }
      } else {
        CommonDialog.errorMessage(result.message);
      }
    } catch (e) {
      log("History Error: $e");
    }
  }

  /// Direct history fetch by peer user ID (no chatId needed upfront).
  /// Resolves conversationId and loads messages immediately.
  Future<void> getPrivateMessageHistoryByPeer(
    String peerUserId, {
    bool userRetry = false,
    bool quiet = false,
  }) async {
    if (_historyRequestInFlight) return; // one first-page load at a time
    _historyRequestInFlight = true;
    debugHistoryRequests++;
    if (_messages.isEmpty) isLoadingInitialMessages.value = true;
    final attempt = _lastAttempt = _bar.startAttempt();
    var softTimedOut = false;
    var apiOk = false;

    try {
      _pager.reset();
      privateCurrentPage.value = 1;
      hasMoreOlderMessages.value = true;

      // Soft timeout: counts as a failure for the bar after
      // historyTimeout, but a late answer is still applied.
      final result = await ChatScreenRules.softTimeout(
        MessageRepo.privateChatHistoryByPeer(
          peerUserId: peerUserId,
          page: 1,
          limit: ChatScreenRules.pageSize,
        ),
        onSoftTimeout: () {
          softTimedOut = true;
          isLoadingInitialMessages.value = false;
          _onHistoryFailed(TimeoutException('history by peer'),
              attempt: attempt, userRetry: userRetry);
        },
      );
      apiOk = true;
      if (isClosed || _leftChat) return; // late answer after Back
      debugAfterApi?.call(); // tests: a processing bug right after the answer
      _perf?.mark('API done');

      if (result.status == true) {
        final resolved =
            result.chatId?.toString() ?? result.conversationId?.toString();
        if (resolved != null && resolved.isNotEmpty) {
          privateChatId.value = resolved;
          ActiveChatTracker.setPrivateChatId(peerUserId, resolved);
          if (arguments != null) arguments!['chatId'] = resolved;

          final me =
              Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
          if (!isClosed && me.isNotEmpty) {
            socketService.markPrivateSeen(
              chatId: resolved,
              userId: me,
              otherUserId: peerUserId,
            );
          }
        }

        memberData.isOnline = result.isOnline ?? memberData.isOnline;
        memberData.lastSeen = result.lastSeen ?? memberData.lastSeen;
        isPeerOnline.value = memberData.isOnline ?? false;

        final blockStatus = result.blockStatus;
        if (blockStatus != null) {
          isBlocked.value = blockStatus.isBlocked == true;
          blockedByMe.value = blockStatus.blockedByMe == true;
        }
        final messages = _historyOrCache(result.messageData ?? []);

        final merged = ChatScreenRules.merge(
          _messages,
          messages.reversed.toList(),
        );
        _messages
          ..clear()
          ..addAll(merged.messages);

        _pager.complete(
          page: 1,
          receivedCount: messages.length,
          hasNextPage: result.pagination?.hasNextPage,
        );
        // Also a new chat (no conversation / chatId yet): loaded, empty,
        // never an error (S1).
        _historyLoaded = true;
        _bar.success('history loaded (by peer)');
        for (final m in _messages) {
          rtModel('private history', m); // TODO(rt-diagnostics)
        }

        if (_messages.isNotEmpty) {
          scrollToBottom(instant: true);
        }
        updateMessageStream();
        _markRenderedAfterFrame();
      } else {
        _pager.fail();
        // Empty chat → full Retry state; cached messages → small bar
        // (after one quiet retry).
        _onHistoryFailed(ServerAnswerFailure(result.message),
            attempt: attempt, userRetry: userRetry);
      }
    } catch (e, st) {
      log("History by peer error: $e");
      if (isClosed || _leftChat) return;
      if (apiOk) {
        // The server answered: a bug in the processing, never "Couldn't
        // refresh" (S6). Logged with its stack.
        log("History by peer PROCESSING ERROR: $e\n$st");
      } else if (e is HttpGetException && e.statusCode == 404) {
        // No conversation with this person yet: a new, empty chat (S5).
        _historyLoaded = true;
        _bar.success('new chat (404, no conversation yet)');
      } else {
        _pager.fail();
        // After a soft timeout the late failure is a second failure.
        _onHistoryFailed(e,
            attempt:
                softTimedOut ? (_lastAttempt = _bar.startAttempt()) : attempt,
            userRetry: userRetry);
      }
    } finally {
      isLoadingInitialMessages.value = false;
      _historyRequestInFlight = false;
    }
  }

  /// [background] = a socket re-join: it may clear the bar, never raise
  /// it. [userRetry] = Retry tapped. [quiet] = the automatic retry.
  Future<void> getPrivateMessageHistory(
    String chatId, {
    bool background = false,
    bool userRetry = false,
    bool quiet = false,
  }) async {
    if (_historyRequestInFlight) return; // one first-page load at a time
    final apiStopwatch = Stopwatch()..start();
    final attempt = _lastAttempt = _bar.startAttempt();
    var softTimedOut = false;
    var apiOk = false;
    debugHistoryRequests++;

    log("========== HISTORY DEBUG 1: METHOD START ==========");
    log("HISTORY DEBUG => chatId: $chatId");
    log("HISTORY DEBUG => controller closed: $isClosed");

    _historyRequestInFlight = true;
    if (_messages.isEmpty) isLoadingInitialMessages.value = true;

    try {
      _pager.reset();
      privateCurrentPage.value = 1;
      hasMoreOlderMessages.value = true;

      log("========== HISTORY DEBUG 2: BEFORE API CALL ==========");
      log("HISTORY DEBUG => page: 1, limit: ${ChatScreenRules.pageSize}");

      // Soft timeout: counts as a failure for the bar after
      // historyTimeout, but a late answer is still applied.
      final result = await ChatScreenRules.softTimeout(
        MessageRepo.privateChatHistory(
          chatId: chatId,
          page: 1,
          limit: ChatScreenRules.pageSize,
        ),
        onSoftTimeout: () {
          softTimedOut = true;
          isLoadingInitialMessages.value = false;
          _onHistoryFailed(TimeoutException('private history'),
              attempt: attempt, background: background, userRetry: userRetry);
        },
      );
      apiOk = true;
      if (isClosed || _leftChat) return; // late answer after Back
      debugAfterApi?.call(); // tests: a processing bug right after the answer
      _perf?.mark('API done');

      log("========== HISTORY DEBUG 3: API RESPONSE RECEIVED ==========");
      log("HISTORY DEBUG => elapsed: ${apiStopwatch.elapsedMilliseconds} ms");
      log("HISTORY DEBUG => status: ${result.status}");
      log("HISTORY DEBUG => response message: ${result.message}");
      log("HISTORY DEBUG => response item count: ${result.messageData?.length ?? 0}");

      if (result.status == true) {
        log("========== HISTORY DEBUG 4: PROCESSING SUCCESS RESPONSE ==========");

        memberData.isOnline = result.isOnline ?? memberData.isOnline;
        memberData.lastSeen = result.lastSeen ?? memberData.lastSeen;

        isPeerOnline.value = memberData.isOnline ?? false;

        final lastSeen = memberData.lastSeen?.trim() ?? "";

        if (isPeerOnline.value) {
          peerLastSeen.value = appL10n.common_online;
        } else if (lastSeen.isNotEmpty) {
          try {
            peerLastSeen.value =
                formatLastSeenWith(appL10n, Tracking.parseDateTime(lastSeen)) ??
                    lastSeen;
          } catch (e) {
            log("HISTORY DEBUG => lastSeen parsing error: $e");
            peerLastSeen.value = lastSeen;
          }
        } else {
          peerLastSeen.value = appL10n.common_offline;
        }

        final messages = result.messageData ?? [];
        final blockStatus = result.blockStatus;

        log("HISTORY DEBUG => online: ${isPeerOnline.value}");
        log("HISTORY DEBUG => incoming messages: ${messages.length}");

        if (blockStatus != null) {
          isBlocked.value = blockStatus.isBlocked == true;
          blockedByMe.value = blockStatus.blockedByMe == true;
        } else {
          isBlocked.value = false;
          blockedByMe.value = false;
        }

        log("HISTORY DEBUG => isBlocked: ${isBlocked.value}");
        log("HISTORY DEBUG => blockedByMe: ${blockedByMe.value}");

        log("========== HISTORY DEBUG 5: UPDATING MESSAGE LIST ==========");

        // Merge, don't replace: socket messages that arrived before this
        // response must survive, and duplicates are dropped by id.
        final merged = ChatScreenRules.merge(
          _messages,
          _historyOrCache(messages).reversed.toList(),
        );
        _messages
          ..clear()
          ..addAll(merged.messages);
        _pager.complete(
          page: 1,
          receivedCount: messages.length,
          hasNextPage: result.pagination?.hasNextPage,
        );
        _historyLoaded = true;
        _bar.success('history loaded');
        for (final m in _messages) {
          rtModel('private history', m); // TODO(rt-diagnostics)
        }

        log("HISTORY DEBUG => mapped message count: ${_messages.length}");

        final pinnedId = result.pinnedMessageId;

        log("HISTORY DEBUG => pinned message ID: $pinnedId");

        if (pinnedId != null) {
          final pinned = _messages.firstWhereOrNull(
            (message) => message.id == pinnedId,
          );

          if (pinned != null) {
            pinnedMessage.value = pinned;
            showPinnedBanner.value = true;
          } else {
            pinnedMessage.value = null;
            showPinnedBanner.value = false;
          }
        } else {
          pinnedMessage.value = null;
          showPinnedBanner.value = false;
        }

        log("========== HISTORY DEBUG 6: BEFORE STREAM UPDATE ==========");

        updateMessageStream();
        _markRenderedAfterFrame();

        log("HISTORY DEBUG => stream update completed");
        log("HISTORY DEBUG => stream message count: ${_messages.length}");

        isCreator.value = result.isCreator ?? false;
        firstUnreadMessageId.value = result.firstUnreadMessageId;
        unreadCount.value = result.unreadCount ?? 0;

        hasMoreOlderMessages.value = _pager.hasMore;

        log("HISTORY DEBUG => isCreator: ${isCreator.value}");
        log("HISTORY DEBUG => hasMoreOlderMessages: ${hasMoreOlderMessages.value}");

        if (_messages.isNotEmpty) {
          final unreadIdx = firstUnreadMessageId.value != null
              ? _messages.indexWhere((m) => m.id == firstUnreadMessageId.value)
              : -1;
          if (unreadIdx != -1) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (itemScrollController.isAttached) {
                itemScrollController.scrollTo(
                  index: unreadIdx,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                );
              }
            });
          } else {
            log("========== HISTORY DEBUG 7: SCROLL TO BOTTOM ==========");
            scrollToBottom(instant: true);
          }
        } else {
          log("HISTORY DEBUG => message list is EMPTY");
        }

        log("========== HISTORY DEBUG 8: PROCESSING COMPLETED ==========");
        log("HISTORY DEBUG => final count: ${_messages.length}");
        log("HISTORY DEBUG => total: ${apiStopwatch.elapsedMilliseconds} ms");
      } else {
        log("========== HISTORY DEBUG ERROR: API STATUS FALSE ==========");
        log("HISTORY DEBUG => ${result.message}");

        _pager.fail();
        // Empty chat → full Retry state; cached messages → small bar
        // (after one quiet retry).
        if (!quiet && !background) CommonDialog.errorMessage(result.message);
        _onHistoryFailed(ServerAnswerFailure(result.message),
            attempt: attempt, background: background, userRetry: userRetry);
      }
    } catch (e, stackTrace) {
      log("========== HISTORY DEBUG ERROR: EXCEPTION ==========");
      log("HISTORY DEBUG => $e");
      log("HISTORY DEBUG STACKTRACE => $stackTrace");
      if (isClosed || _leftChat) return;
      if (apiOk) {
        // The server answered: a processing bug, never "Couldn't refresh"
        // (S6). Logged above with its stack.
      } else {
        _pager.fail();
        // "Couldn't load messages / Retry" when empty, the bar over
        // messages (after the quiet retry); after a soft timeout the late
        // failure counts as a second failure.
        _onHistoryFailed(e,
            attempt:
                softTimedOut ? (_lastAttempt = _bar.startAttempt()) : attempt,
            background: background,
            userRetry: userRetry);
      }
    } finally {
      _historyRequestInFlight = false;
      isLoadingInitialMessages.value = false;

      log("========== HISTORY DEBUG 9: FINALLY ==========");
      log("HISTORY DEBUG => loading stopped");
      log("HISTORY DEBUG => total time: ${apiStopwatch.elapsedMilliseconds} ms");
    }
  }

  void setReply(MessageData message) {
    replyMessage.value = message;
  }

  void clearReply() {
    replyMessage.value = null;
  }

  void scrollToBottom({bool instant = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottomExecution(instant: instant);
    });
  }

  void _scrollToBottomExecution({bool instant = false, int retryCount = 0}) {
    if (_messages.isEmpty) return;

    if (itemScrollController.isAttached) {
      try {
        final targetIndex = _messages.length - 1;
        if (targetIndex < 0) return;

        if (instant) {
          itemScrollController.jumpTo(
            index: targetIndex,
          );
        } else {
          itemScrollController.scrollTo(
            index: targetIndex,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          );
        }
      } catch (e) {
        log("Scroll execution error: $e");
        if (retryCount < 6) {
          Future.delayed(const Duration(milliseconds: 60), () {
            _scrollToBottomExecution(
                instant: instant, retryCount: retryCount + 1);
          });
        }
      }
    } else if (retryCount < 10) {
      Future.delayed(const Duration(milliseconds: 50), () {
        _scrollToBottomExecution(instant: instant, retryCount: retryCount + 1);
      });
    }
  }

  /// App-bar back button. The route's PopScope then calls [onRoutePopped].
  void handleBackPressed(
    BuildContext context, {
    required int groupID,
  }) {
    Navigator.of(context).maybePop();
  }

  bool _leftChat = false;

  /// Leaves the chat room once, however the screen was closed: app-bar
  /// back, Android back, or the iOS swipe-back gesture (which the old
  /// WillPopScope blocked).
  void onRoutePopped() {
    if (_leftChat) return;
    _leftChat = true;

    final userId = Global.storageServices.get(PrefConst.userId).toString();

    final receiverId = memberData.userId.toString();

    socketService.leavePrivateChat(
      userId: userId,
      receiverId: receiverId,
    );

    socketService.releasePrivateChatEvents(this);

    _syncChatListPreview();

    messageText.value = "";
    imagePaths.clear();
    clearVideos();
    isSending.value = false;
    clearReply();
    pinnedMessage.value = null;
    showPinnedBanner.value = false;
    ChatStateTracker.isChatCallScreenOpen = false;
  }

  void startSearch() {
    // The search field takes focus (keyboard): the emoji panel must not
    // stay open under it (e.g. Profile > Search with emoji open).
    showEmoji.value = false;
    isSearching.value = true;
    searchQuery.value = "";
    searchResultIds.clear();
    currentSearchIndex.value = -1;
  }

  void stopSearch() {
    isSearching.value = false;
    searchQuery.value = "";
    searchResultIds.clear();
    currentSearchIndex.value = -1;
    highlightedMessageId.value = -1;
  }

  void onSearchChanged(String query) {
    searchQuery.value = query.trim();
    searchResultIds.clear();
    currentSearchIndex.value = -1;
    highlightedMessageId.value = -1;

    if (searchQuery.value.isEmpty) return;

    final results = currentVisibleMessages
        .where(
          (msg) =>
              msg.messageType == "text" &&
              (msg.content?.toLowerCase().contains(
                        searchQuery.value.toLowerCase(),
                      ) ??
                  false),
        )
        .map((msg) => msg.id!)
        .toList();

    searchResultIds.value = results;

    if (results.isNotEmpty) {
      currentSearchIndex.value = results.length - 1;
      _scrollToSearchResult();
    }
  }

  void nextSearchResult() {
    if (searchResultIds.isEmpty) return;
    if (currentSearchIndex.value > 0) {
      currentSearchIndex.value--;
      _scrollToSearchResult();
    }
  }

  void previousSearchResult() {
    if (searchResultIds.isEmpty) return;
    if (currentSearchIndex.value < searchResultIds.length - 1) {
      currentSearchIndex.value++;
      _scrollToSearchResult();
    }
  }

  void _scrollToSearchResult() {
    final id = searchResultIds[currentSearchIndex.value];
    final index = _messages.indexWhere((e) => e.id == id);
    highlightedMessageId.value = id;
    if (index == -1) return;
    if (itemScrollController.isAttached) {
      itemScrollController.scrollTo(
        index: index,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void pinMessage(MessageData message) {
    final currentUserId =
        Global.storageServices.get(PrefConst.userId).toString();

    final otherUserId = memberData.userId.toString();

    log("PIN CLICKED => messageId=${message.id}");
    log("PIN USER => $currentUserId");
    log("PIN OTHER USER => $otherUserId");
    log("PRIVATE SOCKET CONNECTED => ${socketService.isPrivateChatSocketConnected}");

    socketService.pinMessage(
      chatType: "private",
      senderId: currentUserId,
      receiverId: otherUserId,
      messageId: message.id!,
      pinnedByName: Global.storageServices.get(PrefConst.userName) ?? "User",
    );
  }

  void unpinMessage() {
    final currentUserId =
        Global.storageServices.get(PrefConst.userId).toString();

    final otherUserId = memberData.userId.toString();

    socketService.unpinMessageEvent(
      chatType: "private",
      senderId: currentUserId,
      receiverId: otherUserId,
    );
  }

  void scrollToPinnedMessage() {
    if (pinnedMessage.value == null) return;
    final msgId = pinnedMessage.value!.id;
    if (msgId == null) return;

    final index = _messages.indexWhere((e) => e.id == msgId);
    if (index == -1) return;

    highlightedMessageId.value = msgId;

    if (itemScrollController.isAttached) {
      itemScrollController.scrollTo(
        index: index,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }

    Future.delayed(const Duration(seconds: 2), () {
      highlightedMessageId.value = -1;
    });
  }

  void _onScrollDateChanged() {
    if (messageData.isEmpty) return;

    final positions = itemPositionsListener.itemPositions.value;

    if (positions.isEmpty) return;

    final visible = positions.where((e) => e.itemTrailingEdge > 0).toList();

    if (visible.isEmpty) return;

    visible.sort((a, b) => a.index.compareTo(b.index));

    final firstVisibleIndex = visible.first.index;

    if (firstVisibleIndex >= messageData.length) return;

    final newDate = appDayLabel(
        DateTime.parse(messageData[firstVisibleIndex].timestamp ?? "")
            .toLocal());

    if (floatingDate.value != newDate) {
      floatingDate.value = newDate;
    }

    if (!showFloatingDate.value) {
      showFloatingDate.value = true;
    }

    _floatingDateTimer?.cancel();

    _floatingDateTimer = Timer(
      const Duration(milliseconds: 800),
      () {
        showFloatingDate.value = false;
      },
    );
  }

  void startEditingMessage(MessageData message) {
    if (!ChatScreenRules.isEditable(message.messageType)) {
      return;
    }

    if (message.isDeleted == true ||
        message.isDeletedForEveryone ||
        message.content?.toString() == "This message was deleted") {
      return;
    }

    final currentUserId =
        Global.storageServices.get(PrefConst.userId).toString();

    if (message.senderId.toString() != currentUserId) {
      return;
    }

    editingMessage.value = message;
  }

  void cancelEditingMessage() {
    editingMessage.value = null;
  }

  void updateEditedMessage({
    required String newText,
  }) {
    final message = editingMessage.value;

    if (message == null) return;

    final text = newText.trim();

    if (text.isEmpty) return;

    final currentUserId =
        Global.storageServices.get(PrefConst.userId).toString();

    final otherUserId = memberData.userId.toString();

    // 1. Optimistic in-place update for instant sender feedback.
    final targetIndex = _messages.indexWhere((m) => m.id == message.id);
    final targetMsg = targetIndex != -1 ? _messages[targetIndex] : message;

    final isAttachment =
        ChatScreenRules.isAttachment(targetMsg.messageType, targetMsg);
    final originalMedia = targetMsg.audioUrl ??
        (ChatScreenRules.looksLikeMediaUrl(targetMsg.content ?? '')
            ? targetMsg.content?.toString()
            : (AudioUrlMemoryCache.get(targetMsg.id) ??
                AudioUrlMemoryCache.get(targetMsg.clientMessageId)));

    if (isAttachment) {
      targetMsg.caption = text;
      final msgType =
          targetMsg.messageType?.toString().toLowerCase().trim() ?? '';
      if (msgType == 'audio' || msgType == 'voice') {
        targetMsg.audioUrl ??= originalMedia;
        if (originalMedia != null) {
          AudioUrlMemoryCache.set(targetMsg.id, originalMedia);
          AudioUrlMemoryCache.set(targetMsg.clientMessageId, originalMedia);
        }
      }
    } else {
      targetMsg.content = text;
    }
    targetMsg.isEdited = true;
    targetMsg.edited = true;
    targetMsg.editedAt = DateTime.now().toUtc().toIso8601String();

    updateMessageStream();

    AppLog.d(
      "UPDATE EDITED MESSAGE => messageId=${message.id}, userId=$currentUserId, otherUserId=$otherUserId, chatId=${privateChatId.value}, text=$text",
    );

    // 2. Emit socket event to notify peer
    final isMediaAttachment = isAttachment &&
        (targetMsg.messageType != 'text' &&
            targetMsg.messageType != 'text_message');

    socketService.editMessage(
      messageId: message.id!,
      content: isMediaAttachment ? (originalMedia ?? text) : text,
      caption: text,
      mediaUrl: originalMedia,
      messageType: targetMsg.messageType?.toString(),
      chatId: privateChatId.value.isNotEmpty ? privateChatId.value : null,
      userId: currentUserId,
      otherUserId: otherUserId,
    );

    editingMessage.value = null;

    AppLog.d(
      "EDIT REQUEST SENT => messageId=${message.id}",
    );
  }

  void _onScrollForOlderMessages() {
    if (isLoadingOlderMessages.value) return;
    if (!hasMoreOlderMessages.value) return;
    if (isLoadingInitialMessages.value) return;
    if (_messages.isEmpty) return;

    final positions = itemPositionsListener.itemPositions.value;

    if (positions.isEmpty) return;

    final visible =
        positions.where((position) => position.itemTrailingEdge > 0).toList();

    if (visible.isEmpty) return;

    visible.sort((a, b) => a.index.compareTo(b.index));

    final firstVisibleIndex = visible.first.index;

    if (firstVisibleIndex <= 2) {
      loadOlderPrivateMessages();
    }
  }

  /// Set when this screen asks the server to clear the chat, so our own
  /// clear always applies even if the event's id doesn't match.
  DateTime? _clearRequestedAt;

  void handlePrivateChatCleared(Map<String, dynamic> data) {
    final conversationId = int.tryParse(
      (data['conversationId'] ??
                  data['conversation_id'] ??
                  data['chatId'] ??
                  data['chat_id'])
              ?.toString() ??
          '',
    );

    if (conversationId == null) return;

    // Another chat was cleared (e.g. from the list on another device):
    // don't wipe this one. Same id match the chat list uses.
    final requestedHere = _clearRequestedAt != null &&
        DateTime.now().difference(_clearRequestedAt!).inSeconds < 15;
    if (!requestedHere &&
        privateChatId.value.isNotEmpty &&
        privateChatId.value != conversationId.toString()) {
      return;
    }
    _clearRequestedAt = null;

    log(
      "PRIVATE CHAT CLEARED => conversationId=$conversationId",
    );

    messageData.clear();
    _cacheSaveTimer?.cancel();
    _cachedCopy = const [];
    ChatMessageCache.clear(ChatMessageCache.privateKey(_privatePeerId));
    pinnedMessage.value = null;
    showPinnedBanner.value = false;
    updateMessageStream();

    log("CHAT MESSAGES CLEARED FROM UI");
    _syncChatListPreview();
  }

  void clearPrivateChat() {
    if (privateChatId.value.isEmpty) {
      log("CLEAR PRIVATE CHAT => CHAT ID NOT FOUND");
      return;
    }

    log(
      "CLEAR PRIVATE CHAT => chatId=${privateChatId.value}",
    );

    // If a message was pinned in this chat, also unpin so backend and peer sync
    if (pinnedMessage.value != null) {
      unpinMessage();
    }

    _clearRequestedAt = DateTime.now();

    // Optimistic UI clear for immediate real-time feedback
    messageData.clear();
    _cacheSaveTimer?.cancel();
    _cachedCopy = const [];
    ChatMessageCache.clear(ChatMessageCache.privateKey(_privatePeerId));
    pinnedMessage.value = null;
    showPinnedBanner.value = false;
    updateMessageStream();
    _syncChatListPreview();

    socketService.clearPrivateChat(
      chatId: privateChatId.value,
    );
  }

  Future<String?> blockUser(int blockedUserId) async {
    if (isBlocking.value) return null;

    isBlocking.value = true;

    try {
      final response = await MessageRepo.blockUser(
        blockedUserId: blockedUserId,
      );

      if (response is Map && response["status"] == true) {
        isBlocked.value = true;
        blockedByMe.value = true;

        return response["message"]?.toString() ?? appL10n.chat_userBlocked;
      }

      return response is Map
          ? response["message"]?.toString()
          : appL10n.chat_blockFailed;
    } catch (e) {
      log("Block user error: $e");
      return null;
    } finally {
      isBlocking.value = false;
    }
  }

  Future<String?> unblockUser(int blockedUserId) async {
    if (isUnblocking.value) return null;

    isUnblocking.value = true;

    try {
      final response = await MessageRepo.unblockUser(
        blockedUserId: blockedUserId,
      );

      if (response is Map && response["status"] == true) {
        isBlocked.value = false;
        blockedByMe.value = false;

        return response["message"]?.toString() ?? appL10n.chat_userUnblocked;
      }

      return response is Map
          ? response["message"]?.toString()
          : appL10n.chat_unblockFailed;
    } catch (e) {
      log("Unblock user error: $e");
      return null;
    } finally {
      isUnblocking.value = false;
    }
  }

  // ==========================================
  // WHATSAPP PARITY: MESSAGE REACTIONS
  // ==========================================
  void toggleReaction(MessageData message, String emoji) {
    if (message.id == null) return;
    final currentUserId =
        Global.storageServices.get(PrefConst.userId)?.toString();
    if (currentUserId == null) return;

    final targetPeerId = memberData.userId?.toString() ?? _privatePeerId ?? '';

    // Optimistic local update
    final existingUserReaction = message.userReaction;
    final isToggleOff = existingUserReaction == emoji;
    message.userReaction = isToggleOff ? null : emoji;

    final currentReactions =
        List<MessageReactionModel>.from(message.reactions ?? []);
    if (isToggleOff) {
      final existingIndex =
          currentReactions.indexWhere((r) => r.emoji == emoji);
      if (existingIndex >= 0) {
        final existing = currentReactions[existingIndex];
        final newCount = (existing.count ?? 1) - 1;
        if (newCount <= 0) {
          currentReactions.removeAt(existingIndex);
        } else {
          existing.count = newCount;
          existing.userIds?.remove(int.tryParse(currentUserId));
        }
      }
    } else {
      if (existingUserReaction != null) {
        final prevIndex =
            currentReactions.indexWhere((r) => r.emoji == existingUserReaction);
        if (prevIndex >= 0) {
          final prev = currentReactions[prevIndex];
          final newCount = (prev.count ?? 1) - 1;
          if (newCount <= 0) {
            currentReactions.removeAt(prevIndex);
          } else {
            prev.count = newCount;
            prev.userIds?.remove(int.tryParse(currentUserId));
          }
        }
      }
      final newIndex = currentReactions.indexWhere((r) => r.emoji == emoji);
      if (newIndex >= 0) {
        currentReactions[newIndex].count =
            (currentReactions[newIndex].count ?? 0) + 1;
        currentReactions[newIndex]
            .userIds
            ?.add(int.tryParse(currentUserId) ?? 0);
      } else {
        currentReactions.add(MessageReactionModel(
          emoji: emoji,
          count: 1,
          userIds: [int.tryParse(currentUserId) ?? 0],
        ));
      }
    }
    message.reactions = currentReactions;
    updateMessageStream();

    // Emit over socket
    socketService.sendReaction(
      messageId: message.id!,
      emoji: emoji,
      userId: currentUserId,
      chatType: "private",
      chatId: privateChatId.value,
      otherUserId: targetPeerId,
    );
  }

  // ---------------------------------------------------------------------------
  // History paging and sync (rules in chat_screen_logic.dart)
  // ---------------------------------------------------------------------------

  final HistoryPager _pager = HistoryPager();
  bool _historyLoaded = false;
  bool _historyRequestInFlight = false;
  DateTime? _olderRetryAfter;
  Timer? _joinTimeout;

  /// True when the first load failed and nothing is shown: the list shows
  /// "Couldn't load messages" + Retry instead of "No messages here yet".
  final RxBool historyLoadFailed = false.obs;

  /// Entry points without a chatId wait for the socket "joined" event that
  /// carries it. If it never comes, stop the skeleton and offer Retry.
  void _startJoinTimeout() {
    _joinTimeout?.cancel();
    _joinTimeout = Timer(ChatScreenRules.historyTimeout, () {
      if (isClosed || _leftChat || privateChatId.value.isNotEmpty) return;
      // The history already answered (a new chat has no chatId yet) or is
      // still running: not an error (S1).
      if (_historyLoaded || _historyRequestInFlight) return;
      isLoadingInitialMessages.value = false;
      // Same attempt as the failed load: counted once (S4).
      _onHistoryFailed(TimeoutException('socket join'), attempt: _lastAttempt);
    });
  }

  /// "Retry" on the load-error state.
  Future<void> retryLoadHistory() async {
    _bar.retrying(); // a failure of this user retry shows the bar at once
    if (privateChatId.value.isNotEmpty) {
      await getPrivateMessageHistory(privateChatId.value, userRetry: true);
      return;
    }
    isLoadingInitialMessages.value = true;
    _startJoinTimeout();
    if (_privatePeerId != null) {
      unawaited(
          getPrivateMessageHistoryByPeer(_privatePeerId!, userRetry: true));
    }
    final me = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    // If the socket is down it reconnects by itself and joins on connect.
    socketService.joinPrivateChat(
      userId: me,
      receiverId: memberData.userId.toString(),
    );
  }

  /// First visible item and its offset, to restore after prepending.
  ItemPosition? _topAnchor() {
    final visible = itemPositionsListener.itemPositions.value
        .where((p) => p.itemTrailingEdge > 0)
        .toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return visible.isEmpty ? null : visible.first;
  }

  /// Keeps the message the user was looking at in exactly the same place
  /// after [prepended] older messages were inserted above it.
  void _restoreAnchor(ItemPosition? anchor, int prepended) {
    if (anchor == null || prepended <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!itemScrollController.isAttached) return;
      itemScrollController.jumpTo(
        index: anchor.index + prepended,
        alignment: anchor.itemLeadingEdge,
      );
    });
  }

  /// Older page when the user reaches the top. One call at a time; stops
  /// when the API has no more; dedupes by id (page offsets shift when new
  /// messages arrive while the chat is open).
  Future<void> loadOlderPrivateMessages() async {
    if (privateChatId.value.isEmpty || _messages.isEmpty || !_historyLoaded) {
      return;
    }
    final retryAfter = _olderRetryAfter;
    if (retryAfter != null && DateTime.now().isBefore(retryAfter)) return;

    final page = _pager.begin();
    if (page == null) return;

    isLoadingOlderMessages.value = true;
    final anchor = _topAnchor();

    try {
      final cursor =
          _cursorSupported ? ChatScreenRules.oldestId(_messages) : null;
      log("OLDER MESSAGE API CALL => "
          "${cursor != null ? 'before=$cursor' : 'page=$page'}");
      final result = cursor != null
          ? await MessageRepo.privateChatHistory(
              chatId: privateChatId.value,
              before: cursor,
              limit: ChatScreenRules.pageSize,
            )
          : await MessageRepo.privateChatHistory(
              chatId: privateChatId.value,
              page: page,
              limit: ChatScreenRules.pageSize,
            );
      if (isClosed) return;

      if (result.status != true) {
        _pager.fail();
        _olderRetryAfter = DateTime.now().add(const Duration(seconds: 3));
        return;
      }

      final older = result.messageData ?? [];
      if (cursor != null &&
          !ChatScreenRules.cursorHonoured(older, before: cursor)) {
        // Older server ignored `before`: use page paging from now on, and
        // retry right away so the user doesn't have to scroll again.
        _cursorSupported = false;
        _pager.fail();
        Future.microtask(loadOlderPrivateMessages);
        return;
      }
      final merged = ChatScreenRules.merge(_messages, older.reversed.toList());
      _pager.complete(
        page: page,
        receivedCount: older.length,
        hasNextPage: cursor != null
            ? (result.pagination?.hasMore ?? result.pagination?.hasNextPage)
            : result.pagination?.hasNextPage,
      );
      privateCurrentPage.value = _pager.lastLoadedPage;

      if (merged.added > 0) {
        _messages
          ..clear()
          ..addAll(merged.messages);
        updateMessageStream();
        _restoreAnchor(anchor, merged.prepended);
      }
    } catch (e) {
      log("Load Older Private Messages Error: $e");
      _pager.fail();
      _olderRetryAfter = DateTime.now().add(const Duration(seconds: 3));
    } finally {
      isLoadingOlderMessages.value = false;
      hasMoreOlderMessages.value = _pager.hasMore;
    }
  }

  /// Backend v2.8.0 cursor paging (`before` / `after`). Set to false for this
  /// chat when the server ignores the cursor; page paging is used instead.
  bool _cursorSupported = true;

  /// After a socket reconnect or app resume: fetch what arrived meanwhile.
  /// Uses `after=<newest id>`; falls back to reading the newest pages until
  /// they overlap what is loaded.
  Future<void> syncNewerMessages() async {
    if (!_historyLoaded || privateChatId.value.isEmpty) return;
    if (_historyRequestInFlight) return;
    _historyRequestInFlight = true;

    try {
      final wasAtBottom = isUserAtBottom();
      var appended = 0;
      var cursorDone = false;

      final newest =
          _cursorSupported ? ChatScreenRules.newestId(_messages) : null;
      if (newest != null) {
        try {
          var after = newest;
          for (var round = 0; round < 5; round++) {
            final result = await MessageRepo.privateChatHistory(
              chatId: privateChatId.value,
              after: after,
              limit: 50,
            );
            if (isClosed) return;
            if (result.status != true) break;
            final batch = result.messageData ?? [];
            if (!ChatScreenRules.cursorHonoured(batch, after: after)) {
              _cursorSupported = false; // older server: use pages
              break;
            }
            final merged = ChatScreenRules.merge(_messages, batch);
            if (merged.added > 0) {
              appended += merged.added - merged.prepended;
              _messages
                ..clear()
                ..addAll(merged.messages);
            }
            final next = ChatScreenRules.newestId(batch);
            if (batch.isEmpty ||
                result.pagination?.hasMore != true ||
                next == null) {
              cursorDone = true;
              break;
            }
            after = next;
          }
        } catch (e) {
          log("Sync newer private messages (after=) error: $e");
        }
      }

      for (var page = 1; !cursorDone && page <= 5; page++) {
        final result = await MessageRepo.privateChatHistory(
          chatId: privateChatId.value,
          page: page,
          limit: ChatScreenRules.pageSize,
        );
        if (isClosed || result.status != true) return;

        final batch = result.messageData ?? [];
        final merged =
            ChatScreenRules.merge(_messages, batch.reversed.toList());
        final overlapped = merged.added < batch.length;
        if (merged.added > 0) {
          appended += merged.added - merged.prepended;
          _messages
            ..clear()
            ..addAll(merged.messages);
        }
        if (overlapped ||
            batch.isEmpty ||
            result.pagination?.hasNextPage == false) {
          break;
        }
      }

      if (appended > 0) {
        updateMessageStream();
        if (wasAtBottom) {
          scrollToBottom();
        } else {
          unreadBelowCount.value += appended;
          showScrollToBottom.value = true;
        }
        _scheduleMarkPrivateRead();
      }

      // Newer messages fetched: the chat is fresh again (bar goes).
      if (!isClosed && !_leftChat) _bar.success('gap fill');

      // Reconcile delivery / read receipts on existing recent messages (e.g. after network change)
      try {
        final recentResult = await MessageRepo.privateChatHistory(
          chatId: privateChatId.value,
          page: 1,
          limit: ChatScreenRules.pageSize,
        );
        if (recentResult.status == true && recentResult.messageData != null) {
          final recentMerge = ChatScreenRules.merge(
              _messages, recentResult.messageData!.reversed.toList());
          if (recentMerge.updated || recentMerge.added > 0) {
            _messages
              ..clear()
              ..addAll(recentMerge.messages);
            updateMessageStream();
          }
        }
      } catch (_) {}
    } catch (e) {
      log("Sync newer private messages error: $e");
    } finally {
      _historyRequestInFlight = false;
    }
  }

  /// Reply-jump to a message that is not loaded yet: page back until it is
  /// found (bounded). Returns its index, or -1.
  Future<int> _loadOlderUntilFound(int messageId) async {
    for (var i = 0; i < ChatScreenRules.maxReplyJumpPages; i++) {
      if (!_pager.hasMore) break;
      final before = _messages.length;
      await loadOlderPrivateMessages();
      final index = _messages.indexWhere((e) => e.id == messageId);
      if (index != -1) return index;
      if (_messages.length == before && !_pager.hasMore) break;
    }
    return _messages.indexWhere((e) => e.id == messageId);
  }
}

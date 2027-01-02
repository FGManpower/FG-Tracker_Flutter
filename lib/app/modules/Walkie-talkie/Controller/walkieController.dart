import 'dart:async';
import 'dart:io';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Services/walkie_live_activity_service.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum WalkieRole { caller, receiver }

enum WalkieAudioState { idle, listening, talking }

enum WalkieNetworkQuality {
  unknown,
  disconnected,
  weak,
  fair,
  good,
  strong,
}

enum WalkieMicPermissionState {
  granted,
  denied,
  permanentlyDenied,
  checking,
}

enum WalkieInitStage {
  notStarted,
  checkingPrerequisites,
  loadingChannel,
  connecting,
  preparingAudio,
  ready,
  permissionRequired,
  offline,
  recovering,
  failed,
}

class WalkieParticipant {
  final String userId;
  final String name;
  final String image;
  bool isMuted;
  bool isListening;
  bool isSpeaking;
  final bool hasExplicitMute;

  WalkieParticipant({
    required this.userId,
    required this.name,
    required this.image,
    this.isMuted = false,
    this.isListening = true,
    this.isSpeaking = false,
    this.hasExplicitMute = false,
  });

  factory WalkieParticipant.fromMap(Map<String, dynamic> map,
      {bool? defaultMuted}) {
    final hasMuteField = map.containsKey('isMuted') ||
        map.containsKey('muted') ||
        map.containsKey('is_muted') ||
        map.containsKey('status');
    final isMutedVal = hasMuteField
        ? ((map['isMuted'] ??
                map['muted'] ??
                map['is_muted'] ??
                (map['status'] == 'muted')) ==
            true)
        : (defaultMuted ?? false);

    final rawName = (map['name'] ?? map['userName'])?.toString();
    final rawPhone = (map['mobileNo'] ??
            map['MobileNo'] ??
            map['phone'] ??
            map['phoneNumber'])
        ?.toString();
    final rawCc = (map['countryCode'] ?? map['country_code'])?.toString();
    final resolvedName = ContactNameResolver.instance.resolve(
      phone: rawPhone,
      countryCode: rawCc,
      dbName: rawName,
      fallback: "User",
    );

    return WalkieParticipant(
      userId: (map['userId'] ?? map['user_id'] ?? map['id'])?.toString() ?? "",
      name: resolvedName.isNotEmpty ? resolvedName : "User",
      image: (map['image'] ?? map['profileImage'] ?? map['userImage'])
              ?.toString() ??
          "",
      isMuted: isMutedVal,
      isListening: map['isListening'] != false,
      isSpeaking: map['isSpeaking'] == true,
      hasExplicitMute: hasMuteField,
    );
  }
}

class GroupWalkieController extends GetxController {
  static const int lockDurationSeconds = 30;

  final role = WalkieRole.caller.obs;
  final audioState = WalkieAudioState.idle.obs;

  final isSpeakerOn = true.obs;
  final audioRoute = WalkieAudioRoute.speaker.obs;
  final hasBluetooth = false.obs;
  final bluetoothName = "Bluetooth".obs;
  final hasHeadset = false.obs;
  final headsetName = "Headset".obs;

  final isMuted = false.obs;
  final isSelfLocked = false.obs;
  final isChannelLocked = false.obs;
  final isConnected = false.obs;
  final hasMicPermission = false.obs;
  final micPermissionState = WalkieMicPermissionState.checking.obs;
  final initStage = WalkieInitStage.notStarted.obs;

  bool get isMicGranted =>
      micPermissionState.value == WalkieMicPermissionState.granted;

  void setMicPermissionState(WalkieMicPermissionState state) {
    micPermissionState.value = state;
    hasMicPermission.value = state == WalkieMicPermissionState.granted;
  }

  void setInitStage(WalkieInitStage stage) {
    initStage.value = stage;
  }

  final isPressed = false.obs;
  final dragOffset = 0.0.obs;

  final lockRemainingSeconds = 0.obs;

  final participants = <WalkieParticipant>[].obs;
  final totalParticipants = 0.obs;

  final activeSpeakerId = "".obs;
  final activeSpeakerName = "".obs;
  final activeSpeakerImage = "".obs;

  final networkQuality = WalkieNetworkQuality.unknown.obs;
  final networkLatencyMs = 0.obs;

  final statusMessage = "".obs;
  final showStatus = false.obs;
  final statusColor = Rx<Color>(Colors.orange);

  String? currentGroupId;
  Future<void> Function(Map<String, dynamic> newArgs)? onSwitchGroupRequested;
  Timer? _bannerTimer;
  Timer? _lockCountdownTimer;
  Timer? _speakerWatchdogTimer;

  bool get isTalking => audioState.value == WalkieAudioState.talking;
  bool get isListening => audioState.value == WalkieAudioState.listening;
  bool get hasActiveSpeaker => activeSpeakerId.value.isNotEmpty;
  String get _safeSelfUserId {
    final serviceId = GroupWalkieService.instance.selfUserId;
    if (serviceId != null && serviceId.isNotEmpty) return serviceId.trim();
    try {
      final storageId = Global.storageServices.get(PrefConst.userId)?.toString();
      if (storageId != null) return storageId.trim();
    } catch (_) {}
    return '';
  }

  String get safeSelfUserId => _safeSelfUserId;

  final RxMap<String, int> adminAlertCountdown = <String, int>{}.obs;
  final Map<String, Timer> _alertTimers = {};
  /// Real-time per-channel notification overrides received via socket.
  /// Keyed by `"<groupId>:<userId>"` so a preference change in one channel
  /// never leaks into another channel's member list.
  final RxMap<String, bool> memberNotificationStatus = <String, bool>{}.obs;

  static String _notifKey(String groupId, String memberId) =>
      '${groupId.trim()}:${memberId.trim()}';

  /// Returns the socket-reported state for [memberId] in [groupId], or null
  /// if no real-time update has been received (caller falls back to API data).
  bool? memberNotificationEnabledFor(String groupId, String memberId) {
    if (groupId.trim().isEmpty || memberId.trim().isEmpty) return null;
    return memberNotificationStatus[_notifKey(groupId, memberId)];
  }

  /// Applies a `walkie_member_notification_changed` event.
  /// Business rule: a user can have notifications ON for only ONE channel,
  /// so turning ON for [groupId] implicitly turns OFF every other channel
  /// we know about (including the currently opened one).
  void setMemberNotificationStatus(
    String memberId,
    bool enabled, {
    required String groupId,
  }) {
    final mId = memberId.trim();
    final gId = groupId.trim();
    if (mId.isEmpty || gId.isEmpty) return;

    if (enabled) {
      final suffix = ':$mId';
      for (final key in memberNotificationStatus.keys.toList()) {
        if (key.endsWith(suffix) && key != _notifKey(gId, mId)) {
          memberNotificationStatus[key] = false;
        }
      }
      final current = currentGroupId?.trim();
      if (current != null && current.isNotEmpty && current != gId) {
        memberNotificationStatus[_notifKey(current, mId)] = false;
      }
    }
    memberNotificationStatus[_notifKey(gId, mId)] = enabled;
  }

  void triggerAdminAlertForMember({
    required String groupId,
    required String memberId,
    required String memberName,
    required String groupName,
  }) {
    final cleanId = memberId.trim();
    if (cleanId.isEmpty) return;

    // Prevent double trigger if countdown is already running
    if ((adminAlertCountdown[cleanId] ?? 0) > 0) return;

    // 1. Start 10-second countdown
    adminAlertCountdown[cleanId] = 10;
    _alertTimers[cleanId]?.cancel();
    _alertTimers[cleanId] = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = adminAlertCountdown[cleanId] ?? 0;
      if (remaining <= 1) {
        adminAlertCountdown.remove(cleanId);
        timer.cancel();
        _alertTimers.remove(cleanId);
      } else {
        adminAlertCountdown[cleanId] = remaining - 1;
      }
    });

    // 2. Emit Socket Alert to target user
    final socket = GroupWalkieService.instance.socket;
    final myId = _safeSelfUserId;
    String myName = 'Group Admin';
    String myImage = '';
    try {
      myName = Global.storageServices.get(PrefConst.userName)?.toString() ?? 'Group Admin';
      myImage = Global.storageServices.get(PrefConst.profileImage)?.toString() ?? '';
    } catch (_) {}

    final payload = {
      'groupId': groupId,
      'groupName': groupName,
      'targetUserId': cleanId,
      'userId': cleanId,
      'adminId': myId,
      'adminName': myName,
      'speakerName': myName.isNotEmpty ? myName : 'Group Admin',
      'speakerImage': myImage,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    if (socket != null && socket.connected) {
      socket.emit('admin_alert_walkie_member', payload);
    } else {
      // 3. Fallback REST API call only when socket is disconnected
      try {
        HttpUtil().Authpost(
          '/walkie/channels/$groupId/alert-member',
          data: {
            'groupId': groupId,
            'targetUserId': cleanId,
            'adminId': myId,
          },
        ).catchError((_) => null);
      } catch (_) {}
    }

    // 4. User feedback
    if (Get.overlayContext != null) {
      try {
        Get.snackbar(
          appL10n.walkie_alertSentTitle,
          appL10n.walkie_alertSentMessage(memberName),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF1E1B2E),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.all(12),
          icon: const Icon(Icons.notifications_active_rounded, color: Color(0xFF22C55E)),
        );
      } catch (_) {}
    }
  }

  bool get isVoiceActive => isTalking || hasActiveSpeaker;

  bool get isRemoteSpeakerActive {
    final activeId = activeSpeakerId.value.trim();
    if (activeId.isEmpty) return false;
    final selfId = _safeSelfUserId;
    if (selfId.isNotEmpty) {
      if (activeId == selfId) return false;
      final activeNum = int.tryParse(activeId);
      final selfNum = int.tryParse(selfId);
      if (activeNum != null && selfNum != null && activeNum == selfNum) {
        return false;
      }
    }
    return true;
  }

  void updateNetworkQuality(WalkieNetworkQuality quality, int latencyMs) {
    networkQuality.value = quality;
    networkLatencyMs.value = latencyMs;
  }

  Map<String, dynamic>? args = Get.arguments;

  List<WalkieParticipant>? _sortedParticipantsCache;

  void _invalidateSortedCache() {
    _sortedParticipantsCache = null;
  }

  List<WalkieParticipant> get sortedParticipants {
    if (participants.isEmpty) {
      _sortedParticipantsCache = const [];
      return const [];
    }
    if (_sortedParticipantsCache != null) {
      return _sortedParticipantsCache!;
    }
    final list = List<WalkieParticipant>.from(participants);
    final selfId = _safeSelfUserId;

    list.sort((a, b) {
      if (selfId.isNotEmpty) {
        if (a.userId == selfId && b.userId != selfId) return -1;
        if (b.userId == selfId && a.userId != selfId) return 1;
      }
      if (a.isSpeaking && !b.isSpeaking) return -1;
      if (!a.isSpeaking && b.isSpeaking) return 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    _sortedParticipantsCache = list;
    return list;
  }

  @override
  void onInit() {
    super.onInit();
    audioRoute.value = GroupWalkieService.instance.audioRoute.value;
    isSpeakerOn.value = GroupWalkieService.instance.isSpeakerOn;
    hasBluetooth.value = GroupWalkieService.instance.hasBluetoothDevice.value;
    bluetoothName.value = GroupWalkieService.instance.bluetoothDeviceName.value;
    hasHeadset.value = GroupWalkieService.instance.hasHeadsetDevice.value;
    headsetName.value = GroupWalkieService.instance.headsetDeviceName.value;
    isMuted.value = GroupWalkieService.instance.isMuted;
    isConnected.value = GroupWalkieService.instance.socket?.connected ?? false;
    args = Get.arguments;
  }

  @override
  void onClose() {
    _bannerTimer?.cancel();
    _lockCountdownTimer?.cancel();
    _speakerWatchdogTimer?.cancel();
    onSwitchGroupRequested = null;
    if (Platform.isIOS) {
      WalkieLiveActivityService.instance.stopAll();
    }
    reset();
    super.onClose();
  }

  void setCurrentGroup(String groupId) {
    currentGroupId = groupId;
  }

  void setAudioRoute(WalkieAudioRoute route) {
    audioRoute.value = route;
    isSpeakerOn.value = route == WalkieAudioRoute.speaker;
  }

  void updateAvailableRoutes({
    required bool hasBt,
    required String btName,
    required bool hasHeadset,
    required String headsetName,
  }) {
    hasBluetooth.value = hasBt;
    bluetoothName.value = btName.isNotEmpty ? btName : "Bluetooth";
    this.hasHeadset.value = hasHeadset;
    this.headsetName.value = headsetName.isNotEmpty ? headsetName : "Headset";
  }

  Future<void> setRoute(WalkieAudioRoute route) async {
    await GroupWalkieService.instance.setAudioRoute(route);
  }

  void setConnected(bool value) {
    isConnected.value = value;
  }

  void setMicPermission(bool granted) {
    hasMicPermission.value = granted;
  }

  void setMuteFromService(bool muted) {
    isMuted.value = muted;
    final selfId = _safeSelfUserId;
    if (selfId.isNotEmpty) {
      setParticipantMuted(selfId, muted);
    }
  }

  void setParticipantMuted(String userId, bool muted) {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return;
    final index = participants.indexWhere((p) =>
        p.userId.trim() == cleanId ||
        (int.tryParse(p.userId) != null &&
            int.tryParse(p.userId) == int.tryParse(cleanId)));
    if (index != -1) {
      final p = participants[index];
      p.isMuted = muted;
      if (muted) {
        p.isSpeaking = false;
      }
      participants[index] = WalkieParticipant(
        userId: p.userId,
        name: p.name,
        image: p.image,
        isMuted: muted,
        isListening: p.isListening,
        isSpeaking: muted ? false : p.isSpeaking,
        hasExplicitMute: true,
      );
    } else {
      participants.add(
        WalkieParticipant(
          userId: cleanId,
          name: 'User',
          image: '',
          isMuted: muted,
          isListening: true,
          isSpeaking: false,
          hasExplicitMute: true,
        ),
      );
    }
    totalParticipants.value = participants.length;
    _invalidateSortedCache();
    participants.refresh();
  }

  void updateParticipantMute(String userId, bool isMuted) {
    setParticipantMuted(userId, isMuted);
  }

  IconData get audioRouteIcon {
    switch (audioRoute.value) {
      case WalkieAudioRoute.bluetooth:
        return Icons.bluetooth_audio_rounded;
      case WalkieAudioRoute.headset:
        return Icons.headphones_rounded;
      case WalkieAudioRoute.earpiece:
        return Platform.isIOS
            ? Icons.phone_iphone_rounded
            : Icons.phone_android_rounded;
      case WalkieAudioRoute.speaker:
      default:
        return Icons.volume_up_rounded;
    }
  }

  /// Device name for display. "Bluetooth" / "Headset" are internal default
  /// ids (compared in GroupWalkieService), shown translated.
  String get bluetoothDisplayName {
    final n = bluetoothName.value;
    return (n.isNotEmpty && n != "Bluetooth") ? n : appL10n.walkie_audioBluetooth;
  }

  String get headsetDisplayName {
    final n = headsetName.value;
    return (n.isNotEmpty && n != "Headset") ? n : appL10n.walkie_audioHeadset;
  }

  String get audioRouteLabel {
    switch (audioRoute.value) {
      case WalkieAudioRoute.bluetooth:
        return bluetoothDisplayName;
      case WalkieAudioRoute.headset:
        return headsetDisplayName;
      case WalkieAudioRoute.earpiece:
        return Platform.isIOS ? "iPhone" : appL10n.walkie_audioPhone;
      case WalkieAudioRoute.speaker:
      default:
        return appL10n.walkie_audioSpeaker;
    }
  }

  void addOrUpdateParticipantsBatch(List<WalkieParticipant> newParticipants) {
    if (newParticipants.isEmpty) return;
    final map = <String, WalkieParticipant>{};
    for (final p in participants) {
      map[p.userId.trim()] = p;
    }
    for (final p in newParticipants) {
      if (p.userId.isEmpty) continue;
      final cleanId = p.userId.trim();
      final existing = map[cleanId];
      if (existing != null) {
        map[cleanId] = WalkieParticipant(
          userId: p.userId,
          name: (p.name.isNotEmpty && p.name != 'User') ? p.name : existing.name,
          image: p.image.isNotEmpty ? p.image : existing.image,
          isMuted: p.hasExplicitMute ? p.isMuted : existing.isMuted,
          isListening: p.isListening,
          isSpeaking: p.isSpeaking,
          hasExplicitMute: p.hasExplicitMute || existing.hasExplicitMute,
        );
      } else {
        map[cleanId] = p;
      }
    }
    participants.assignAll(map.values.toList());
    totalParticipants.value = participants.length;
    _invalidateSortedCache();
  }

  void addOrUpdateParticipant(WalkieParticipant p) {
    if (p.userId.isEmpty) return;
    final cleanId = p.userId.trim();
    final index = participants.indexWhere((item) =>
        item.userId.trim() == cleanId ||
        (int.tryParse(item.userId) != null &&
            int.tryParse(item.userId) == int.tryParse(cleanId)));
    if (index != -1) {
      final existing = participants[index];
      participants[index] = WalkieParticipant(
        userId: p.userId,
        name: (p.name.isNotEmpty && p.name != 'User') ? p.name : existing.name,
        image: p.image.isNotEmpty ? p.image : existing.image,
        isMuted: p.hasExplicitMute ? p.isMuted : existing.isMuted,
        isListening: p.isListening,
        isSpeaking: p.isSpeaking,
        hasExplicitMute: p.hasExplicitMute || existing.hasExplicitMute,
      );
    } else {
      participants.add(p);
    }
    totalParticipants.value = participants.length;
    _invalidateSortedCache();
    participants.refresh();
  }

  void removeParticipant(String userId) {
    if (userId.isEmpty) return;
    final cleanId = userId.trim();
    participants.removeWhere((p) =>
        p.userId.trim() == cleanId ||
        (int.tryParse(p.userId) != null &&
            int.tryParse(p.userId) == int.tryParse(cleanId)));
    totalParticipants.value = participants.length;
    _invalidateSortedCache();
    participants.refresh();
  }

  void updateParticipants(
    List<WalkieParticipant> list, {
    String? activeSpeaker,
  }) {
    final myId = GroupWalkieService.instance.selfUserId ??
        Global.storageServices.get(PrefConst.userId)?.toString();

    final map = <String, WalkieParticipant>{};

    // 1. Preserve existing participants (especially self user)
    for (final p in participants) {
      final cleanId = p.userId.trim();
      if (cleanId.isNotEmpty) {
        map[cleanId] = p;
      }
    }

    // 2. Merge incoming participants from server
    for (final newP in list) {
      final cleanId = newP.userId.trim();
      if (cleanId.isEmpty) continue;
      WalkieParticipant? existing = map[cleanId];
      if (existing == null) {
        final parsedCleanId = int.tryParse(cleanId);
        if (parsedCleanId != null) {
          for (final p in map.values) {
            if (int.tryParse(p.userId) == parsedCleanId) {
              existing = p;
              break;
            }
          }
        }
      }

      if (existing != null) {
        map[cleanId] = WalkieParticipant(
          userId: newP.userId,
          name: (newP.name.isNotEmpty && newP.name != 'User')
              ? newP.name
              : existing.name,
          image: newP.image.isNotEmpty ? newP.image : existing.image,
          isMuted: newP.hasExplicitMute ? newP.isMuted : existing.isMuted,
          isListening: newP.isListening,
          isSpeaking: newP.isSpeaking,
          hasExplicitMute: newP.hasExplicitMute || existing.hasExplicitMute,
        );
      } else {
        map[cleanId] = newP;
      }
    }

    // 3. Ensure self user is always present
    if (myId != null && myId.trim().isNotEmpty) {
      final cleanMyId = myId.trim();
      final parsedMyId = int.tryParse(cleanMyId);
      bool hasSelf = map.containsKey(cleanMyId);
      if (!hasSelf && parsedMyId != null) {
        for (final p in map.values) {
          if (int.tryParse(p.userId) == parsedMyId) {
            hasSelf = true;
            break;
          }
        }
      }

      if (!hasSelf) {
        final myName =
            Global.storageServices.get(PrefConst.userName)?.toString() ?? 'You';
        final myImage =
            Global.storageServices.get(PrefConst.profileImage)?.toString() ?? '';
        map[cleanMyId] = WalkieParticipant(
          userId: cleanMyId,
          name: myName,
          image: myImage,
          isSpeaking: false,
          isListening: true,
        );
      }
    }

    final mergedList = map.values.toList();
    participants.assignAll(mergedList);
    totalParticipants.value = mergedList.length;

    if (activeSpeaker != null && activeSpeaker.isNotEmpty) {
      activeSpeakerId.value = activeSpeaker;
      WalkieParticipant? speaker;
      for (final p in mergedList) {
        if (p.userId == activeSpeaker) {
          speaker = p;
          break;
        }
      }
      if (speaker != null) {
        activeSpeakerName.value = speaker.name;
        activeSpeakerImage.value = speaker.image;
        for (final p in participants) {
          p.isSpeaking = p.userId == activeSpeaker;
        }
      }
    } else {
      activeSpeakerId.value = "";
      activeSpeakerName.value = "";
      activeSpeakerImage.value = "";
      for (final p in participants) {
        p.isSpeaking = false;
      }
    }
    _invalidateSortedCache();
    participants.refresh();
  }

  void onSpeakerActive({
    required String speakerId,
    required String speakerName,
    required String speakerImage,
  }) {
    _speakerWatchdogTimer?.cancel();
    // Auto-expire after 15 seconds in case release packet is dropped
    _speakerWatchdogTimer = Timer(const Duration(seconds: 15), () {
      onSpeakerStopped();
    });

    activeSpeakerId.value = speakerId;
    final matchedParticipant = speakerId.isNotEmpty
        ? participants.firstWhereOrNull((p) => p.userId == speakerId)
        : null;
    activeSpeakerName.value = (matchedParticipant != null &&
            matchedParticipant.name.trim().isNotEmpty &&
            matchedParticipant.name != 'User')
        ? matchedParticipant.name
        : ContactNameResolver.instance.resolve(
            dbName: speakerName,
            fallback: speakerName,
          );
    activeSpeakerImage.value = speakerImage;

    if (!isTalking) {
      audioState.value = WalkieAudioState.listening;
    }

    if (speakerId.isNotEmpty) {
      final index = participants.indexWhere((p) => p.userId == speakerId);
      if (index != -1) {
        participants[index].isSpeaking = true;
        if (speakerName.isNotEmpty && speakerName != 'User') {
          final existing = participants[index];
          participants[index] = WalkieParticipant(
            userId: speakerId,
            name: speakerName,
            image: speakerImage.isNotEmpty ? speakerImage : existing.image,
            isMuted: existing.isMuted,
            isListening: existing.isListening,
            isSpeaking: true,
          );
        }
      } else {
        participants.add(WalkieParticipant(
          userId: speakerId,
          name: speakerName.isNotEmpty ? speakerName : "User",
          image: speakerImage,
          isSpeaking: true,
          isListening: true,
        ));
      }
    }

    for (final p in participants) {
      if (p.userId != speakerId) {
        p.isSpeaking = false;
      }
    }
    totalParticipants.value = participants.length;
    _invalidateSortedCache();
    participants.refresh();
  }

  void onSpeakerStopped() {
    _speakerWatchdogTimer?.cancel();
    _speakerWatchdogTimer = null;
    final hadActiveSpeaker = activeSpeakerId.value.isNotEmpty;
    activeSpeakerId.value = "";
    activeSpeakerName.value = "";
    activeSpeakerImage.value = "";

    bool hadSpeakingParticipant = false;
    for (final p in participants) {
      if (p.isSpeaking) {
        p.isSpeaking = false;
        hadSpeakingParticipant = true;
      }
    }
    if (hadActiveSpeaker || hadSpeakingParticipant) {
      _invalidateSortedCache();
      participants.refresh();
    }

    if (!isTalking) {
      audioState.value = WalkieAudioState.listening;
    }
  }

  void startTalking() {
    if (isChannelLocked.value) return;
    audioState.value = WalkieAudioState.talking;
  }

  void stopTalking() {
    if (audioState.value == WalkieAudioState.talking) {
      audioState.value = WalkieAudioState.listening;
    }
    final selfId = _safeSelfUserId;
    final activeId = activeSpeakerId.value.trim();
    if (activeId.isNotEmpty && selfId.isNotEmpty) {
      if (activeId == selfId ||
          (int.tryParse(activeId) != null &&
              int.tryParse(activeId) == int.tryParse(selfId))) {
        onSpeakerStopped();
      }
    }
  }

  void setPressed(bool value) {
    isPressed.value = value;
  }

  void setDragOffset(double value) {
    dragOffset.value = value;
  }

  void activateSelfLock(VoidCallback onExpire) {
    isSelfLocked.value = true;
    _startLockCountdown(onExpire);
  }

  void _startLockCountdown(VoidCallback onExpire) {
    _lockCountdownTimer?.cancel();
    lockRemainingSeconds.value = lockDurationSeconds;

    _lockCountdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (lockRemainingSeconds.value <= 1) {
        t.cancel();
        lockRemainingSeconds.value = 0;
        onExpire();
      } else {
        lockRemainingSeconds.value--;
      }
    });
  }

  void resetSelfLock() {
    _lockCountdownTimer?.cancel();
    _lockCountdownTimer = null;
    lockRemainingSeconds.value = 0;
    isSelfLocked.value = false;
  }

  void forceUnlockAndReset() {
    _lockCountdownTimer?.cancel();
    _lockCountdownTimer = null;
    lockRemainingSeconds.value = 0;
    isSelfLocked.value = false;
    isPressed.value = false;
    dragOffset.value = 0.0;
    stopTalking();
  }

  void showBusyMessage(String speakerName) {
    _displayBanner(
      speakerName.isEmpty
          ? appL10n.walkie_channelBusy
          : appL10n.walkie_isTalking(speakerName),
      Colors.orange,
    );
  }

  void showMutedMessage() {
    _displayBanner(appL10n.walkie_mutedListeningOnly, Colors.redAccent);
  }

  void showLockedMessage() {
    _displayBanner(appL10n.walkie_channelLocked, Colors.redAccent);
  }

  void showPermissionDeniedMessage() {
    _displayBanner(appL10n.walkie_micPermissionRequired, Colors.redAccent);
  }

  void showLockExpiredMessage() {
    _displayBanner(appL10n.walkie_lockTimeout, Colors.orange);
  }

  void showTrialEndedMessage() {
    _displayBanner(
        appL10n.walkie_trialEndedSubscribe, Colors.redAccent);
  }

  void showNoVoiceSeatMessage() {
    _displayBanner(appL10n.walkie_noVoiceSeatListenOnly,
        Colors.orange.shade800);
  }

  void showNoInternetMessage() {
    _displayBanner(appL10n.common_noInternet, Colors.redAccent);
  }

  void showPoorConnectionMessage() {
    _displayBanner(appL10n.walkie_poorConnection, Colors.orange);
  }

  void showReconnectingMessage() {
    _displayBanner(appL10n.walkie_reconnectingServer, Colors.orange);
  }

  void showGenericErrorMessage(String msg) {
    _displayBanner(msg, Colors.redAccent);
  }

  void onChannelLocked({required bool isLocked}) {
    isChannelLocked.value = isLocked;
    _displayBanner(
      isLocked ? appL10n.walkie_channelLocked : appL10n.walkie_channelUnlocked,
      isLocked ? Colors.redAccent : Colors.green,
    );
  }

  void showStatusMessage(String msg, Color color, {Duration duration = const Duration(seconds: 3)}) {
    _bannerTimer?.cancel();
    statusMessage.value = msg;
    statusColor.value = color;
    showStatus.value = true;
    _bannerTimer = Timer(duration, () {
      showStatus.value = false;
    });
  }

  void _displayBanner(String msg, Color color) {
    showStatusMessage(msg, color, duration: const Duration(seconds: 2));
  }

  String get currentGroupName {
    final nameFromArgs = args?['groupName']?.toString();
    if (nameFromArgs != null &&
        nameFromArgs.trim().isNotEmpty &&
        nameFromArgs != 'Site Operations Team') {
      return nameFromArgs.trim();
    }
    final groupId = args?['groupId']?.toString() ?? '';
    if (Get.isRegistered<GroupController>()) {
      final gc = Get.find<GroupController>();
      final match =
          gc.groupData.firstWhereOrNull((g) => g.id?.toString() == groupId);
      if (match != null && (match.groupName?.trim().isNotEmpty ?? false)) {
        return match.groupName!.trim();
      }
      if (gc.groupData.isNotEmpty &&
          (gc.groupData.first.groupName?.trim().isNotEmpty ?? false)) {
        return gc.groupData.first.groupName!.trim();
      }
    }
    return appL10n.walkie_defaultGroupName;
  }

  String get currentGroupDesc {
    final descFromArgs = args?['groupDesc']?.toString();
    if (descFromArgs != null && descFromArgs.trim().isNotEmpty) {
      return descFromArgs.trim();
    }
    final groupId = args?['groupId']?.toString() ?? '';
    if (Get.isRegistered<GroupController>()) {
      final gc = Get.find<GroupController>();
      final match =
          gc.groupData.firstWhereOrNull((g) => g.id?.toString() == groupId);
      if (match != null && (match.groupDesc?.trim().isNotEmpty ?? false)) {
        return match.groupDesc!.trim();
      }
    }
    return '';
  }

  String get currentGroupCode {
    final codeFromArgs = args?['groupCode']?.toString();
    if (codeFromArgs != null && codeFromArgs.trim().isNotEmpty) {
      return codeFromArgs.trim();
    }
    final groupId = args?['groupId']?.toString() ?? '';
    if (Get.isRegistered<GroupController>()) {
      final gc = Get.find<GroupController>();
      final match =
          gc.groupData.firstWhereOrNull((g) => g.id?.toString() == groupId);
      if (match != null && (match.groupCode?.trim().isNotEmpty ?? false)) {
        return match.groupCode!.trim();
      }
    }
    return '';
  }

  void reset() {
    _bannerTimer?.cancel();
    _lockCountdownTimer?.cancel();
    _speakerWatchdogTimer?.cancel();
    _bannerTimer = null;
    _lockCountdownTimer = null;
    _speakerWatchdogTimer = null;
    for (final timer in _alertTimers.values) {
      timer.cancel();
    }
    _alertTimers.clear();
    adminAlertCountdown.clear();
    memberNotificationStatus.clear();
    networkQuality.value = WalkieNetworkQuality.unknown;
    networkLatencyMs.value = 0;
    role.value = WalkieRole.caller;
    audioState.value = WalkieAudioState.idle;
    isChannelLocked.value = false;
    isMuted.value = false;
    isSelfLocked.value = false;
    isPressed.value = false;
    dragOffset.value = 0.0;
    lockRemainingSeconds.value = 0;
    _invalidateSortedCache();
    participants.clear();
    totalParticipants.value = 0;
    activeSpeakerId.value = "";
    activeSpeakerName.value = "";
    activeSpeakerImage.value = "";
    showStatus.value = false;
    statusMessage.value = "";
    statusColor.value = Colors.orange;
    currentGroupId = null;
  }
}

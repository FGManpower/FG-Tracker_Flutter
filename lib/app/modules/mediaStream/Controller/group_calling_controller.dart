import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:fgtracker/app/Core/global/launchedFromCall.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_SignallingService.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_data_settings.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_quality.dart';
import 'package:fgtracker/app/Data/Services/screen_share_service.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/call_audio_route_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_end_probe.dart';
import 'package:fgtracker/app/modules/mediaStream/Widget/groupCallMore_Sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:get/get.dart' hide navigator;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:proximity_screen_lock/proximity_screen_lock.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Model/group_call_participant.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_platform.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/in_app_group_call_overlay_service.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import '../Services/call_entry.dart';
import '../Services/call_permissions.dart';
import '../Services/call_pip.dart';
import '../Widget/audio_route_sheet.dart';
import '../Widget/group_call_sheets.dart';

class GroupCallingController extends GetxController with WidgetsBindingObserver {
  static bool isExitingRoute = false;

  Map<String, dynamic> get args {
    final raw = Get.arguments;
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const <String, dynamic>{};
  }

  final RxInt participantsUiTick = 0.obs;

  String groupId = '';
  String groupName = 'Group Call';
  String? groupProfile;
  bool isVideo = false;
  int totalMemberCount = 0;
  String callType = "outgoing";
  bool isEscalated = false;
  bool isDirectGroupCall = false;
  bool isCallLink = false;
  String linkToken = '';
  List<String> directParticipantIds = <String>[];
  String? callId;
  String? callerId;
  final CallQualityEvaluator _quality = CallQualityEvaluator(
    maxRttMs: 500,
    maxLossPercent: 10,
    maxJitterMs: 80,
    samplesToFlip: 2,
    suggestCameraOffAfter: 4,
  );
  bool _initialMuted = false;
  bool _ending = false;
  bool get isEnding => _ending;
  bool _wasMutedBeforeHold = false;
  bool _manualHold = false;
  bool _waitingCallHold = false;
  bool _nativeCallHold = false;
  bool _audioFocusHold = false;
  bool _videoOnBeforeHold = false;
  Timer? _waitingTimer;

  RxString callStatus = "Calling...".obs;
  Timer? callTimer;
  Timer? _statsTimer;
  CallEndProbe? _endProbe;
  RxInt callDurationSeconds = 0.obs;

  RxBool isAudioOn = true.obs;
  RxBool isVideoOn = true.obs;
  RxBool isFrontCamera = true.obs;
  RxBool isOnHold = false.obs;
  RxBool isHandRaised = false.obs;
  RxBool isPoorConnection = false.obs;
  RxString poorConnectionMessage = ''.obs;
  RxString activeSpeakerId = "".obs;
  final RxList<Map<String, dynamic>> activeReactions = <Map<String, dynamic>>[].obs;
  final Rxn<Map<String, dynamic>> waitingCall = Rxn<Map<String, dynamic>>();
  final RxBool isMinimized = false.obs;

  bool get isCallLive =>
      !isClosed && !_ending && callStatus.value.toLowerCase() != "ended";

  bool get isHost {
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    return myId.isNotEmpty && (callerId == myId || callType == "outgoing" || callType == "direct");
  }

  bool get isConnected =>
      callTimer != null ||
      callDurationSeconds.value > 0 ||
      callStatus.value == "Connected";

  void minimizeCall() {
    isMinimized.value = true;
    InAppGroupCallOverlayService.instance.showOverlay(this);
    final NavigatorState? nav = Get.key.currentState;
    final String prev = Get.previousRoute.trim().toLowerCase();
    final bool prevIsSplash = prev.isEmpty || prev == '/' || prev.contains('splash');
    if (nav != null && nav.canPop() && !prevIsSplash) {
      nav.pop();
    } else {
      Get.offAllNamed(Routes.Home_Screen);
    }
  }

  RxBool isScreenSharing = false.obs;
  webrtc.MediaStream? screenStream;
  final RxSet<String> screenSharingUsers = <String>{}.obs;

  RxBool memberDataLoading = false.obs;
  var memberData = <MemberData>[].obs;
  var responseError = "".obs;

  RxList<GroupCallParticipant> activeParticipants = <GroupCallParticipant>[].obs;
  final RxList<GroupCallParticipant> allGroupMembers = <GroupCallParticipant>[].obs;
  final RxList<GroupCallParticipant> notInCallParticipants = <GroupCallParticipant>[].obs;
  final RxList<GroupCallParticipant> sheetInCallParticipants = <GroupCallParticipant>[].obs;
  webrtc.RTCVideoRenderer localRenderer = webrtc.RTCVideoRenderer();

  final RxnString pinnedUserId = RxnString();
  final RxnString fullScreenShareUserId = RxnString();

  final RxBool showControls = true.obs;
  Timer? _controlsTimer;

  void _log(String message) => log('[GroupCallingController] $message');

  late final CallAudioRouteController audioRouteController;
  late final String _audioRouteTag;
  Worker? _routeWorker;
  final Set<String> _groupMemberIds = <String>{};


  static const int maxAllowedVideos = 4;

  void _safeExitOnFailure() {
    if (isClosed || _ending) return;
    isExitingRoute = true;
    CallSessionState.reset();
    final NavigatorState? nav = Get.key.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
      return;
    }
    if (Get.currentRoute == Routes.groupCallingScreen) {
      Get.offAllNamed(Routes.Home_Screen);
    }
  }

  Future<Map<String, String>> _resolveSelfIdentity() async {
    String uid = '';
    String name = '';
    String img = '';
    try {
      uid = Global.storageServices.get(PrefConst.userId)?.toString().trim() ?? '';
      name = Global.storageServices.get(PrefConst.userName)?.toString().trim() ?? '';
      img = Global.storageServices.get(PrefConst.profileImage)?.toString().trim() ?? '';
    } catch (_) {}
    if (uid.isEmpty || uid == 'null') {
      try {
        final prefs = await SharedPreferences.getInstance();
        uid = prefs.getString(PrefConst.userId)?.trim() ??
            prefs.get(PrefConst.userId)?.toString().trim() ??
            '';
        if (name.isEmpty) {
          name = prefs.getString(PrefConst.userName)?.trim() ?? '';
        }
        if (img.isEmpty) {
          img = prefs.getString(PrefConst.profileImage)?.trim() ?? '';
        }
      } catch (_) {}
    }
    if (uid == 'null') uid = '';
    if (name == 'null' || name.isEmpty) name = appL10n.common_you;
    if (img == 'null') img = '';
    return {'userId': uid, 'name': name, 'image': img};
  }

  @override
  void onInit() {
    super.onInit();
    isExitingRoute = false;
    CallSessionState.isCallActive = true;
    final rawSid = args['sessionId']?.toString().trim() ?? '';
    if (rawSid.isNotEmpty) {
      CallSessionState.sessionId = rawSid;
    }
    if (args['fromCallKit'] == true) {
      CallSessionState.launchedFromCall = true;
    }

    _audioRouteTag = "group_call_audio_${args['callId'] ?? callId ?? DateTime.now().microsecondsSinceEpoch}";

    audioRouteController = Get.put(
      CallAudioRouteController(),
      tag: _audioRouteTag,
    );

    _routeWorker = ever<CallAudioRoute>(
      audioRouteController.currentRoute,
          (_) => _updateProximitySensor(),
    );

    _initData();
    if (args.isNotEmpty) {
      ScreenShareForegroundService.lastCallArgs = Map<String, dynamic>.from(args);
    }
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
    resetControlsTimer();
    _bindServiceCallbacks();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed && !_ending) {
        unawaited(_startGroupCallAfterPermissions());
      }
    });
  }

  Future<void> _startGroupCallAfterPermissions() async {
    final perm = await CallPermissionFlow()
        .beforeCall(video: isVideo, incoming: callType == "incoming");
    if (isClosed || _ending) return;
    if (!perm.proceed) {
      if (callType == "incoming" && callId != null && callId!.isNotEmpty) {
        unawaited(Socket_GroupCallService.instance.rejectGroupCall(callId!, groupId));
      }
      _safeExitOnFailure();
      return;
    }
    if (!perm.video && isVideo) {
      isVideo = false;
      isVideoOn.value = false;
      activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isVideoOn.value = false;
      activeParticipants.refresh();
      participantsUiTick.value++;
    }

    final self = await _resolveSelfIdentity();
    if (isClosed || _ending) return;
    final myUid = self['userId'] ?? '';
    final myName = self['name'] ?? appL10n.common_you;
    final myImage = self['image'] ?? '';
    if (myUid.isNotEmpty &&
        (Socket_GroupCallService.instance.selfUserId == null ||
            Socket_GroupCallService.instance.selfUserId!.isEmpty)) {
      Socket_GroupCallService.instance.init(myUid);
    }

    final svc = Socket_GroupCallService.instance;

    if (callType == "direct" && directParticipantIds.isNotEmpty) {
      _playSound();
      unawaited(
        svc.startDirectGroupCall(
          participantIds: directParticipantIds,
          isVideo: isVideo,
          callName: groupName,
          onResponse: (success, generatedCallId, generatedGroupId, errorMessage) {
            if (isClosed || _ending) return;
            if (success) {
              callId = generatedCallId;
              if (generatedGroupId != null && generatedGroupId.isNotEmpty) {
                groupId = generatedGroupId;
              }
              callStatus.value = "Ringing...";
              _startOutgoingRingTimer();
            } else {
              _stopSound();
              Utils().fluttertoast(errorMessage ?? appL10n.call_groupCallInitFailed);
              _safeExitOnFailure();
            }
          },
        ),
      );
    } else if (callType == "outgoing" && !isEscalated) {
      _playSound();
      unawaited(
        svc.startGroupCall(
          groupId: groupId,
          isVideo: isVideo,
          callerName: myName,
          callerProfileImage: myImage,
          onResponse: (success, generatedCallId, errorMessage) {
            if (isClosed || _ending) return;
            if (success) {
              callId = generatedCallId;
              callStatus.value = "Ringing...";
              _startOutgoingRingTimer();
            } else {
              _stopSound();
              Utils().fluttertoast(errorMessage ?? appL10n.call_groupCallInitFailed);
              _safeExitOnFailure();
            }
          },
        ),
      );
    } else if (isCallLink && linkToken.isNotEmpty) {
      callStatus.value = "Connecting...";
      unawaited(
        svc.joinCallLink(linkToken, (success) {
          if (isClosed || _ending) return;
          if (!success) {
            _stopSound();
            Utils().fluttertoast(appL10n.call_sessionConnectFailed);
            _safeExitOnFailure();
          } else {
            _syncParticipants();
            if (_initialMuted) {
              svc.emitMute(isMuted: true);
            }
          }
        }),
      );
    } else {
      callStatus.value = isEscalated ? "Calling..." : "Connecting...";
      if (callId != null && callId!.isNotEmpty) {
        unawaited(
          svc.joinGroupCall(callId!, groupId, (success) {
            if (isClosed || _ending) return;
            if (!success) {
              _stopSound();
              Utils().fluttertoast(appL10n.call_sessionConnectFailed);
              _safeExitOnFailure();
            } else {
              _syncParticipants();
              if (_initialMuted) {
                svc.emitMute(isMuted: true);
              }
            }
          }),
        );
      }
    }

    try {
      await CallPlatform.instance.startCallService(video: isVideo);
      await _setupLocalMedia(resolvedUserId: myUid, resolvedName: myName, resolvedImage: myImage);
      await Socket_GroupCallService.instance.onLocalStreamReady();
      _startStatsAndHealthLoop();
      if (args['fromCallKit'] == true) {
        final String sid = CallSessionState.sessionId ?? '';
        final String cid = callId ?? '';
        if (sid.isNotEmpty || cid.isNotEmpty) {
          unawaited(
            CallKitService.releaseAudioOwnership(sid, callId: cid)
                .catchError((_) => false),
          );
        }
      }
      unawaited(
        CallPlatform.instance.startNativeInterruptionMonitor(
          sessionId: CallSessionState.sessionId ?? callId,
        ),
      );
    } catch (e) {
      _log('setupLocalMedia failed: $e');
      Utils().fluttertoast(appL10n.call_cameraMicRequired);
      if (callId != null && callId!.isNotEmpty) {
        await endCall(type: 'media_failed');
      } else {
        _safeExitOnFailure();
      }
    }

    final gid = groupId.isNotEmpty ? groupId : (args["groupId"]?.toString() ?? "");
    if (!isCallLink &&
        gid.isNotEmpty &&
        int.tryParse(gid) != null &&
        !(isEscalated && gid == callId)) {
      getGroupMembersData(gid);
    }
  }

  void _bindServiceCallbacks() {
    final svc = Socket_GroupCallService.instance;


    svc.onParticipantsUpdated = _syncParticipants;
    svc.onParticipantJoined = _onParticipantJoined;
    svc.onParticipantLeft = _onParticipantLeft;
    svc.onCallEnded = _onRemoteCallEnded;
    svc.onParticipantRejected = _onParticipantRejected;
    svc.onParticipantMuteChanged = _onParticipantMuteChanged;
    svc.onParticipantCameraChanged = (uid, state) => _syncParticipants();
    svc.onParticipantsRosterUpdated = _onParticipantsRosterUpdated;
    svc.onRemoteAudioTrackReceived = (audioTrack) {
      unawaited(audioRouteController.onRemoteAudioTrack(audioTrack));
    };

    svc.onScreenShareStarted = (userId) {
      screenSharingUsers.add(userId);
      pinnedUserId.value = userId;
      Utils().fluttertoast(
          appL10n.call_personSharingScreen(svc.getParticipantName(userId)));
    };
    svc.onScreenShareStopped = (userId) {
      screenSharingUsers.remove(userId);
      if (pinnedUserId.value == userId) pinnedUserId.value = null;
      if (fullScreenShareUserId.value == userId) closeFullScreenShare();
    };
    svc.onReactionReceived = (data) {
      final entry = {
        'id': '${data['userId']}_${data['timestamp'] ?? DateTime.now().millisecondsSinceEpoch}',
        'userId': data['userId']?.toString() ?? '',
        'name': data['name']?.toString() ?? 'Someone',
        'emoji': data['emoji']?.toString() ?? '',
      };
      activeReactions.add(entry);
      Future.delayed(const Duration(seconds: 3), () {
        activeReactions.removeWhere((r) => r['id'] == entry['id']);
      });
    };
    svc.onHandRaiseChanged = (data) {
      final uid = data['userId']?.toString();
      final isRaised = data['isRaised'] == true;
      if (uid != null && uid.isNotEmpty) {
        final p = activeParticipants.firstWhereOrNull((e) => e.userId == uid);
        if (p != null) p.handRaised.value = isRaised;
        activeParticipants.refresh();
      }
    };
    svc.onHostMutedAll = (mutedBy) {
      if (isAudioOn.value) {
        isAudioOn.value = false;
        Socket_GroupCallService.instance.localStream
            ?.getAudioTracks()
            .forEach((t) => t.enabled = false);
        activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isMuted.value = true;
      }
      Utils().fluttertoast('Muted by ${svc.getParticipantName(mutedBy)}');
    };
    svc.onCallWaitingReceived = (data) => showWaitingCall(data);
  }

  void _updateProximitySensor({bool forceDisable = false}) {
    if (forceDisable) {
      ProximityScreenLock.setActive(false);
      return;
    }
    bool isCallRoute = Get.currentRoute == Routes.groupCallingScreen;
    bool shouldEnable = !isVideo &&
        audioRouteController.currentRoute.value == CallAudioRoute.earpiece &&
        isCallRoute;
    ProximityScreenLock.setActive(shouldEnable);
  }

  void onSheetOpened() => _updateProximitySensor(forceDisable: true);
  void onSheetClosed() => _updateProximitySensor();

  Future<void> openAudioRoutePicker(BuildContext context) async {
    if (!context.mounted) return;
    await CallPermissionFlow().bluetoothForRoutes(
      devicePresent: audioRouteController.availableRoutes
          .contains(CallAudioRoute.bluetooth),
    );
    if (!context.mounted) return;
    onSheetOpened();
    try {
      await audioRouteController.checkDevices();
      if (!context.mounted) return;
      final CallAudioRoute? selected = await showAudioRouteSheet(context, audioRouteController);
      if (selected != null) await audioRouteController.selectRoute(selected);
    } finally {
      onSheetClosed();
    }
  }

  void _onParticipantsRosterUpdated(List<Map<String, dynamic>> participants, int total) {
    totalMemberCount = total > 0 ? total : totalMemberCount;
    final myUserId = Global.storageServices.get(PrefConst.userId)?.toString();

    for (final p in participants) {
      final uid = p['userId']?.toString();
      if (uid == null || uid.isEmpty) continue;

      _groupMemberIds.add(uid);

      final name = (p['name'] ?? 'User $uid').toString();
      final image = p['profileImage']?.toString();

      final idx = allGroupMembers.indexWhere((e) => e.userId == uid);
      if (idx >= 0) {
        if (name.isNotEmpty) allGroupMembers[idx].name = name;
        if (image != null && image.isNotEmpty) {
          allGroupMembers[idx].profileImage = image;
        }
      } else {
        allGroupMembers.add(GroupCallParticipant(
          userId: uid,
          name: name,
          profileImage: (image == null || image.isEmpty) ? null : image,
          isLocal: uid == myUserId,
          videoOn: false,
          connected: false,
        ));
      }
    }

    _syncParticipants();

    if (callStatus.value != "Connected" && activeParticipants.any((p) => !p.isLocal)) {
      _outgoingRingTimer?.cancel();
      _outgoingRingTimer = null;
      _stopSound();
      callStatus.value = "Connected";
      startCallTimer();
    }
  }

  void resetControlsTimer() {
    _controlsTimer?.cancel();
    if (showControls.value) {
      _controlsTimer = Timer(const Duration(seconds: 5), () {
        showControls.value = false;
      });
    }
  }

  void toggleControls() {
    showControls.value = !showControls.value;
    resetControlsTimer();
  }

  @visibleForTesting
  void debugInitData() => _initData();

  void _initData() {
    final safeArgs = args;
    groupId = safeArgs["groupId"]?.toString() ?? Socket_GroupCallService.instance.currentGroupId ?? "";
    groupName = safeArgs["groupName"]?.toString() ?? "Group Call";
    groupProfile = safeArgs["groupProfile"]?.toString();
    final dynamic rawIsVideo = safeArgs["isVideo"];
    isVideo = rawIsVideo == true || rawIsVideo?.toString().toLowerCase() == 'true';
    final dynamic rawTotalCount = safeArgs["memberCount"] ?? safeArgs["totalMemberCount"];
    totalMemberCount = rawTotalCount is int
        ? rawTotalCount
        : (int.tryParse(rawTotalCount?.toString() ?? '') ?? 0);
    callType = safeArgs["callType"]?.toString() ?? "outgoing";
    isEscalated = GroupCallService.isEscalatedCallData(safeArgs);
    linkToken = (safeArgs["linkToken"] ?? safeArgs["link_token"] ?? "").toString().trim();
    isCallLink = safeArgs["isCallLink"] == true ||
        safeArgs["is_call_link"] == true ||
        callType == "link" ||
        linkToken.isNotEmpty;
    _initialMuted = safeArgs["initialMuted"] == true;
    isAudioOn.value = !_initialMuted;
    isDirectGroupCall = callType == "direct";
    final rawDirectIds = safeArgs["participantIds"];
    if (rawDirectIds is List) {
      directParticipantIds = rawDirectIds
          .map((e) => e.toString())
          .where((id) => id.isNotEmpty)
          .toList();
    }
    callId = safeArgs["callId"]?.toString() ?? Socket_GroupCallService.instance.currentCallId;
    callerId = safeArgs["callerId"]?.toString();
    isVideoOn.value = isVideo;

    final String? seededCallerId = callerId;
    final callerName = safeArgs["callerName"]?.toString();
    final callerImage = (safeArgs["callerProfileImage"] ?? safeArgs["groupProfile"])?.toString();

    if (seededCallerId != null && seededCallerId.isNotEmpty) {
      _groupMemberIds.add(seededCallerId);
      Socket_GroupCallService.instance.participantMeta[seededCallerId] = {
        "name": callerName ?? appL10n.call_someone,
        "profileImage": callerImage ?? "",
        "isMuted": false,
      };
    }

    final membersArg = args["groupMembers"] ?? args["members"] ?? args["participants"];
    final List<GroupCallParticipant> seeded = [];

    if (membersArg is List) {
      for (final m in membersArg) {
        if (m is String && m.trim().isNotEmpty) {
          final uid = m.trim();
          _groupMemberIds.add(uid);
          final uName = appL10n.call_userWithId(uid);
          Socket_GroupCallService.instance.participantMeta.putIfAbsent(uid, () => {
            "name": uName,
            "profileImage": "",
            "isMuted": false,
          });
          seeded.add(GroupCallParticipant(
            userId: uid,
            name: uName,
            isLocal: false,
            videoOn: false,
            connected: false,
          ));
          continue;
        }
        if (m is! Map) continue;
        final uid = (m["userId"] ?? m["UserId"] ?? m["id"])?.toString();

        if (uid == null || uid.isEmpty) continue;
        _groupMemberIds.add(uid);
        final uName =
            (m["name"] ?? m["userName"] ?? appL10n.call_userWithId(uid.toString()))
                .toString();
        final uImg = (m["profileImage"] ?? m["image"] ?? "").toString();
        final uPhone = (m["phone"] ?? m["mobile"] ?? m["mobileNo"] ?? m["callerPhone"] ?? "").toString();

        Socket_GroupCallService.instance.participantMeta[uid] = {
          "name": uName,
          "profileImage": uImg,
          "isMuted": false,
          if (uPhone.isNotEmpty) "phone": uPhone,
        };

        seeded.add(GroupCallParticipant(
          userId: uid,
          name: uName,
          profileImage: uImg.isEmpty ? null : uImg,
          isLocal: false,
          videoOn: false,
          connected: false,
        ));
      }
    }

    allGroupMembers.assignAll(seeded);
    String myUserId = '';
    String myName = '';
    String? myImage;
    try {
      myUserId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
      myName = Global.storageServices.get(PrefConst.userName)?.toString() ?? '';
      myImage = Global.storageServices.get(PrefConst.profileImage)?.toString();
    } catch (_) {}
    if (myName.trim().isEmpty || myName == 'null') myName = appL10n.common_you;
    final String effectiveLocalId = myUserId.isNotEmpty && myUserId != 'null' ? myUserId : 'local';
    if (!activeParticipants.any((p) => p.isLocal || p.userId == effectiveLocalId)) {
      activeParticipants.add(GroupCallParticipant(
        userId: effectiveLocalId,
        name: myName,
        profileImage: (myImage == null || myImage.trim().isEmpty) ? null : myImage,
        isLocal: true,
        muted: _initialMuted,
        videoOn: isVideo,
        connected: true,
      ));
    }
    if (myUserId.isNotEmpty && myUserId != 'null' && !allGroupMembers.any((e) => e.userId == myUserId)) {
      allGroupMembers.add(GroupCallParticipant(
        userId: myUserId,
        name: myName,
        profileImage: (myImage == null || myImage.trim().isEmpty) ? null : myImage,
        isLocal: true,
        videoOn: isVideo,
        connected: true,
      ));
    }
    if (totalMemberCount <= 0) totalMemberCount = allGroupMembers.length;
    _refreshNotInCallList();
  }

  Future<void> switchCamera() async {
    if (!isVideo || !isVideoOn.value || isScreenSharing.value) return;
    try {
      final videoTrack = Socket_GroupCallService.instance.localStream?.getVideoTracks().firstOrNull;
      if (videoTrack != null) {
        await webrtc.Helper.switchCamera(videoTrack);
        isFrontCamera.value = !isFrontCamera.value;
      }
    } catch (e) {
      Utils().fluttertoast(appL10n.call_switchCameraFailed);
    }
  }

  Future<void> _setupLocalMedia({
    String? resolvedUserId,
    String? resolvedName,
    String? resolvedImage,
  }) async {
    await CallDataSettings.load();
    await localRenderer.initialize();
    final mediaConstraints = {
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': isVideo
          ? {
        'facingMode': isFrontCamera.value ? 'user' : 'environment',
        'width': {'ideal': CallDataSettings.groupVideoWidth},
        'height': {'ideal': CallDataSettings.groupVideoHeight},
        'frameRate': {'ideal': CallDataSettings.groupVideoMaxFps, 'max': CallDataSettings.groupVideoMaxFps},
      }
          : false,
    };

    webrtc.MediaStream stream;
    try {
      stream = await webrtc.navigator.mediaDevices.getUserMedia(mediaConstraints);
    } catch (e) {
      if (isVideo) {
        _log('video getUserMedia failed ($e), falling back to audio-only');
        isVideo = false;
        isVideoOn.value = false;
        stream = await webrtc.navigator.mediaDevices.getUserMedia({
          'audio': true,
          'video': false,
        });
      } else {
        rethrow;
      }
    }
    final bool shouldMute = _initialMuted || isOnHold.value || !isAudioOn.value;
    if (shouldMute) {
      for (final t in stream.getAudioTracks()) {
        t.enabled = false;
        try {
          webrtc.Helper.setMicrophoneMute(true, t);
        } catch (_) {}
      }
    }
    localRenderer.srcObject = stream;
    Socket_GroupCallService.instance.localStream = stream;
    Socket_GroupCallService.instance.activeVideoTrack = stream.getVideoTracks().firstOrNull;

    if (Platform.isAndroid) {
      ScreenShareForegroundService.startCallService(groupName: groupName).catchError((_) {});
    }

    String rawUid = (resolvedUserId ?? '').trim();
    if (rawUid.isEmpty) {
      try {
        rawUid = Global.storageServices.get(PrefConst.userId)?.toString().trim() ?? '';
      } catch (_) {}
    }
    final String myUserId = (rawUid.isNotEmpty && rawUid != 'null') ? rawUid : 'local';
    String myName = (resolvedName ?? '').trim();
    if (myName.isEmpty) {
      try {
        myName = Global.storageServices.get(PrefConst.userName)?.toString().trim() ?? '';
      } catch (_) {}
    }
    if (myName.isEmpty || myName == 'null') myName = appL10n.common_you;
    String? myImage = resolvedImage;
    if (myImage == null || myImage.isEmpty) {
      try {
        myImage = Global.storageServices.get(PrefConst.profileImage)?.toString();
      } catch (_) {}
    }

    final existingLocal = activeParticipants.firstWhereOrNull((p) => p.isLocal || p.userId == myUserId);
    if (existingLocal != null) {
      existingLocal.renderer = localRenderer;
      existingLocal.stream = stream;
      existingLocal.isVideoOn.value = isVideo;
      existingLocal.isMuted.value = shouldMute;
      activeParticipants.refresh();
      participantsUiTick.value++;
    } else {
      activeParticipants.insert(
        0,
        GroupCallParticipant(
          userId: myUserId,
          name: myName.toString(),
          profileImage: myImage,
          isLocal: true,
          muted: shouldMute,
          videoOn: isVideo,
          connected: true,
          renderer: localRenderer,
          stream: stream,
        ),
      );
    }

    if (!allGroupMembers.any((e) => e.userId == myUserId)) {
      allGroupMembers.add(GroupCallParticipant(
          userId: myUserId,
          name: myName.toString(),
          profileImage: myImage,
          isLocal: true,
          videoOn: isVideo,
          connected: true));
    }
    _refreshNotInCallList();

    unawaited(
      audioRouteController.startCall(isVideo: isVideo).catchError((e) {
        _log('Audio route start error: $e');
      }),
    );
  }

  bool _isTogglingScreenShare = false;

  Future<void> toggleScreenShare() async {
    if (_isTogglingScreenShare) return;
    _isTogglingScreenShare = true;
    try {
      await _toggleScreenShareImpl();
    } finally {
      _isTogglingScreenShare = false;
    }
  }

  Future<void> _toggleScreenShareImpl() async {
    final myUserId = Global.storageServices.get(PrefConst.userId).toString();

    if (!isConnected) {
      Utils().fluttertoast('Please wait until call connects to share screen');
      return;
    }

    if (isScreenSharing.value) {
      isScreenSharing.value = false;
      screenSharingUsers.remove(myUserId);
      Socket_GroupCallService.instance.emitStopScreenShare();

      screenStream?.getTracks().forEach((t) => t.stop());
      await screenStream?.dispose();
      screenStream = null;

      if (Platform.isAndroid) {
        await ScreenShareForegroundService.startCallService(groupName: groupName);
      }

      final cameraTrack = Socket_GroupCallService.instance.localStream?.getVideoTracks().firstOrNull;
      if (cameraTrack != null) {
        await Socket_GroupCallService.instance.replaceVideoTrack(cameraTrack);
        localRenderer.srcObject = Socket_GroupCallService.instance.localStream;
        if (!isVideoOn.value) cameraTrack.enabled = false;
      } else {
        await Socket_GroupCallService.instance.replaceVideoTrack(null);
        localRenderer.srcObject = null;
      }
      if (pinnedUserId.value == myUserId) pinnedUserId.value = null;
      _refreshAutoPip();
    } else {
      try {
        if (Platform.isAndroid) {
          final bool granted = await webrtc.Helper.requestCapturePermission();
          if (!granted) {
            Utils().fluttertoast('Screen share permission denied');
            return;
          }
          await ScreenShareForegroundService.startScreenShareService(groupName: groupName);
        }

        final constraints = webrtc.WebRTC.platformIsIOS
            ? { 'video': {'deviceId': 'broadcast'} }
            : { 'video': true, 'audio': false };

        screenStream = await webrtc.navigator.mediaDevices.getDisplayMedia(constraints);
        if (screenStream == null || screenStream!.getVideoTracks().isEmpty) {
          throw Exception("No stream");
        }

        webrtc.RTCVideoRenderer? iosProbe;
        if (webrtc.WebRTC.platformIsIOS) {
          iosProbe = webrtc.RTCVideoRenderer();
          await iosProbe.initialize();
          bool gotFrames = false;
          try {
            iosProbe.srcObject = screenStream;
            final deadline = DateTime.now().add(const Duration(seconds: 24));
            while (DateTime.now().isBefore(deadline)) {
              if (isClosed || _ending) break;
              if (iosProbe.value.width > 0 && iosProbe.value.height > 0) {
                gotFrames = true;
                _log("iOS group broadcast started size=${iosProbe.value.width.toInt()}x${iosProbe.value.height.toInt()}");
                break;
              }
              await Future.delayed(const Duration(milliseconds: 200));
            }
          } catch (_) {}
          if (!gotFrames) {
            try {
              iosProbe.srcObject = null;
              await iosProbe.dispose();
            } catch (_) {}
            throw Exception("iOS screen broadcast did not start");
          }
        }

        final screenTrack = screenStream!.getVideoTracks().first;
        isScreenSharing.value = true;
        screenSharingUsers.add(myUserId);
        pinnedUserId.value = myUserId;
        Socket_GroupCallService.instance.emitStartScreenShare();

        bool screenTrackEnded = false;
        screenTrack.onEnded = () {
          screenTrackEnded = true;
          if (isScreenSharing.value) toggleScreenShare();
        };
        if (Platform.isIOS) {
          Timer.periodic(const Duration(seconds: 1), (t) {
            if (!isScreenSharing.value || isClosed || _ending) {
              t.cancel();
              return;
            }
            final tracks = screenStream?.getVideoTracks() ?? const [];
            if (screenTrackEnded || tracks.isEmpty) {
              t.cancel();
              if (isScreenSharing.value) toggleScreenShare();
            }
          });
        }
        await Socket_GroupCallService.instance.replaceVideoTrack(
          screenTrack,
          isScreenShare: true,
          fallbackStream: screenStream,
        );
        localRenderer.srcObject = screenStream;
        if (iosProbe != null) {
          try {
            iosProbe.srcObject = null;
            await iosProbe.dispose();
          } catch (_) {}
        }
      } catch (e) {
        screenStream?.getTracks().forEach((track) => track.stop());
        await screenStream?.dispose();
        screenStream = null;
        isScreenSharing.value = false;
        screenSharingUsers.remove(myUserId);
        if (Platform.isAndroid) {
          await ScreenShareForegroundService.startCallService(groupName: groupName);
        }
      }
    }
  }

  Future<void> toggleSpeaker([BuildContext? context]) async {
    if (context != null &&
        (audioRouteController.isBluetoothConnected.value ||
            audioRouteController.isHeadsetConnected.value)) {
      await showAudioRoutePicker(context);
      return;
    }
    final CallAudioRoute current = audioRouteController.currentRoute.value;
    final CallAudioRoute next = current == CallAudioRoute.speaker
        ? CallAudioRoute.earpiece
        : CallAudioRoute.speaker;
    await audioRouteController.selectRoute(next);
    _updateProximitySensor();
  }

  Future<void> showAudioRoutePicker(BuildContext context) async {
    if (!context.mounted) return;
    await audioRouteController.checkDevices();
    if (!context.mounted) return;

    final CallAudioRoute? selected = await showAudioRouteSheet(context, audioRouteController);
    if (selected != null) {
      await audioRouteController.selectRoute(selected);
    }
  }

  void openParticipantsSheet() {
    onSheetOpened();
    _refreshNotInCallList();
    GroupParticipantsSheet.show(this).whenComplete(onSheetClosed);
  }

  bool get hasPersistentGroupChat =>
      !isEscalated &&
      !isDirectGroupCall &&
      !isCallLink &&
      (int.tryParse(groupId) ?? 0) > 0;

  void openMoreSheet() {
    onSheetOpened();
    GroupCallMoreSheet.show(
      isScreenSharing: isScreenSharing,
      onShareScreen: () {
        Get.back();
        toggleScreenShare();
      },
      onSendMessage: hasPersistentGroupChat
          ? () {
              Get.back();
              _openGroupChat();
            }
          : null,
      onAddParticipants: () {
        Get.back();
        openParticipantsSheet();
      },
      isOnHold: isOnHold,
      onToggleHold: toggleHold,
      isHandRaised: isHandRaised,
      onToggleHandRaise: toggleHandRaise,
      isHost: isHost,
      onMuteAll: muteAllParticipants,
      onSendReaction: sendReaction,
    ).then((_) => onSheetClosed());
  }

  void _openGroupChat() {
    onSheetOpened();
    try {
      Get.toNamed(Routes.groupChatScreen, arguments: {
        "groupId": groupId,
        "groupName": groupName,
        "groupProfile": groupProfile,
        "fromCall": true
      })?.then((_) => onSheetClosed());
    } catch (_) {
      onSheetClosed();
    }
  }

  void notifyParticipant(
    GroupCallParticipant participant, {
    VoidCallback? onFailure,
  }) {
    final svc = Socket_GroupCallService.instance;
    if (callId == null || callId!.isEmpty) {
      onFailure?.call();
      Utils().fluttertoast(appL10n.call_notReady);
      return;
    }
    try {
      svc.socket?.emitWithAck(
        "group_call_notify",
        {
          "callId": int.tryParse(callId!) ?? callId,
          "groupId": int.tryParse(groupId) ?? groupId,
          "userId": participant.userId,
        },
        ack: (res) {
          if (res is Map && res["success"] == false) {
            onFailure?.call();
            Utils().fluttertoast(res["message"]?.toString() ?? appL10n.call_notifyFailed);
          } else {
            Utils().fluttertoast(appL10n.call_notifySent);
            _refreshNotInCallList();
          }
        },
      );
    } catch (e) {
      onFailure?.call();
      _log("Notified-error: ${participant.name}");
    }
  }

  void _refreshNotInCallList() {
    final svc = Socket_GroupCallService.instance;
    final myUserId = Global.storageServices.get(PrefConst.userId)?.toString();
    if (myUserId != null && myUserId.isNotEmpty) _groupMemberIds.add(myUserId);

    svc.participantMeta.forEach((uid, meta) {
      if (svc.participantStatus[uid] == 'ringing' ||
          svc.participantStatus[uid] == 'invited') {
        _groupMemberIds.add(uid);
        if (!allGroupMembers.any((e) => e.userId == uid)) {
          allGroupMembers.add(GroupCallParticipant(
            userId: uid,
            name: meta['name']?.toString() ?? svc.getParticipantName(uid),
            profileImage: meta['profileImage']?.toString(),
            isLocal: false,
            videoOn: false,
            connected: false,
          ));
        }
      }
      final m = allGroupMembers.firstWhereOrNull((e) => e.userId == uid);
      if (m == null) return;
      final name = meta['name']?.toString();
      final image = meta['profileImage']?.toString();
      if (name != null && name.isNotEmpty) m.name = name;
      if (image != null && image.isNotEmpty) m.profileImage = image;
    });

    _mergeMemberDataIntoGroupMembers();

    final inCallIds = <String>{...svc.connectedRemoteIds};
    if (myUserId != null && myUserId.isNotEmpty) inCallIds.add(myUserId);

    final inCallList = <GroupCallParticipant>[];
    final seenIn = <String>{};

    for (final uid in inCallIds) {
      if (!seenIn.add(uid)) continue;
      final obj = activeParticipants.firstWhereOrNull((e) => e.userId == uid) ??
          allGroupMembers.firstWhereOrNull((e) => e.userId == uid) ??
          (GroupCallParticipant(
            userId: uid,
            name: svc.getParticipantName(uid),
            profileImage: svc.getParticipantProfileImage(uid),
            isLocal: uid == myUserId,
            videoOn: svc.remoteCameraStates[uid] ?? false,
            connected: true,
          )..isMuted.value = svc.getParticipantMuted(uid));
      inCallList.add(obj);
    }
    inCallList.sort((a, b) {
      if (a.isLocal != b.isLocal) return a.isLocal ? -1 : 1;
      return (a.name ?? '').compareTo(b.name ?? '');
    });

    allGroupMembers.removeWhere((m) => !m.isLocal && !_groupMemberIds.contains(m.userId));

    final notIn = <GroupCallParticipant>[];
    final seenOut = <String>{};
    for (final m in allGroupMembers) {
      final isIn = inCallIds.contains(m.userId);
      m.isConnected.value = isIn;
      if (isIn || m.userId == myUserId) continue;
      if (!seenOut.add(m.userId)) continue;
      notIn.add(m);
    }
    notIn.sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));

    sheetInCallParticipants.assignAll(inCallList);
    notInCallParticipants.assignAll(notIn);
    participantsUiTick.value++;
  }

  void _onParticipantJoined(String userId) {
    final svc = Socket_GroupCallService.instance;
    _groupMemberIds.add(userId);
    if (!allGroupMembers.any((e) => e.userId == userId)) {
      allGroupMembers.add(GroupCallParticipant(
        userId: userId,
        name: svc.getParticipantName(userId),
        profileImage: svc.getParticipantProfileImage(userId),
        isLocal: false,
        videoOn: false,
        connected: true,
      ));
    }
    if (callStatus.value != "Connected") {
      _stopSound();
      callStatus.value = "Connected";
      startCallTimer();
    }
    _syncParticipants();
  }

  void _onParticipantLeft(String userId) {
    screenSharingUsers.remove(userId);
    if (pinnedUserId.value == userId) pinnedUserId.value = null;
    _syncParticipants();
  }

  void _onParticipantRejected(String userId, String? userName, String? userProfile) {
    _refreshNotInCallList();
  }

  void _onParticipantMuteChanged(String userId, bool isMuted) {
    final p = activeParticipants.firstWhereOrNull((e) => e.userId == userId);
    if (p != null) {
      p.isMuted.value = isMuted;
      activeParticipants.refresh();
      participantsUiTick.value++;
    } else {
      _syncParticipants();
    }
  }

  void _onRemoteCallEnded() {
    if (isExitingRoute || _ending) return;
    isExitingRoute = true;
    _clearTimers();
    _stopSound();
    CallSessionState.reset();
    unawaited(audioRouteController.stopCall());
    if (Get.currentRoute == Routes.groupCallingScreen) {
      Get.offAllNamed(Routes.Home_Screen);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<GroupCallingController>()) {
        Get.delete<GroupCallingController>(force: true);
      }
    });
  }

  /// Syncs UI participants and safely binds WebRTC Stream track objects.
  void _syncParticipants() {
    final svc = Socket_GroupCallService.instance;
    final local = activeParticipants.firstWhereOrNull((p) => p.isLocal);
    final remoteList = <GroupCallParticipant>[];
    final seen = <String>{};

    final remoteIds = svc.connectedRemoteIds;

    for (final userId in remoteIds) {
      if (userId.isEmpty) continue;
      if (!seen.add(userId)) continue;

      final renderer = svc.remoteRenderers[userId];
      final existing = activeParticipants.firstWhereOrNull((p) => p.userId == userId);

      final name = svc.getParticipantName(userId);
      final image = svc.getParticipantProfileImage(userId);
      final muted = svc.getParticipantMuted(userId);

      // Determine camera state safely (default to track existence if unknown)
      final hasVideoTrack = renderer?.srcObject?.getVideoTracks().isNotEmpty == true;
      final remoteCamState = svc.remoteCameraStates[userId] ?? hasVideoTrack;

      if (existing != null && !existing.isLocal) {
        existing.name = name;
        existing.profileImage = image;

        // FIXED: Cache renderer and ensure srcObject stream is bound
        if (renderer != null) {
          existing.renderer = renderer;
          existing.stream = renderer.srcObject;
        }

        existing.isMuted.value = muted;
        existing.isVideoOn.value = remoteCamState;
        existing.isConnected.value = true;
        existing.isOnHold.value = svc.remoteHeldUsers.contains(userId);

        remoteList.add(existing);
      } else {
        remoteList.add(
          GroupCallParticipant(
            userId: userId,
            name: name,
            profileImage: image,
            isLocal: false,
            videoOn: remoteCamState,
            connected: true,
            onHold: svc.remoteHeldUsers.contains(userId),
            renderer: renderer,
            stream: renderer?.srcObject,
          )..isMuted.value = muted,
        );
      }
    }

    activeParticipants
      ..clear()
      ..addAll([
        if (local != null) local,
        ...remoteList,
      ])
      ..refresh();

    _refreshNotInCallList();

    if (remoteList.isNotEmpty && callStatus.value != "Connected") {
      _stopSound();
      callStatus.value = "Connected";
      startCallTimer();
    }
    _checkAloneTimer();
  }

  void toggleMic() {
    if (isOnHold.value && !isAudioOn.value) {
      _manualHold = false;
      _waitingCallHold = false;
      _nativeCallHold = false;
      _audioFocusHold = false;
      _applyHoldState(false, forceUnmuteMic: true);
      return;
    }
    final bool nextAudioOn = !isAudioOn.value;
    setMutedFromSystem(!nextAudioOn);
    final String sid = CallSessionState.sessionId ?? '';
    if (sid.isNotEmpty) {
      unawaited(CallPlatform.instance.syncCallKitMute(sid, !nextAudioOn).catchError((_) {}));
    }
  }

  Future<void> toggleCamera() async {
    if (isScreenSharing.value) return;

    if (!isVideo) {
      if (!isConnected) {
        Utils().fluttertoast("You can switch to video after the call is answered.");
        return;
      }
      final activeVideoCount = activeParticipants.where((p) => p.isVideoOn.value).length;
      if (activeVideoCount >= maxAllowedVideos) {
        Utils().fluttertoast(appL10n.call_cameraUnavailable);
        return;
      }
      final bool camAllowed = await CallPermissionFlow().cameraDuringCall();
      if (!camAllowed) return;
      // Upgrade from Audio to Video call
      try {
        final videoStream = await webrtc.navigator.mediaDevices.getUserMedia({
          'audio': false,
          'video': {
            'facingMode': isFrontCamera.value ? 'user' : 'environment',
            'width': {'ideal': 640},
            'height': {'ideal': 480},
          },
        });
        final newTrack = videoStream.getVideoTracks().firstOrNull;
        if (newTrack == null) return;
        isVideo = true;
        isVideoOn.value = true;
        Socket_GroupCallService.instance.localStream?.addTrack(newTrack);
        await Socket_GroupCallService.instance.replaceVideoTrack(newTrack);
        localRenderer.srcObject = Socket_GroupCallService.instance.localStream;
        await audioRouteController.updateCallType(isVideo: true);
        activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isVideoOn.value = true;
        Socket_GroupCallService.instance.emitCameraChange(isVideoOn: true);
        Socket_GroupCallService.instance.socket?.emit("group_call_media_change", {
          "callId": int.tryParse(callId ?? '') ?? callId,
          "groupId": int.tryParse(groupId) ?? groupId,
          "isVideo": true,
        });
        _refreshAutoPip();
        participantsUiTick.value++;
      } catch (e) {
        _log('Error upgrading to video track: $e');
      }
      return;
    }

    // Normal Video Toggle
    if (!isVideoOn.value) {
      final activeVideoCount = activeParticipants.where((p) => p.isVideoOn.value).length;
      if (activeVideoCount >= maxAllowedVideos) {
        Utils().fluttertoast(appL10n.call_cameraUnavailable);
        return;
      }
    }

    isVideoOn.value = !isVideoOn.value;
    Socket_GroupCallService.instance.localStream?.getVideoTracks().forEach((t) => t.enabled = isVideoOn.value);
    activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isVideoOn.value = isVideoOn.value;
    Socket_GroupCallService.instance.emitCameraChange(isVideoOn: isVideoOn.value);

    _syncParticipants();
    participantsUiTick.value++;
  }

  Future<void> _releaseLocalMedia() async {
    try {
      localRenderer.srcObject = null;
      if (screenStream != null) {
        for (final t in List.of(screenStream!.getTracks())) {
          try {
            t.enabled = false;
            await t.stop();
          } catch (_) {}
        }
        try {
          await screenStream!.dispose();
        } catch (_) {}
        screenStream = null;
      }
      isScreenSharing.value = false;
    } catch (_) {}
  }

  Future<void> endCall({String type = 'user', bool navigateBack = true}) async {
    if (_ending) return;
    _ending = true;
    isExitingRoute = true;
    final int totalDuration = callDurationSeconds.value;
    InAppGroupCallOverlayService.instance.hideOverlay();
    _updateProximitySensor(forceDisable: true);
    _clearTimers();
    _stopSound();
    await audioRouteController.stopCall();

    await _releaseLocalMedia();

    final String myId =
        (Global.storageServices.get(PrefConst.userId) ?? '').toString();
    final bool hasOtherActiveParticipants =
        activeParticipants.where((p) => p.userId != myId).isNotEmpty;

    if (isCallLink) {
      Socket_GroupCallService.instance.leaveCallLink();
    } else if (!isEscalated && callType == "outgoing" && !hasOtherActiveParticipants) {
      Socket_GroupCallService.instance.endGroupCall(callId: callId, groupId: groupId);
    } else if ((isEscalated || isDirectGroupCall) && callerId == myId && !hasOtherActiveParticipants) {
      Socket_GroupCallService.instance.endGroupCall(callId: callId, groupId: groupId);
    } else {
      Socket_GroupCallService.instance.leaveGroupCall(callId: callId, groupId: groupId);
    }

    if (Platform.isAndroid) {
      try {
        await ScreenShareForegroundService.stop();
      } catch (_) {}
    }
    await CallPlatform.instance.stopCallService().catchError((_) {});

    final String sid = CallSessionState.sessionId ?? '';
    if (sid.isNotEmpty) {
      CallPlatform.instance.clearCallKitAudioHandover(sid, callId: callId ?? '');
      await CallPlatform.instance
          .dismissCallKit(sid)
          .catchError((_) {});
    }
    if (callId != null && callId!.isNotEmpty) {
      await CallPlatform.instance
          .dismissCallKit(callId!)
          .catchError((_) {});
    }

    CallSessionState.reset();
    ScreenShareForegroundService.lastCallArgs = null;
    isMinimized.value = false;
    callStatus.value = "Ended";

    if (totalDuration > 0) {
      Utils().fluttertoast(
        '${groupName.isNotEmpty ? groupName : "Group"} call ended ($formattedDuration)',
      );
    }

    if (navigateBack) {
      if (Get.currentRoute == Routes.groupCallingScreen) {
        Get.offAllNamed(Routes.Home_Screen);
      } else if (Get.context != null && Navigator.canPop(Get.context!)) {
        Get.back();
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<GroupCallingController>()) {
          Get.delete<GroupCallingController>(force: true);
        }
      });
    } else {
      if (Get.isRegistered<GroupCallingController>()) {
        await Get.delete<GroupCallingController>(force: true);
      }
    }
  }

  Timer? _aloneCallTimer;
  Timer? _outgoingRingTimer;

  void _startOutgoingRingTimer() {
    _outgoingRingTimer?.cancel();
    _outgoingRingTimer = Timer(kCallRingTimeout, () {
      if (isClosed || _ending) return;
      final hasRemote = activeParticipants.any((p) => !p.isLocal);
      if (!hasRemote && callStatus.value != "Connected") {
        _log("Outgoing group call ring timeout (no answer), ending call");
        Utils().fluttertoast(appL10n.call_ended);
        unawaited(endCall(type: 'no_answer'));
      }
    });
  }

  void _checkAloneTimer() {
    final remoteConnected = activeParticipants.where((p) => !p.isLocal && p.isConnected.value).length;
    if (callStatus.value == "Connected" && remoteConnected == 0) {
      if (_aloneCallTimer == null) {
        _log("Only 1 participant remaining, starting 60s alone auto-end timer");
        _aloneCallTimer = Timer(const Duration(seconds: 60), () {
          _log("Alone timer expired (60s), ending call");
          Utils().fluttertoast(appL10n.call_ended);
          endCall();
        });
      }
    } else {
      _aloneCallTimer?.cancel();
      _aloneCallTimer = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (isVideoOn.value) {
        Socket_GroupCallService.instance.localStream?.getVideoTracks().forEach((t) => t.enabled = true);
      }
    } else if (state == AppLifecycleState.paused) {
      if (isVideoOn.value) {
        Socket_GroupCallService.instance.localStream?.getVideoTracks().forEach((t) => t.enabled = true);
      }
    }
  }

  void _refreshAutoPip() {
    CallPip.setAuto(
      CallPip.shouldAutoPip(
        video: isVideo || isVideoOn.value,
        connected: isConnected,
        minimized: isMinimized.value,
        screenSharing: isScreenSharing.value,
      ),
    );
  }

  void startCallTimer() {
    if (callTimer != null) return;
    callTimer = Timer.periodic(const Duration(seconds: 1), (_) => callDurationSeconds.value++);
    _refreshAutoPip();
  }

  void _clearTimers() {
    callTimer?.cancel();
    callTimer = null;
    _statsTimer?.cancel();
    _statsTimer = null;
    _endProbe?.stop();
    _endProbe = null;
    callDurationSeconds.value = 0;
    _waitingTimer?.cancel();
    _waitingTimer = null;
    _manualHold = false;
    _waitingCallHold = false;
    _nativeCallHold = false;
    _audioFocusHold = false;
    isOnHold.value = false;
    unawaited(CallPlatform.instance.stopNativeInterruptionMonitor());
    _controlsTimer?.cancel();
    _aloneCallTimer?.cancel();
    _aloneCallTimer = null;
    _outgoingRingTimer?.cancel();
    _outgoingRingTimer = null;
    CallPip.setAuto(false);
  }

  String get formattedDuration {
    final m = (callDurationSeconds.value ~/ 60).toString().padLeft(2, '0');
    final s = (callDurationSeconds.value % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  void _playSound() {
    try {
      CallPlatform.instance.resetSoundState();
      CallPlatform.instance.playDialTone(CallPlatform.instance.dialToneAsset);
    } catch (_) {}
  }

  void _stopSound() {
    try {
      CallPlatform.instance.stopRingtone();
    } catch (_) {}
  }

  Future<void> getGroupMembersData(String groupId) async {
    if (isCallLink || int.tryParse(groupId.trim()) == null) {
      return;
    }
    try {
      memberDataLoading.value = true;
      var result = await GroupRepo.getMemberData(groupId);
      if (result.status == true) {
        memberData.value = result.memberData ?? [];
        _mergeMemberDataIntoGroupMembers();
        _refreshNotInCallList();
      }
    } catch (_) {
    } finally {
      memberDataLoading.value = false;
    }
  }

  void _mergeMemberDataIntoGroupMembers() {
    final myUserId = Global.storageServices.get(PrefConst.userId)?.toString();
    for (final m in memberData) {
      final uid = (m.userId ?? m.id)?.toString();
      if (uid == null || uid.isEmpty) continue;

      final name = (m.name ?? appL10n.call_userWithId(uid)).toString();
      final image = m.profileImage?.toString();

      final meta = Socket_GroupCallService.instance.participantMeta[uid] ?? {};
      meta['name'] = meta['name'] ?? name;
      if (image != null && image.isNotEmpty) {
        meta['profileImage'] = meta['profileImage'] ?? image;
      }
      Socket_GroupCallService.instance.participantMeta[uid] = meta;

      final idx = allGroupMembers.indexWhere((e) => e.userId == uid);
      if (idx >= 0) {
        if (allGroupMembers[idx].name!.isEmpty ||
            allGroupMembers[idx].name!.startsWith('User ') ||
            allGroupMembers[idx].name == appL10n.call_userWithId(uid)) {
          allGroupMembers[idx].name = name;
        }
        if ((allGroupMembers[idx].profileImage == null || allGroupMembers[idx].profileImage!.isEmpty) && image != null) {
          allGroupMembers[idx].profileImage = image;
        }
      } else {
        allGroupMembers.add(GroupCallParticipant(
            userId: uid,
            name: name,
            profileImage: image,
            isLocal: uid == myUserId,
            videoOn: false,
            connected: false));
      }
    }
    allGroupMembers.refresh();
  }

  void togglePinUser(String userId) {
    if (pinnedUserId.value == userId) {
      pinnedUserId.value = null;
    } else {
      pinnedUserId.value = userId;
    }
  }

  bool isUserScreenSharing(dynamic userId) {
    final uid = userId?.toString() ?? '';
    return uid.isNotEmpty && screenSharingUsers.contains(uid);
  }

  void openFullScreenShare(dynamic userId) {
    final uid = userId?.toString() ?? '';
    if (uid.isNotEmpty) {
      fullScreenShareUserId.value = uid;
    }
  }

  void closeFullScreenShare() {
    fullScreenShareUserId.value = null;
  }

  void setMutedFromSystem(bool muted) {
    final bool shouldBeOn = !muted;
    if (shouldBeOn && isOnHold.value) {
      _manualHold = false;
      _waitingCallHold = false;
      _nativeCallHold = false;
      _audioFocusHold = false;
      _applyHoldState(false, forceUnmuteMic: true);
      return;
    }
    if (isAudioOn.value == shouldBeOn) return;
    isAudioOn.value = shouldBeOn;
    final tracks = Socket_GroupCallService.instance.localStream?.getAudioTracks() ?? const [];
    for (final t in tracks) {
      t.enabled = shouldBeOn;
      try {
        webrtc.Helper.setMicrophoneMute(muted, t);
      } catch (_) {}
    }
    activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isMuted.value = muted;
    activeParticipants.refresh();
    Socket_GroupCallService.instance.emitMute(isMuted: muted);
  }

  void setOnHoldFromSystem(bool held) {
    _manualHold = held;
    if (!held) {
      _waitingCallHold = false;
      _nativeCallHold = false;
      _audioFocusHold = false;
    }
    _reconcileHoldState();
  }

  void setNativeInterruptionHold(bool held) {
    if (_nativeCallHold == held) return;
    _nativeCallHold = held;
    _reconcileHoldState();
  }

  void setAudioFocusHold(bool held) {
    if (_audioFocusHold == held) return;
    _audioFocusHold = held;
    _reconcileHoldState();
  }

  void _setWaitingCallHold(bool held) {
    if (_waitingCallHold == held) return;
    _waitingCallHold = held;
    _reconcileHoldState();
  }

  void _reconcileHoldState() {
    final bool held =
        _manualHold || _waitingCallHold || _nativeCallHold || _audioFocusHold;
    _applyHoldState(held);
  }

  void _applyHoldState(bool held, {bool forceUnmuteMic = false}) {
    if (isOnHold.value == held) return;
    isOnHold.value = held;
    activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isOnHold.value = held;
    if (held) {
      _wasMutedBeforeHold = !isAudioOn.value;
      _videoOnBeforeHold = isVideoOn.value;
      if (isAudioOn.value) setMutedFromSystem(true);
      if (isVideoOn.value) {
        isVideoOn.value = false;
        Socket_GroupCallService.instance.localStream
            ?.getVideoTracks()
            .forEach((t) => t.enabled = false);
        activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isVideoOn.value = false;
        Socket_GroupCallService.instance.emitCameraChange(isVideoOn: false);
      }
      Socket_GroupCallService.instance.setRemoteAudioEnabled(false);
      Socket_GroupCallService.instance.emitHold(isOnHold: true);
      callStatus.value = "On Hold";
    } else {
      if (forceUnmuteMic || !_wasMutedBeforeHold) {
        isAudioOn.value = true;
        final tracks = Socket_GroupCallService.instance.localStream?.getAudioTracks() ?? const [];
        for (final t in tracks) {
          t.enabled = true;
          try {
            webrtc.Helper.setMicrophoneMute(false, t);
          } catch (_) {}
        }
        activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isMuted.value = false;
        activeParticipants.refresh();
        Socket_GroupCallService.instance.emitMute(isMuted: false);
      }
      if (_videoOnBeforeHold && isVideo) {
        isVideoOn.value = true;
        Socket_GroupCallService.instance.localStream
            ?.getVideoTracks()
            .forEach((t) => t.enabled = true);
        activeParticipants.firstWhereOrNull((p) => p.isLocal)?.isVideoOn.value = true;
        Socket_GroupCallService.instance.emitCameraChange(isVideoOn: true);
      }
      Socket_GroupCallService.instance.setRemoteAudioEnabled(true);
      Socket_GroupCallService.instance.emitHold(isOnHold: false);
      callStatus.value = isConnected ? "Connected" : "Calling...";
    }
    final String sid = CallSessionState.sessionId ?? '';
    if (sid.isNotEmpty) {
      unawaited(CallPlatform.instance.syncCallKitMute(sid, !isAudioOn.value).catchError((_) {}));
    }
  }

  Future<void> toggleHold() async {
    final bool nextHeld = !isOnHold.value;
    if (!nextHeld) {
      _manualHold = false;
      _waitingCallHold = false;
      _nativeCallHold = false;
      _audioFocusHold = false;
    } else {
      _manualHold = true;
    }
    _reconcileHoldState();
  }

  void onRemoteEndHint({String? sessionId, String? callId}) {
    if (_ending) return;
    final w = waitingCall.value;
    if (w != null && callId != null && (w['callId'] ?? w['call_id'])?.toString() == callId && callId != this.callId) {
      waitingCall.value = null;
      _waitingTimer?.cancel();
      _setWaitingCallHold(false);
      return;
    }
    if (callId != null && this.callId != null && callId == this.callId) {
      unawaited(endCall(type: 'remote_hint'));
    }
  }

  void showWaitingCall(Map<String, dynamic> data) {
    final cid = (data['callId'] ?? data['call_id'] ?? '').toString();
    if (cid.isNotEmpty && (cid == callId || (waitingCall.value?['callId'] ?? waitingCall.value?['call_id'])?.toString() == cid)) {
      return;
    }
    final callerUid = (data['callerId'] ?? data['caller_id'] ?? '').toString();
    if (cid.isNotEmpty && callerUid.isNotEmpty) {
      SignallingService.instance.socket?.emit("CallingStatus", <String, dynamic>{
        "callId": cid,
        "remoteUserId": int.tryParse(callerUid) ?? callerUid,
        "callingStatus": "busy",
      });
    }
    waitingCall.value = Map<String, dynamic>.from(data);
    try {
      CallPlatform.instance.playTone(kCallBusyToneAsset);
    } catch (_) {}
    _waitingTimer?.cancel();
    _waitingTimer = Timer(kCallRingTimeout, () {
      final w = waitingCall.value;
      if (w != null && (w['callId'] ?? w['call_id'] ?? '').toString() == cid) {
        waitingCall.value = null;
        _setWaitingCallHold(false);
      }
    });
  }

  void declineWaitingCall() {
    final w = waitingCall.value;
    waitingCall.value = null;
    _waitingTimer?.cancel();
    _setWaitingCallHold(false);
    if (w == null) return;
    final cid = (w['callId'] ?? w['call_id'] ?? '').toString();
    final gid = (w['groupId'] ?? w['group_id'] ?? '').toString();
    final sid = (w['sessionId'] ?? w['session_id'] ?? cid).toString();
    if (gid.isNotEmpty && gid != '0' && cid.isNotEmpty) {
      unawaited(Socket_GroupCallService.instance.rejectGroupCall(cid, gid));
    } else if (cid.isNotEmpty) {
      SignallingService.instance.socket?.emit('rejectCall', {
        'callId': cid,
        'callerId': (w['callerId'] ?? w['caller_id'] ?? '').toString(),
        'reason': 'busy',
      });
    }
    if (sid.isNotEmpty) {
      unawaited(CallPlatform.instance.dismissCallKit(sid).catchError((_) {}));
    }
  }

  Future<void> acceptWaitingCall() async {
    final w = waitingCall.value;
    waitingCall.value = null;
    if (w == null) return;
    await endCall(type: 'switch_waiting', navigateBack: false);
    if (w['isGroup'] == true ||
        ((w['groupId'] ?? '').toString().isNotEmpty &&
            (w['groupId'] ?? '').toString() != '0')) {
      Get.offNamed(
        Routes.groupCallingScreen,
        arguments: {
          "groupId": (w['groupId'] ?? '').toString(),
          "groupName": (w['groupName'] ?? 'Group Call').toString(),
          "callerId": (w['callerId'] ?? '').toString(),
          "callerName": (w['callerName'] ?? 'Someone').toString(),
          "isVideo": w['isVideo'] == true || w['isVideo'] == 'true',
          "callId": (w['callId'] ?? '').toString(),
          "callType": "incoming",
        },
      );
    } else {
      final String cid = (w['callId'] ?? w['call_id'] ?? '').toString();
      final String sid = (w['sessionId'] ?? w['session_id'] ?? '').toString();
      Get.offNamed(
        Routes.callScreen,
        arguments: incomingCallArgs(
          callerId: (w['callerId'] ?? w['caller_id'] ?? '').toString(),
          callerName: (w['callerName'] ?? w['caller_name'] ?? 'Someone').toString(),
          profileImage: (w['callerProfileImage'] ?? w['callerImage'] ?? '').toString(),
          isVideo: w['isVideo'] == true || w['isVideo'] == 'true',
          callId: cid,
          sessionId: sid,
          fromCallKit: true,
        ),
      );
    }
  }

  void sendReaction(String emoji) {
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    final myName = Global.storageServices.get(PrefConst.userName)?.toString() ?? 'You';
    Socket_GroupCallService.instance.emitReaction(emoji);
    final entry = {
      'id': '${myId}_${DateTime.now().millisecondsSinceEpoch}',
      'userId': myId,
      'name': myName,
      'emoji': emoji,
    };
    activeReactions.add(entry);
    Future.delayed(const Duration(seconds: 3), () {
      activeReactions.removeWhere((r) => r['id'] == entry['id']);
    });
  }

  void toggleHandRaise() {
    isHandRaised.value = !isHandRaised.value;
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    activeParticipants.firstWhereOrNull((p) => p.isLocal)?.handRaised.value =
        isHandRaised.value;
    activeParticipants.refresh();
    Socket_GroupCallService.instance.emitHandRaise(isHandRaised.value);
    if (myId.isEmpty) return;
  }

  void muteAllParticipants() {
    if (!isHost) return;
    Socket_GroupCallService.instance.emitMuteAll();
    Utils().fluttertoast('Muted all participants');
  }

  void _startStatsAndHealthLoop() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (isClosed || _ending) return;
      final stats = await Socket_GroupCallService.instance.collectPeerStats();
      String loudestUid = '';
      double loudestLevel = 0.02; // ~ -34 dBFS threshold for active speech
      double worstRtt = 0.0;
      double worstLoss = 0.0;
      String? worstLossUid;
      int highRttPeers = 0;

      stats.forEach((uid, metrics) {
        final double level = (metrics['audioLevel'] as num?)?.toDouble() ?? 0.0;
        final double loss = (metrics['lossPct'] as num?)?.toDouble() ?? 0.0;
        final double rtt = (metrics['rttMs'] as num?)?.toDouble() ?? 0.0;
        final p = activeParticipants.firstWhereOrNull((e) => e.userId == uid);
        final bool muted = p?.isMuted.value ?? false;
        final bool speaking = !muted && level > loudestLevel;
        if (p != null) {
          p.isSpeaking.value = speaking;
        }
        if (speaking && level >= loudestLevel) {
          loudestLevel = level;
          loudestUid = uid;
        }
        if (loss > worstLoss) {
          worstLoss = loss;
          worstLossUid = uid;
        }
        if (rtt > 500) highRttPeers++;
        if (rtt > worstRtt) worstRtt = rtt;
      });
      activeSpeakerId.value = loudestUid;
      if (_quality.add(CallQualitySample(
        rttMs: worstRtt > 0 ? worstRtt : null,
        lossPercent: worstLoss > 0 ? worstLoss : null,
      ))) {
        isPoorConnection.value = _quality.isPoor;
      }
      if (isPoorConnection.value) {
        if (highRttPeers >= 2 || (worstLoss <= 10 && highRttPeers >= 1 && stats.length > 1)) {
          poorConnectionMessage.value = 'Your internet connection is poor';
        } else if (worstLoss > 10 && worstLossUid != null) {
          final p = activeParticipants.firstWhereOrNull((e) => e.userId == worstLossUid);
          final pName = (p?.name ?? '').trim();
          poorConnectionMessage.value = pName.isNotEmpty
              ? "$pName's connection is poor"
              : "Participant's connection is poor";
        } else {
          poorConnectionMessage.value = 'Your internet connection is poor';
        }
      } else {
        poorConnectionMessage.value = '';
      }

      // Start end-probe automatically if link looks down / socket disconnected
      final sock = Socket_GroupCallService.instance.socket;
      if ((sock == null || !sock.connected) &&
          callId != null &&
          callId!.isNotEmpty) {
        _endProbe ??= CallEndProbe(
          check: () async {
            final state = await CallRepo.fetchCallServerState(callId!);
            return isServerCallOver(state, linkDown: true);
          },
          onEnded: () => _onRemoteCallEnded(),
        );
        _endProbe?.start();
      } else {
        _endProbe?.stop();
      }
    });
  }

  @override
  void onClose() {
    isMinimized.value = false;
    InAppGroupCallOverlayService.instance.hideOverlay();
    _routeWorker?.dispose();
    _routeWorker = null;

    _updateProximitySensor(forceDisable: true);
    _clearTimers();
    _stopSound();

    unawaited(audioRouteController.stopCall());
    if (Get.isRegistered<CallAudioRouteController>(tag: _audioRouteTag)) {
      Get.delete<CallAudioRouteController>(tag: _audioRouteTag);
    }

    unawaited(_releaseLocalMedia());
    unawaited(Socket_GroupCallService.instance.cleanupCallMedia());

    if (Platform.isAndroid) {
      try {
        ScreenShareForegroundService.stop();
      } catch (_) {}
    }
    unawaited(CallPlatform.instance.stopCallService().catchError((_) {}));
    unawaited(CallPlatform.instance.stopNativeInterruptionMonitor());

    final svc = Socket_GroupCallService.instance;
    svc.onParticipantsUpdated = null;
    svc.onParticipantJoined = null;
    svc.onParticipantLeft = null;
    svc.onCallEnded = null;
    svc.onParticipantRejected = null;
    svc.onParticipantMuteChanged = null;
    svc.onScreenShareStarted = null;
    svc.onScreenShareStopped = null;
    svc.onParticipantCameraChanged = null;
    svc.onParticipantsRosterUpdated = null;
    svc.onReactionReceived = null;
    svc.onHandRaiseChanged = null;
    svc.onHostMutedAll = null;
    svc.onCallWaitingReceived = null;

    try {
      localRenderer.dispose();
    } catch (_) {}
    WakelockPlus.disable();
    CallSessionState.reset();
    WidgetsBinding.instance.removeObserver(this);
    CallPip.setAuto(false);
    super.onClose();
  }
}
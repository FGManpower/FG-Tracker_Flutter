import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:fgtracker/app/Core/constant/urls.dart' show Urls;
import 'package:fgtracker/app/Core/global/launchedFromCall.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Services/CallStateTracker.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import 'package:fgtracker/app/modules/call/Controller/call_privacy_helper.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/calling_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_data_settings.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/turn_credentials.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart';
import 'package:get/get.dart';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/logoutuser.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/l10n/l10n.dart';

class Socket_GroupCallService {
  Socket_GroupCallService._();
  static final instance = Socket_GroupCallService._();

  Socket? socket;
  String? _selfUserId;
  String? _lastAuthToken;
  String? currentCallId;
  String? currentGroupId;
  String? currentLinkToken;
  final Set<String> _handledIncomingCallIds = <String>{};
  bool _networkHookRegistered = false;

  void _ensureNetworkMonitor() {
    if (_networkHookRegistered) return;
    _networkHookRegistered = true;
    socket?.onReconnect((_) {
      if (_isDisposed || currentCallId == null || _peers.isEmpty) return;
      _log('Socket reconnected after network change — checking group ICE restart');
      for (final entry in _peers.entries) {
        final rid = entry.key;
        final pc = entry.value;
        if (pc.connectionState == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          continue;
        }
        if (_shouldCreateOfferTo(rid) ||
            pc.signalingState == RTCSignalingState.RTCSignalingStateStable) {
          unawaited(() async {
            try {
              final rawOffer = await pc.createOffer({'iceRestart': true});
              final offer = RTCSessionDescription(
                optimizeOpusSdp(rawOffer.sdp ?? ''),
                rawOffer.type,
              );
              await pc.setLocalDescription(offer);
              socket?.emit("group_call_offer", {
                "callId": int.tryParse(currentCallId!) ?? currentCallId,
                "targetUserId": rid,
                "description": {"type": offer.type, "sdp": offer.sdp},
              });
            } catch (e) {
              _log('Reconnect ICE restart failed $rid: $e');
            }
          }());
        }
      }
    });
  }

  MediaStream? localStream;

  MediaStreamTrack? activeVideoTrack;

  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, RTCVideoRenderer> remoteRenderers = {};
  final Map<String, List<RTCIceCandidate>> _pendingIce = {};
  final Set<String> remoteUsers = {};
  final Map<String, bool> remoteCameraStates = {};
  final Map<String, Map<String, dynamic>> participantMeta = {};

  final Set<String> _pendingOfferUserIds = <String>{};
  final Map<String, String> participantStatus = {};
  final Map<String, Timer> _peerDisconnectWatchdogs = {};
  int totalParticipants = 0;

  Function()? onParticipantsUpdated;
  Function()? onCallEnded;
  Function(String userId)? onParticipantJoined;
  Function(String userId)? onParticipantLeft;
  Function(String userId, String? userName, String? userProfile)?
  onParticipantRejected;
  Function(String userId, bool isMuted)? onParticipantMuteChanged;
  Function(String userId, bool isVideoOn)? onParticipantCameraChanged;
  Function(Map<String, dynamic> data)? onIncomingCallReceived;

  Function(String userId)? onScreenShareStarted;
  Function(String userId)? onScreenShareStopped;
  Function(MediaStreamTrack audioTrack)? onRemoteAudioTrackReceived;

  Function(List<Map<String, dynamic>> participants, int total)?
  onParticipantsRosterUpdated;

  Function(Map<String, dynamic> data)? onGroupCallActiveStatus;
  Function(Map<String, dynamic> data)? onReactionReceived;
  Function(Map<String, dynamic> data)? onHandRaiseChanged;
  Function(String mutedBy)? onHostMutedAll;
  Function(Map<String, dynamic> data)? onCallWaitingReceived;

  final Map<String, bool> remoteHandRaised = {};
  final Set<String> remoteHeldUsers = <String>{};
  final StreamController<Map<String, dynamic>> _activeStatusController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get activeStatusStream =>
      _activeStatusController.stream;
  final StreamController<Map<String, dynamic>> _scheduledCallController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get scheduledCallStream =>
      _scheduledCallController.stream;

  bool _listenersBound = false;
  bool _isDisposed = false;

  String? get selfUserId => _selfUserId;

  Future<Map<String, dynamic>> _buildRtcConfig() async {
    try {
      final iceServers = await TurnCredentialService.instance.iceServers();
      final relayOnly = await CallPrivacyHelper.isRelayOnly();
      if (iceServers.isNotEmpty) {
        return {
          'iceServers': iceServers,
          'iceTransportPolicy': relayOnly ? 'relay' : 'all',
          'sdpSemantics': 'unified-plan',
        };
      }
    } catch (_) {}
    final relayOnly = await CallPrivacyHelper.isRelayOnly().catchError((_) => false);
    return {
      'iceServers': [
        {
          'urls': ['stun:stun.l.google.com:19302']
        },
        {
          'urls': Urls.rtcUrl,
          'username': Urls.rtcUserName,
          'credential': Urls.rtcCredential,
        }
      ],
      'iceTransportPolicy': relayOnly ? 'relay' : 'all',
      'sdpSemantics': 'unified-plan',
    };
  }

  void _log(String message) => log('[GroupCallService] $message');

  void _saveParticipantMeta(
      String userId, {
        String? name,
        String? profileImage,
        bool? isMuted,
        String? phone,
      }) {
    final existing = participantMeta[userId] ?? <String, dynamic>{};
    if (name != null && name.trim().isNotEmpty) {
      existing['name'] = name.trim();
    }
    if (profileImage != null) {
      existing['profileImage'] = profileImage;
    }
    if (isMuted != null) {
      existing['isMuted'] = isMuted;
    }
    if (phone != null && phone.trim().isNotEmpty) {
      existing['phone'] = phone.trim();
    }
    participantMeta[userId] = existing;

    _log(
      "PARTICIPANT META SAVED => "
          "userId=$userId | "
          "meta=${participantMeta[userId]}",
    );
  }

  Set<String> get connectedRemoteIds {
    final ids = <String>{};
    ids.addAll(remoteUsers);
    ids.addAll(_peers.keys);
    ids.addAll(remoteRenderers.keys);
    // roster in-call
    participantStatus.forEach((id, status) {
      if (id != _selfUserId && _isInCallStatus(id, status)) {
        ids.add(id);
      }
    });
    return ids;
  }
  String getParticipantName(String userId) {
    final rawName = participantMeta[userId]?['name']?.toString();
    final phone = participantMeta[userId]?['phone']?.toString() ?? '';
    final fallback = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : appL10n.call_userWithId(userId);
    return ContactNameResolver.instance.resolve(
      phone: phone,
      dbName: fallback,
    );
  }

  String? getParticipantProfileImage(String userId) {
    return participantMeta[userId]?['profileImage']?.toString();
  }

  bool getParticipantMuted(String userId) {
    return participantMeta[userId]?['isMuted'] == true;
  }

  String getParticipantStatus(String userId) {
    return participantStatus[userId] ?? '';
  }

  bool _isInCallStatus(String userId, String status) {
    final s = status.toLowerCase().trim();
    final isMatch = s.isEmpty ||
        s == 'accepted' ||
        s == 'accept' ||
        s == 'joined' ||
        s == 'connected' ||
        s == 'in_call' ||
        s == 'in-call' ||
        s == 'active' ||
        s == 'on_call';
    return isMatch;
  }

  void init(String userId, {String? tokenOverride}) {
    String jwtToken = tokenOverride?.trim() ?? '';
    if (jwtToken.isEmpty) {
      try {
        jwtToken = Global.storageServices
                .get(PrefConst.STORAGE_USER_TOKEN_KEY)
                ?.toString()
                .trim() ??
            '';
      } catch (_) {}
    }

    if (socket != null &&
        socket!.connected &&
        _selfUserId == userId &&
        (jwtToken.isEmpty || _lastAuthToken == jwtToken)) {
      _log('Already initialized and connected for $userId');
      return;
    }

    if (socket != null) {
      socket?.disconnect();
      socket?.dispose();
      socket = null;
    }

    _selfUserId = userId;
    _lastAuthToken = jwtToken;
    _isDisposed = false;

    _log('Initializing socket for $userId at ${ConstRes.socketUrl}/groupCall');

    socket = io(
      "${ConstRes.socketUrl}/groupCall",
      OptionBuilder()
          .setTransports(['websocket'])
          .setQuery({'userId': userId, if (jwtToken.isNotEmpty) 'token': jwtToken})
          .setAuth({if (jwtToken.isNotEmpty) 'token': jwtToken, 'userId': userId})
          .setExtraHeaders({
            if (jwtToken.isNotEmpty) 'Authorization': 'Bearer $jwtToken',
          })
          .enableForceNew()
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(999)
          .setReconnectionDelay(1000)
          .setTimeout(20000)
          .build(),
    );

    socket?.onConnect((_) {
      _log('Connected to /groupCall Namespace');
      _listenersBound = false;
      _bindSocketListeners();
      // Rejoin active group call room after socket reconnect so signaling continues.
      if (!_isDisposed && currentCallId != null && currentCallId!.isNotEmpty) {
        final cid = int.tryParse(currentCallId!) ?? currentCallId;
        final gid = (currentGroupId != null && currentGroupId!.isNotEmpty)
            ? (int.tryParse(currentGroupId!) ?? currentGroupId)
            : null;
        _log('Rejoining group call room after reconnect callId=$cid groupId=$gid');
        socket?.emit("join_group_call", {
          "callId": cid,
          if (gid != null) "groupId": gid,
        });
      }
    });

    socket?.onDisconnect((reason) {
      _log('Socket Disconnected: $reason');
      _listenersBound = false;
    });

    socket?.onAny((event, dynamic data) {
      // _log('GroupSocketAllEvent: $event | Data: $data');
    });
  }

  Future<bool> _ensureConnected({int timeoutSeconds = 10}) async {
    if (socket != null && socket!.connected) return true;

    String? prefToken;
    if (_selfUserId == null || _selfUserId!.isEmpty) {
      try {
        final storedId = Global.storageServices.get(PrefConst.userId)?.toString();
        if (storedId != null && storedId.isNotEmpty) {
          _selfUserId = storedId;
        }
      } catch (_) {}
    }
    if (_selfUserId == null || _selfUserId!.isEmpty) {
      try {
        final pref = await SharedPreferences.getInstance();
        final storedId = pref.getString(PrefConst.userId);
        if (storedId != null && storedId.isNotEmpty) {
          _selfUserId = storedId;
        }
        prefToken = pref.getString(PrefConst.STORAGE_USER_TOKEN_KEY);
      } catch (_) {}
    } else {
      try {
        final t = Global.storageServices.get(PrefConst.STORAGE_USER_TOKEN_KEY)?.toString() ?? '';
        if (t.isEmpty) {
          final pref = await SharedPreferences.getInstance();
          prefToken = pref.getString(PrefConst.STORAGE_USER_TOKEN_KEY);
        }
      } catch (_) {}
    }

    if (_selfUserId != null && _selfUserId!.isNotEmpty) {
      if (socket == null) {
        init(_selfUserId!, tokenOverride: prefToken);
      } else if (!socket!.connected) {
        socket!.connect();
      }
    }

    _log(' Waiting for Socket connection (App Cold Start)...');
    int waitedMs = 0;
    const intervalMs = 200;
    final maxWaitMs = timeoutSeconds * 1000;

    while (waitedMs < maxWaitMs) {
      if (socket != null && socket!.connected) {
        _log('Socket connected successfully after ${waitedMs}ms');
        return true;
      }
      await Future.delayed(const Duration(milliseconds: intervalMs));
      waitedMs += intervalMs;
    }

    _log('Socket connection timed out after $timeoutSeconds seconds');
    return socket != null && socket!.connected;
  }

  void _bindSocketListeners() {
    if (_listenersBound) return;
    _listenersBound = true;

    final events = [
      "group_call_started",
      "incoming_group_call",
      "group_call_participant_joined",
      "group_call_participant_left",
      "group_call_participant_rejected",
      "group_call_participant_ringing",
      "group_call_participant_mute",
      "group_call_participant_hold",
      "group_call_camera_changed",
      "group_call_offer",
      "group_call_answer",
      "group_call_ice",
      "group_call_ended",
      "end_group_call",
      "groupCallEnded",
      "group_call_screen_share_started",
      "group_call_screen_share_stopped",
      "group_call_participants_update",
      "group_call_active_status",
      "group_call_reaction",
      "group_call_hand_raise",
      "group_call_mute_all",
      "scheduled_call_created",
      "scheduled_call_cancelled",
      "scheduled_call_started",
      "scheduled_call_reminder",
      "force_logout",
    ];
    for (final e in events) {
      socket?.off(e);
    }

    for (final ev in const [
      'scheduled_call_created',
      'scheduled_call_cancelled',
      'scheduled_call_started',
      'scheduled_call_reminder',
    ]) {
      socket?.on(ev, (raw) {
        if (raw is Map) {
          _scheduledCallController.add({
            ...Map<String, dynamic>.from(raw),
            '_event': ev,
          });
        }
      });
    }

    socket?.on("force_logout", (data) {
      _log("force_logout received on groupCall socket: $data");
      LogoutUser().handleForceLogout();
    });

    socket?.on("group_call_started", handleIncomingGroupCallData);
    socket?.on("incoming_group_call", handleIncomingGroupCallData);

    socket?.on("group_call_participant_joined", (raw) {
      if (raw == null) return;
      final data = Map<String, dynamic>.from(raw);
      final joinedUserId = data['userId']?.toString();
      if (joinedUserId == null || joinedUserId == _selfUserId) return;

      final name = (data['name'] ?? data['userName'] ?? '').toString();
      final profileImage =
      (data['profileImage'] ?? data['userProfileImage'] ?? '').toString();

      _saveParticipantMeta(
        joinedUserId,
        name: name.isEmpty ? null : name,
        profileImage: profileImage,
        isMuted: data['isMuted'] == true,
      );
      if (data.containsKey('isVideoOn')) {
        remoteCameraStates[joinedUserId] = data['isVideoOn'] == true;
      }
      if (data['isOnHold'] == true) {
        remoteHeldUsers.add(joinedUserId);
      } else {
        remoteHeldUsers.remove(joinedUserId);
      }

      participantStatus[joinedUserId] = 'accepted';
      _addRemoteUser(joinedUserId);

      if (localStream != null) {
        if (_shouldCreateOfferTo(joinedUserId) && !_peers.containsKey(joinedUserId)) {
          _createOfferTo(joinedUserId).catchError((e) {
            _log('joined offer error $joinedUserId: $e');
          });
        }
      } else {
        _pendingOfferUserIds.add(joinedUserId);
      }

      onParticipantJoined?.call(joinedUserId);
      onParticipantsUpdated?.call();
    });

    socket?.on("group_call_participant_rejected", (raw) {
      _log("group_call_participant_rejected: $raw");
      if (raw == null) return;

      final data = Map<String, dynamic>.from(raw);
      final userId = data['userId']?.toString();
      if (userId == null || userId.isEmpty) return;

      final userName = (data['userName'] ?? data['name'])?.toString();
      final userProfile =
      (data['userProfile'] ?? data['profileImage'])?.toString();

      _saveParticipantMeta(
        userId,
        name: userName,
        profileImage: userProfile,
      );

      onParticipantRejected?.call(userId, userName, userProfile);
    });

    socket?.on("group_call_participant_ringing", (raw) {
      _log("group_call_participant_ringing: $raw");
      if (raw == null) return;
      final data = Map<String, dynamic>.from(raw);
      final targetUid = data['userId']?.toString();
      if (targetUid == null) return;
      participantStatus[targetUid] = 'ringing';
      onParticipantsUpdated?.call();
    });

    socket?.on("group_call_participant_mute", (raw) {
      _log("group_call_participant_mute: $raw");
      if (raw == null) return;

      final data = Map<String, dynamic>.from(raw);
      final userId = data['userId']?.toString();
      if (userId == null) return;

      final isMuted = data['isMuted'] == true ||
          data['muted'] == true ||
          data['is_muted'] == true;

      _saveParticipantMeta(userId, isMuted: isMuted);
      onParticipantMuteChanged?.call(userId, isMuted);
      onParticipantsUpdated?.call();
    });

    socket?.on("group_call_participant_hold", (raw) {
      _log("group_call_participant_hold: $raw");
      if (raw == null) return;
      final data = Map<String, dynamic>.from(raw);
      final userId = data['userId']?.toString();
      if (userId == null) return;
      final isOnHold = data['isOnHold'] == true || data['held'] == true;
      if (isOnHold) {
        remoteHeldUsers.add(userId);
      } else {
        remoteHeldUsers.remove(userId);
      }
      _saveParticipantMeta(userId, isMuted: isOnHold ? true : null);
      if (isOnHold) {
        onParticipantMuteChanged?.call(userId, true);
      }
      onParticipantsUpdated?.call();
    });

    socket?.on("group_call_camera_changed", (raw) {
      _log("📹 group_call_camera_changed: $raw");

      if (raw is! Map) return;

      final data = Map<String, dynamic>.from(raw);
      final userId = data['userId']?.toString();

      if (userId == null || userId.isEmpty || userId == _selfUserId) return;

      final isVideoOn = data['isVideoOn'] == true;


      remoteCameraStates[userId] = isVideoOn;
      onParticipantCameraChanged?.call(userId, isVideoOn);
      onParticipantsUpdated?.call(); // add this
    });

    socket?.on("group_call_participant_left", (raw) async {
      final leftUserId = raw is Map ? raw['userId']?.toString() : null;
      if (leftUserId != null) {
        participantStatus[leftUserId] = 'left';
        _pendingOfferUserIds.remove(leftUserId);
        await _removeRemotePeer(leftUserId);
      }
    });

    bool isForCurrentCall(dynamic raw) {
      if (raw is! Map) return true;
      final String incomingCid =
          (raw['callId'] ?? raw['call_id'] ?? '').toString().trim();
      final String activeCid = (currentCallId ?? '').trim();
      if (incomingCid.isEmpty ||
          incomingCid == 'null' ||
          activeCid.isEmpty ||
          activeCid == 'null') {
        return true;
      }
      return incomingCid == activeCid;
    }

    socket?.on("group_call_ended", (raw) async {
      _log(" group_call_ended: $raw");
      if (!isForCurrentCall(raw)) {
        _log("Ignored stale group_call_ended for another callId");
        return;
      }
      if (Get.currentRoute == Routes.groupIncomingCallScreen) {
        CallStateTracker.isIncomingCallScreenOpen = false;
        Get.back();
      }
      onCallEnded?.call();
      await endCallLocalCleanup(navigate: true);
      CallSessionState.reset();
    });

    socket?.on("group_call_screen_share_started", (raw) {
      _log("🖥️ group_call_screen_share_started: $raw");
      if (raw == null) return;
      final data = Map<String, dynamic>.from(raw);
      final userId = data['userId']?.toString();
      if (userId == null || userId == _selfUserId) return;
      remoteCameraStates[userId] = true;
      onScreenShareStarted?.call(userId);
      onParticipantsUpdated?.call();
    });

    socket?.on("group_call_screen_share_stopped", (raw) {
      _log("🖥️ group_call_screen_share_stopped: $raw");
      if (raw == null) return;
      final data = Map<String, dynamic>.from(raw);
      final userId = data['userId']?.toString();
      if (userId == null || userId == _selfUserId) return;
      onScreenShareStopped?.call(userId);
      onParticipantsUpdated?.call();
    });

    socket?.on("group_call_offer", (data) async {
      _log(" group_call_offer");
      try {
        await _handleOffer(Map<String, dynamic>.from(data));
      } catch (e) {
        _log("offer error: $e");
      }
    });

    socket?.on("group_call_answer", (data) async {
      _log(" group_call_answer");
      try {
        await _handleAnswer(Map<String, dynamic>.from(data));
      } catch (e) {
        _log("answer error: $e");
      }
    });

    socket?.on("group_call_ice", (data) async {
      _log("❄ group_call_ice");
      try {
        await _handleRemoteIce(Map<String, dynamic>.from(data));
      } catch (e) {
        _log("ice error: $e");
      }
    });

    socket?.on("group_call_participants_update", (raw) async {
      await _handleParticipantsUpdate(raw);
    });

    socket?.on("end_group_call", (raw) async {
      if (!isForCurrentCall(raw)) {
        _log("Ignored stale end_group_call for another callId");
        return;
      }
      if (Get.currentRoute == Routes.groupIncomingCallScreen) {
        CallStateTracker.isIncomingCallScreenOpen = false;
        Get.back();
      }
      onCallEnded?.call();
      await endCallLocalCleanup(navigate: true);
      CallSessionState.reset();
    });

    socket?.on("groupCallEnded", (raw) async {
      if (!isForCurrentCall(raw)) {
        _log("Ignored stale groupCallEnded for another callId");
        return;
      }
      if (Get.currentRoute == Routes.groupIncomingCallScreen) {
        CallStateTracker.isIncomingCallScreenOpen = false;
        Get.back();
      }
      onCallEnded?.call();
      await endCallLocalCleanup(navigate: true);
      CallSessionState.reset();
    });

    socket?.on("group_call_active_status", (raw) {
      if (raw is Map) {
        final map = Map<String, dynamic>.from(raw);
        _activeStatusController.add(map);
        onGroupCallActiveStatus?.call(map);
      }
    });

    socket?.on("group_call_reaction", (raw) {
      if (raw is Map) {
        onReactionReceived?.call(Map<String, dynamic>.from(raw));
      }
    });

    socket?.on("group_call_hand_raise", (raw) {
      if (raw is Map) {
        final data = Map<String, dynamic>.from(raw);
        final uid = data['userId']?.toString();
        if (uid != null && uid.isNotEmpty) {
          remoteHandRaised[uid] = data['isRaised'] == true;
        }
        onHandRaiseChanged?.call(data);
        onParticipantsUpdated?.call();
      }
    });

    socket?.on("group_call_mute_all", (raw) {
      if (raw is Map) {
        final data = Map<String, dynamic>.from(raw);
        final mutedBy = data['mutedBy']?.toString() ?? '';
        final List mutedIds = (data['mutedUserIds'] as List?) ?? [];
        for (final id in mutedIds) {
          _saveParticipantMeta(id.toString(), isMuted: true);
        }
        if (mutedBy != _selfUserId) {
          onHostMutedAll?.call(mutedBy);
        }
        onParticipantsUpdated?.call();
      }
    });
  }

  Future<void> _handleParticipantsUpdate(dynamic raw) async {
    if (raw == null) return;

    try {
      final data = Map<String, dynamic>.from(raw);
      _log("group_call_participants_update: $data");

      final callId = data['callId']?.toString();
      final groupId = data['groupId']?.toString();

      if (currentCallId != null &&
          callId != null &&
          callId.isNotEmpty &&
          callId != currentCallId) {
        _log("Ignoring participants_update for other callId=$callId");
        return;
      }

      if (callId != null && callId.isNotEmpty) {
        currentCallId = callId;
      }
      if (groupId != null && groupId.isNotEmpty) {
        currentGroupId = groupId;
      }

      totalParticipants =
          int.tryParse(data['totalParticipants']?.toString() ?? '') ??
              totalParticipants;

      final list = (data['participants'] as List?) ?? [];
      final parsed = <Map<String, dynamic>>[];
      final acceptedIds = <String>{};
      final allIds = <String>{};

      for (final item in list) {
        if (item is! Map) continue;
        final p = Map<String, dynamic>.from(item);

        final uid = p['userId']?.toString();
        if (uid == null || uid.isEmpty) continue;

        final status = (p['status'] ?? 'accepted').toString().toLowerCase();
        final name = (p['name'] ?? p['userName'] ?? '').toString();
        final profileImage =
        (p['profileImage'] ?? p['userProfileImage'] ?? '').toString();
        final isMuted =
            p['isMuted'] == true || p['muted'] == true || p['is_muted'] == true;

        allIds.add(uid);
        participantStatus[uid] = status;

        _saveParticipantMeta(
          uid,
          name: name.isEmpty ? null : name,
          profileImage: profileImage,
          isMuted: isMuted,
        );
        if (p.containsKey('isVideoOn')) {
          remoteCameraStates[uid] = p['isVideoOn'] == true;
        }
        if (p['isOnHold'] == true) {
          remoteHeldUsers.add(uid);
        } else {
          remoteHeldUsers.remove(uid);
        }

        parsed.add({
          'userId': uid,
          'status': status,
          'name': name,
          'profileImage': profileImage,
          'isMuted': isMuted,
        });

        if (_isInCallStatus(uid, status)) {
          if (uid != _selfUserId) {
            acceptedIds.add(uid);
          }
        }
      }

      // Sync invited / ringing participants so all users in the call see
      // real-time "Ringing..." status for newly invited members.
      final invitedList = (data['invitedParticipants'] as List?) ?? [];
      final activeRingingIds = <String>{};
      for (final item in invitedList) {
        if (item is! Map) continue;
        final p = Map<String, dynamic>.from(item);
        final uid = p['userId']?.toString();
        if (uid == null || uid.isEmpty || acceptedIds.contains(uid)) continue;
        activeRingingIds.add(uid);
        participantStatus[uid] = 'ringing';
        _saveParticipantMeta(
          uid,
          name: (p['name'] ?? '').toString().isEmpty ? null : p['name'].toString(),
          profileImage: (p['profileImage'] ?? '').toString().isEmpty
              ? null
              : p['profileImage'].toString(),
        );
      }
      participantStatus.removeWhere((uid, st) =>
          (st == 'ringing' || st == 'invited') &&
          !activeRingingIds.contains(uid) &&
          !acceptedIds.contains(uid));

      final staleStatus =
      participantStatus.keys.where((id) => !allIds.contains(id)).toList();
      for (final id in staleStatus) {
        participantStatus.remove(id);
      }

      final toRemove = remoteUsers
          .where((id) => !acceptedIds.contains(id))
          .toList(growable: false);

      for (final id in toRemove) {
        _log("Roster: removing peer $id (left or not accepted)");
        _pendingOfferUserIds.remove(id);
        await _removeRemotePeer(id);
      }

      for (final id in acceptedIds) {
        final isNew = !remoteUsers.contains(id) && !_peers.containsKey(id);
        if (isNew) {
          _log("Roster: new accepted participant $id");
          _addRemoteUser(id);
          onParticipantJoined?.call(id);

          if (localStream != null) {
            if (_shouldCreateOfferTo(id)) {
              try {
                await _createOfferTo(id);
              } catch (e) {
                _log("Roster offer error to $id: $e");
              }
            }
          } else {
            _pendingOfferUserIds.add(id);
            _log("Queued offer for $id (waiting localStream)");
          }
        }
      }

      onParticipantsRosterUpdated?.call(parsed, totalParticipants);
      onParticipantsUpdated?.call();
    } catch (e, st) {
      _log("group_call_participants_update error: $e\n$st");
    }
  }

  bool _shouldCreateOfferTo(String remoteUserId) {
    final me = _selfUserId ?? '';
    if (me.isEmpty) return true;
    final a = int.tryParse(me);
    final b = int.tryParse(remoteUserId);
    if (a != null && b != null) return a < b;
    return me.compareTo(remoteUserId) < 0;
  }

  Future<void> onLocalStreamReady() async {
    _log("onLocalStreamReady localStream=${localStream != null}");
    if (localStream == null) return;

    // CRITICAL: peers created while waiting for getUserMedia have NO local tracks
    for (final entry in _peers.entries.toList()) {
      try {
        await _ensureLocalTracksOnPeer(entry.key, entry.value);
      } catch (e) {
        _log("ensureLocalTracks ${entry.key}: $e");
      }
    }

    final pending = _pendingOfferUserIds.toList();
    _pendingOfferUserIds.clear();

    for (final id in pending) {
      if (id == _selfUserId) continue;
      if (_shouldCreateOfferTo(id)) {
        try {
          if (!_peers.containsKey(id)) {
            await _createOfferTo(id);
          } else {
            await _renegotiateIfNeeded(id);
          }
        } catch (e) {
          _log("flush offer $id: $e");
        }
      } else {
        // We are answerer: tracks were just added; remote may need our offer only if no remote desc yet
        _log("pending $id: waiting for their offer (glare-safe)");
      }
    }

    onParticipantsUpdated?.call();
  }

  Future<void> _ensureLocalTracksOnPeer(
      String remoteId,
      RTCPeerConnection pc,
      ) async {
    if (localStream == null) return;

    final senders = await pc.getSenders();
    final hasAudio = senders.any((s) => s.track?.kind == 'audio');
    final hasVideo = senders.any((s) => s.track?.kind == 'video');

    if (!hasAudio) {
      for (final track in localStream!.getAudioTracks()) {
        await pc.addTrack(track, localStream!);
      }
    }

    final videoTrack =
        activeVideoTrack ?? localStream!.getVideoTracks().firstOrNull;
    if (videoTrack != null) {
      if (hasVideo) {
        final vs = senders.firstWhereOrNull((s) => s.track?.kind == 'video');
        if (vs != null) {
          await vs.replaceTrack(videoTrack);
        }
      } else {
        await pc.addTrack(videoTrack, localStream!);
      }
    }

    // If we added new tracks, renegotiate (only lower userId creates offer)
    if ((!hasAudio || !hasVideo) && _shouldCreateOfferTo(remoteId)) {
      await _renegotiateIfNeeded(remoteId);
    }
  }

  static String optimizeOpusSdp(String sdp, {int? maxAvgBitrate}) {
    final int effectiveBitrate = maxAvgBitrate ?? CallDataSettings.groupAudioBitrate;
    if (sdp.isEmpty || !sdp.contains('m=audio')) return sdp;
    final String sep = sdp.contains('\r\n') ? '\r\n' : '\n';
    final List<String> lines = sdp.split(sep);
    String? opusPt;
    for (final line in lines) {
      final m = RegExp(r'^a=rtpmap:(\d+)\s+opus/48000', caseSensitive: false).firstMatch(line);
      if (m != null) {
        opusPt = m.group(1);
        break;
      }
    }
    if (opusPt == null) return sdp;
    final fmtpPrefix = 'a=fmtp:$opusPt ';
    bool updated = false;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].startsWith(fmtpPrefix)) {
        var params = lines[i].substring(fmtpPrefix.length).trim();
        if (!params.contains('usedtx=')) params = '$params;usedtx=1';
        if (!params.contains('useinbandfec=')) params = '$params;useinbandfec=1';
        if (!params.contains('maxaveragebitrate=')) {
          params = '$params;maxaveragebitrate=$effectiveBitrate';
        }
        lines[i] = '$fmtpPrefix$params';
        updated = true;
        break;
      }
    }
    if (!updated) {
      final rtpmapIdx = lines.indexWhere((l) => l.startsWith('a=rtpmap:$opusPt '));
      if (rtpmapIdx >= 0) {
        lines.insert(
          rtpmapIdx + 1,
          'a=fmtp:$opusPt minptime=20;useinbandfec=1;usedtx=1;maxaveragebitrate=$effectiveBitrate',
        );
      }
    }
    return lines.join(sep);
  }

  Future<void> _tunePeerVideoSender(RTCPeerConnection pc, {bool isScreenShare = false}) async {
    try {
      final int peerCount = _peers.length;
      final int targetBitrate = isScreenShare
          ? 700000
          : CallDataSettings.groupVideoMaxBitrate(peerCount);
      final int targetFps = isScreenShare ? 15 : CallDataSettings.groupVideoMaxFps;
      final senders = await pc.getSenders();
      for (final s in senders) {
        if (s.track?.kind != 'video') continue;
        final params = s.parameters;
        params.degradationPreference = isScreenShare
            ? RTCDegradationPreference.MAINTAIN_RESOLUTION
            : RTCDegradationPreference.MAINTAIN_FRAMERATE;
        final encs = params.encodings;
        if (encs != null && encs.isNotEmpty) {
          for (final enc in encs) {
            enc.active = true;
            enc.maxBitrate = targetBitrate;
            enc.maxFramerate = targetFps;
          }
          await s.setParameters(params);
        }
      }
    } catch (_) {}
  }

  Future<void> _renegotiateIfNeeded(String remoteId) async {
    final pc = _peers[remoteId];
    if (pc == null || currentCallId == null) return;

    final state = pc.signalingState;
    if (state == RTCSignalingState.RTCSignalingStateHaveLocalOffer ||
        state == RTCSignalingState.RTCSignalingStateHaveRemoteOffer) {
      _log("deferring renegotiate $remoteId (state=$state), retrying in 600ms");
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        if (!_isDisposed && _peers[remoteId] == pc && currentCallId != null) {
          if (pc.signalingState == RTCSignalingState.RTCSignalingStateStable) {
            unawaited(_renegotiateIfNeeded(remoteId));
          }
        }
      });
      return;
    }

    final rawOffer = await pc.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': true,
    });
    final offer = RTCSessionDescription(
      optimizeOpusSdp(rawOffer.sdp ?? ''),
      rawOffer.type,
    );
    await pc.setLocalDescription(offer);

    socket?.emit("group_call_offer", {
      "callId": int.tryParse(currentCallId!) ?? currentCallId,
      "targetUserId": remoteId,
      "description": {"type": offer.type, "sdp": offer.sdp},
    });
  }

  Future<void> startGroupCall({
    required String groupId,
    required bool isVideo,
    required String callerName,
    required String callerProfileImage,
    required Function(bool success, String? callId, String? message) onResponse,
  }) async {
    _log('emit start_group_call group=$groupId');
    currentGroupId = groupId;

    bool connected = await _ensureConnected(timeoutSeconds: 8);
    if (!connected) {
      onResponse(false, null, appL10n.call_connectionTimeout);
      return;
    }

    if (_selfUserId != null) {
      _saveParticipantMeta(
        _selfUserId!,
        name: callerName,
        profileImage: callerProfileImage,
        isMuted: false,
      );
    }

    socket?.emitWithAck(
      "start_group_call",
      {
        "groupId": int.tryParse(groupId) ?? groupId,
        "isVideo": isVideo,
        "callerName": callerName,
        "callerProfileImage": callerProfileImage,
        "name": callerName,
        "profileImage": callerProfileImage,
      },
      ack: (response) {
        _log('start_group_call ACK: $response');
        if (response is Map && response['success'] == true) {
          currentCallId = response['callId']?.toString();
          onResponse(true, currentCallId, null);
        } else if (response is Map) {
          onResponse(false, null, response['message']?.toString());
        } else {
          onResponse(false, null, appL10n.call_unexpectedResponse);
        }
      },
    );
  }

  Future<void> joinGroupCall(
      String callId,
      String groupId,
      Function(bool success) onComplete,
      ) async {
    _log('emit join_group_call callId=$callId, groupId=$groupId');
    currentCallId = callId;
    currentGroupId = groupId;

    bool connected = await _ensureConnected(timeoutSeconds: 8);
    if (!connected) {
      _log('Socket connection timed out during joinGroupCall');
      Utils().fluttertoast(
          appL10n.call_cannotReachCallServer);
      onComplete(false);
      return;
    }

    var data = {
      "callId": int.tryParse(callId) ?? callId,
      "groupId": int.tryParse(groupId) ?? groupId,
    };

    socket?.emitWithAck(
      "join_group_call",
      data,
      ack: (response) async {
        _log('join_group_call ACK: $response');
        if (response is! Map || response['success'] != true) {
          onComplete(false);
          return;
        }

        currentCallId = response['callId']?.toString() ?? callId;

        // Hydrate late-joiner state snapshot (mute, cameras, raised hands, screen share)
        final mutedUsers = (response['mutedUsers'] as List?) ?? [];
        for (final mUid in mutedUsers) {
          _saveParticipantMeta(mUid.toString(), isMuted: true);
        }
        final cameraStatesRaw = response['cameraStates'];
        if (cameraStatesRaw is Map) {
          cameraStatesRaw.forEach((k, v) {
            final uid = k.toString();
            final isOn = v is Map ? (v['isVideoOn'] == true) : (v == true);
            remoteCameraStates[uid] = isOn;
          });
        }
        final heldUsersRaw = (response['heldUsers'] as List?) ?? [];
        for (final hUid in heldUsersRaw) {
          remoteHeldUsers.add(hUid.toString());
        }
        final handRaisedUsers = (response['handRaisedUsers'] as List?) ?? [];
        for (final hUid in handRaisedUsers) {
          remoteHandRaised[hUid.toString()] = true;
        }
        final screenShareRaw = response['screenShare'];
        if (screenShareRaw is Map && screenShareRaw['active'] == true) {
          final sharer = screenShareRaw['userId']?.toString();
          if (sharer != null && sharer.isNotEmpty && sharer != _selfUserId) {
            remoteCameraStates[sharer] = true;
            onScreenShareStarted?.call(sharer);
          }
        }

        final participants = (response['existingParticipants'] as List?) ?? [];
        for (final p in participants) {
          if (p is! Map) continue;
          final uid = p['userId']?.toString();
          if (uid == null || uid == _selfUserId) continue;

          _saveParticipantMeta(
            uid,
            name: (p['name'] ?? p['userName'])?.toString(),
            profileImage:
            (p['profileImage'] ?? p['userProfileImage'])?.toString(),
            isMuted: p['isMuted'] == true,
          );

          final st = (p['status'] ?? 'accepted').toString();
          participantStatus[uid] = st;

          if (_isInCallStatus(uid, st)) {
            _addRemoteUser(uid);
            onParticipantJoined?.call(uid);

            if (localStream != null) {
              if (_shouldCreateOfferTo(uid) && !_peers.containsKey(uid)) {
                try {
                  await _createOfferTo(uid);
                } catch (e) {
                  _log('join ACK offer error $uid: $e');
                }
              }
            } else {
              _pendingOfferUserIds.add(uid);
            }
          }
        }

        onParticipantsUpdated?.call();
        onComplete(true);
      },
    );
  }

  Future<void> joinCallLink(
    String linkToken,
    Function(bool success) onComplete,
  ) async {
    final cleanToken = linkToken.trim();
    _log('emit join_call_link token=$cleanToken');
    currentLinkToken = cleanToken;

    final connected = await _ensureConnected(timeoutSeconds: 8);
    if (!connected) {
      Utils().fluttertoast(appL10n.call_cannotReachCallServer);
      onComplete(false);
      return;
    }

    socket?.emitWithAck(
      'join_call_link',
      {'linkToken': cleanToken},
      ack: (response) async {
        _log('join_call_link ACK: $response');
        if (response is! Map || response['success'] != true) {
          onComplete(false);
          return;
        }

        currentCallId = response['callId']?.toString() ?? currentCallId;
        currentGroupId = 'link_$cleanToken';

        final mutedUsers = (response['mutedUsers'] as List?) ?? [];
        for (final mUid in mutedUsers) {
          _saveParticipantMeta(mUid.toString(), isMuted: true);
        }
        final heldUsersRaw = (response['heldUsers'] as List?) ?? [];
        for (final hUid in heldUsersRaw) {
          remoteHeldUsers.add(hUid.toString());
        }
        final cameraStatesRaw = response['cameraStates'];
        if (cameraStatesRaw is Map) {
          cameraStatesRaw.forEach((k, v) {
            final uid = k.toString();
            final isOn = v is Map ? (v['isVideoOn'] == true) : (v == true);
            remoteCameraStates[uid] = isOn;
          });
        }
        final handRaisedUsers = (response['handRaisedUsers'] as List?) ?? [];
        for (final hUid in handRaisedUsers) {
          remoteHandRaised[hUid.toString()] = true;
        }
        final screenShareRaw = response['screenShare'];
        if (screenShareRaw is Map && screenShareRaw['active'] == true) {
          final sharer = screenShareRaw['userId']?.toString();
          if (sharer != null && sharer.isNotEmpty && sharer != _selfUserId) {
            remoteCameraStates[sharer] = true;
            onScreenShareStarted?.call(sharer);
          }
        }

        final participants = (response['existingParticipants'] as List?) ?? [];
        for (final p in participants) {
          if (p is! Map) continue;
          final uid = p['userId']?.toString();
          if (uid == null || uid == _selfUserId) continue;

          _saveParticipantMeta(
            uid,
            name: (p['name'] ?? p['userName'])?.toString(),
            profileImage: (p['profileImage'] ?? p['userProfileImage'])?.toString(),
            isMuted: p['isMuted'] == true,
          );
          final st = (p['status'] ?? 'accepted').toString();
          participantStatus[uid] = st;

          if (_isInCallStatus(uid, st)) {
            _addRemoteUser(uid);
            onParticipantJoined?.call(uid);
            if (localStream != null) {
              if (_shouldCreateOfferTo(uid) && !_peers.containsKey(uid)) {
                try {
                  await _createOfferTo(uid);
                } catch (e) {
                  _log('join_call_link ACK offer error $uid: $e');
                }
              }
            } else {
              _pendingOfferUserIds.add(uid);
            }
          }
        }

        onParticipantsUpdated?.call();
        onComplete(true);
      },
    );
  }

  Future<void> rejectGroupCall(String callId, String groupId) async {
    _log('🚀 emit reject_group_call callId=$callId groupId=$groupId');
    final connected = await _ensureConnected(timeoutSeconds: 6);
    if (connected && socket != null && socket!.connected) {
      final completer = Completer<void>();
      socket?.emitWithAck(
        "reject_group_call",
        {
          "callId": int.tryParse(callId) ?? callId,
          "groupId": int.tryParse(groupId) ?? groupId,
        },
        ack: (r) {
          _log('reject_group_call ACK: $r');
          if (!completer.isCompleted) completer.complete();
        },
      );
      await completer.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    }
    await _rejectViaRestFallback(callId);
  }

  Future<void> _rejectViaRestFallback(String callId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY) ?? '';
      final uid = prefs.getString(PrefConst.userId) ?? _selfUserId ?? '';
      final uri = Uri.parse('${ConstRes.aBaseUrl}callRejected').replace(
        queryParameters: {
          'callId': callId,
          'reason': 'declined',
          if (uid.isNotEmpty) 'userId': uid,
        },
      );
      await http.get(
        uri,
        headers: {
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  Future<void> startDirectGroupCall({
    required List<String> participantIds,
    required bool isVideo,
    String? callName,
    required Function(bool success, String? callId, String? groupId, String? message) onResponse,
  }) async {
    _log('emit start_direct_group_call count=${participantIds.length}');
    final connected = await _ensureConnected(timeoutSeconds: 8);
    if (!connected) {
      onResponse(false, null, null, appL10n.call_connectionTimeout);
      return;
    }

    socket?.emitWithAck(
      "start_direct_group_call",
      {
        "participantIds": participantIds,
        "isVideo": isVideo,
        if (callName != null && callName.isNotEmpty) "callName": callName,
      },
      ack: (response) {
        if (response is Map && response['success'] == true) {
          currentCallId = response['callId']?.toString();
          currentGroupId = response['groupId']?.toString();
          onResponse(true, currentCallId, currentGroupId, null);
        } else if (response is Map) {
          onResponse(false, null, null, response['message']?.toString());
        } else {
          onResponse(false, null, null, appL10n.call_unexpectedResponse);
        }
      },
    );
  }

  void emitReaction(String emoji) {
    if (currentCallId == null || currentGroupId == null) return;
    socket?.emit("group_call_reaction", {
      "callId": int.tryParse(currentCallId!) ?? currentCallId,
      "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
      "emoji": emoji,
    });
  }

  void emitHandRaise(bool isRaised) {
    if (currentCallId == null || currentGroupId == null) return;
    if (_selfUserId != null) remoteHandRaised[_selfUserId!] = isRaised;
    socket?.emit("group_call_hand_raise", {
      "callId": int.tryParse(currentCallId!) ?? currentCallId,
      "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
      "isRaised": isRaised,
    });
  }

  void emitMuteAll() {
    if (currentCallId == null || currentGroupId == null) return;
    socket?.emit("group_call_mute_all", {
      "callId": int.tryParse(currentCallId!) ?? currentCallId,
      "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
    });
  }

  Future<Map<String, Map<String, dynamic>>> collectPeerStats() async {
    final Map<String, Map<String, dynamic>> out = {};
    for (final entry in _peers.entries) {
      try {
        final reports = await entry.value.getStats();
        double audioLevel = 0.0;
        double packetsLost = 0.0;
        double packetsReceived = 0.0;
        double rttMs = 0.0;

        for (final report in reports) {
          final v = report.values;
          if (report.type == 'inbound-rtp' &&
              (v['kind'] == 'audio' || v['mediaType'] == 'audio')) {
            final lvl = v['audioLevel'];
            if (lvl is num && lvl.toDouble() > audioLevel) {
              audioLevel = lvl.toDouble();
            }
            final lost = v['packetsLost'];
            final rec = v['packetsReceived'];
            if (lost is num) packetsLost += lost.toDouble();
            if (rec is num) packetsReceived += rec.toDouble();
          } else if (report.type == 'remote-inbound-rtp' ||
              (report.type == 'candidate-pair' && v['state'] == 'succeeded')) {
            final rtt = v['currentRoundTripTime'] ?? v['roundTripTime'];
            if (rtt is num && rtt.toDouble() > 0) {
              rttMs = rtt.toDouble() * 1000.0;
            }
          }
        }
        final total = packetsLost + packetsReceived;
        final lossPct = total > 0 ? (packetsLost / total) * 100.0 : 0.0;
        out[entry.key] = {
          'audioLevel': audioLevel,
          'lossPct': lossPct,
          'rttMs': rttMs,
        };
      } catch (_) {}
    }
    return out;
  }

  void handleIncomingGroupCallData(dynamic raw) {
    if (raw == null) return;
    _log("incoming group call received: $raw");
    try {
      final data = Map<String, dynamic>.from(raw as Map);
      if (!GroupCallService.canAllowGroupCallScreen(data)) {
        _log("incoming group call ignored (group calls disabled)");
        return;
      }
      final callerId = (data['callerId'] ?? data['userId'] ?? '').toString();
      if (callerId.isNotEmpty && callerId == _selfUserId) return;

      final incomingCallId = (data['callId'] ?? data['id'] ?? '').toString().trim();
      if (incomingCallId.isNotEmpty && incomingCallId == currentCallId) return;

      CallingController? live1on1;
      if (Get.isRegistered<CallingController>()) {
        try {
          final c = Get.find<CallingController>();
          if (!c.isClosed && c.isCallLive) live1on1 = c;
        } catch (_) {}
      }
      if (live1on1 != null) {
        live1on1.showWaitingCall(Map<String, dynamic>.from(data)..['isGroup'] = true);
        return;
      }
      if (currentCallId != null) {
        onCallWaitingReceived?.call(Map<String, dynamic>.from(data)..['isGroup'] = true);
        return;
      }

      if (incomingCallId.isNotEmpty && _handledIncomingCallIds.contains(incomingCallId)) {
        return;
      }
      final rawSid = (data['sessionId'] ?? data['session_id'] ?? '').toString().trim();
      if (CallStateTracker.isIncomingCallScreenOpen ||
          CallKitService.instance.isCallKitActive ||
          CallKitService.hasShownCall(sessionId: rawSid, callId: incomingCallId)) {
        _log("incoming group call suppressed (UI/CallKit already active for callId=$incomingCallId)");
        return;
      }
      if (incomingCallId.isNotEmpty) {
        _handledIncomingCallIds.add(incomingCallId);
        Future.delayed(const Duration(seconds: 60), () {
          _handledIncomingCallIds.remove(incomingCallId);
        });
      }

      final bool isEscalated = GroupCallService.isEscalatedCallData(data);
      final bool isVideo = data['isVideo'] == true ||
          data['isVideo']?.toString().toLowerCase() == 'true';
      final int parsedTotal = int.tryParse(
            (data['totalGroupMember'] ?? data['totalMemberCount'] ?? '0').toString(),
          ) ??
          0;

      final bool shouldUseCallKit = Platform.isIOS ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;

      if (shouldUseCallKit) {
        final uuidRe = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
        final String sid = uuidRe.hasMatch(rawSid)
            ? rawSid.toLowerCase()
            : (incomingCallId.isNotEmpty
                ? '00000000-0000-4000-8000-${(int.tryParse(incomingCallId)?.toRadixString(16) ?? incomingCallId.hashCode.abs().toRadixString(16)).padLeft(12, '0').substring(0, 12)}'
                : '00000000-0000-4000-8000-${DateTime.now().millisecondsSinceEpoch.toRadixString(16).padLeft(12, '0').substring(0, 12)}');
        unawaited(
          CallKitService.showIncoming(
            sessionId: sid,
            callId: incomingCallId,
            callerName: (data['groupName'] ?? data['group_name'] ?? data['callerName'] ?? 'Group Call')
                .toString(),
            isVideo: isVideo,
            avatar: (data['callerProfileImage'] ?? data['profileImage'] ?? '').toString(),
            extra: <String, dynamic>{
              ...data.map((k, v) => MapEntry(k.toString(), v?.toString() ?? '')),
              'screen_name': 'incomingGroupCall',
              'screenName': 'incomingGroupCall',
              'callId': incomingCallId,
              'groupId': (data['groupId'] ?? '').toString(),
              'groupName': (data['groupName'] ?? data['group_name'] ?? 'Group Call').toString(),
              'callerId': callerId,
              'callerName': (data['callerName'] ?? data['name'] ?? 'Someone').toString(),
              'isEscalated': isEscalated.toString(),
            },
            expiresAt: data['expiresAt'],
          ),
        );
        return;
      }

      CallStateTracker.isIncomingCallScreenOpen = true;
      Get.toNamed(
        Routes.groupIncomingCallScreen,
        arguments: {
          "callId": incomingCallId,
          "groupId": (data['groupId'] ?? "").toString(),
          "groupName": (data['groupName'] ?? data['group_name'] ?? "Group Call").toString(),
          "callerId": callerId,
          "callerName": (data['callerName'] ?? data['name'] ?? "Someone").toString(),
          "callerPhone": (data['callerPhone'] ?? data['caller_phone'] ?? data['phone'] ?? data['mobile'] ?? "").toString(),
          "groupProfile": data['callerProfileImage'] ?? data['profileImage'] ?? data['groupProfile'],
          "callerProfileImage": data['callerProfileImage'] ?? data['profileImage'],
          "activeMemberCount": 1,
          "totalMemberCount": parsedTotal,
          "isVideo": isVideo,
          "isEscalated": isEscalated,
          "callType": isEscalated ? "escalated" : "incoming",
        },
      );
    } catch (e, st) {
      _log("Error handling incoming group call: $e\n$st");
    }
  }

  void emitMute({required bool isMuted}) {
    if (currentCallId == null || currentGroupId == null) {
      _log(' emitMute skipped: no active call');
      return;
    }

    _log(' emit group_call_mute isMuted=$isMuted');

    if (_selfUserId != null) {
      _saveParticipantMeta(_selfUserId!, isMuted: isMuted);
    }

    socket?.emitWithAck(
      "group_call_mute",
      {
        "callId": int.tryParse(currentCallId!) ?? currentCallId,
        "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
        "isMuted": isMuted,
      },
      ack: (r) => _log('group_call_mute ACK: $r'),
    );
  }

  void emitHold({required bool isOnHold}) {
    if (currentCallId == null || currentGroupId == null) return;
    socket?.emit(
      "group_call_hold",
      {
        "callId": int.tryParse(currentCallId!) ?? currentCallId,
        "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
        "isOnHold": isOnHold,
      },
    );
  }

  void setRemoteAudioEnabled(bool enabled) {
    for (final renderer in remoteRenderers.values) {
      try {
        renderer.srcObject?.getAudioTracks().forEach((t) => t.enabled = enabled);
      } catch (_) {}
    }
    for (final pc in _peers.values) {
      unawaited(
        pc.getReceivers().then((receivers) {
          for (final r in receivers) {
            if (r.track?.kind == 'audio') {
              try {
                r.track?.enabled = enabled;
              } catch (_) {}
            }
          }
        }).catchError((_) {}),
      );
    }
  }

  void emitCameraChange({required bool isVideoOn}) {
    if (currentCallId == null || currentGroupId == null) {
      _log('emitCameraChange skipped: no active call');
      return;
    }

    _log('📹 emit group_call_camera_change isVideoOn=$isVideoOn');

    socket?.emitWithAck(
      "group_call_camera_change",
      {
        "callId": int.tryParse(currentCallId!) ?? currentCallId,
        "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
        "isVideoOn": isVideoOn,
      },
      ack: (r) => _log('group_call_camera_change ACK: $r'),
    );
  }

  void emitStartScreenShare() {
    if (currentCallId == null || currentGroupId == null) {
      _log('emitStartScreenShare skipped: no active call');
      return;
    }

    _log('🖥️ emit start_group_screen_share');
    socket?.emitWithAck(
      "start_group_screen_share",
      {
        "callId": int.tryParse(currentCallId!) ?? currentCallId,
        "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
      },
      ack: (r) => _log('start_group_screen_share ACK: $r'),
    );
  }

  void emitStopScreenShare() {
    if (currentCallId == null || currentGroupId == null) {
      _log('emitStopScreenShare skipped: no active call');
      return;
    }

    _log('emit stop_group_screen_share');
    socket?.emitWithAck(
      "stop_group_screen_share",
      {
        "callId": int.tryParse(currentCallId!) ?? currentCallId,
        "groupId": int.tryParse(currentGroupId!) ?? currentGroupId,
      },
      ack: (r) => _log('stop_group_screen_share ACK: $r'),
    );
  }

  Future<void> replaceVideoTrack(
    MediaStreamTrack? newTrack, {
    bool isScreenShare = false,
    MediaStream? fallbackStream,
  }) async {
    activeVideoTrack = newTrack;
    if (newTrack != null) {
      try {
        newTrack.enabled = true;
      } catch (_) {}
      _log('🔄 replaceVideoTrack kind=${newTrack.kind} isScreenShare=$isScreenShare');
    } else {
      _log('🔄 replaceVideoTrack(null) clearing peer video senders');
    }

    for (final entry in _peers.entries) {
      final pc = entry.value;
      try {
        final senders = await pc.getSenders();
        RTCRtpSender? videoSender =
            senders.firstWhereOrNull((s) => s.track?.kind == 'video');
        bool needsRenegotiate = false;

        if (videoSender == null && newTrack != null) {
          final transceivers = await pc.getTransceivers();
          final videoTransceiver = transceivers.firstWhereOrNull(
            (t) =>
                t.sender.track?.kind == 'video' ||
                t.receiver.track?.kind == 'video',
          );
          if (videoTransceiver != null) {
            videoSender = videoTransceiver.sender;
            try {
              final dir = await videoTransceiver.getCurrentDirection();
              if (dir != TransceiverDirection.SendRecv &&
                  dir != TransceiverDirection.SendOnly) {
                await videoTransceiver.setDirection(TransceiverDirection.SendRecv);
                needsRenegotiate = true;
              }
            } catch (_) {
              needsRenegotiate = true;
            }
          }
        }

        if (videoSender != null) {
          await videoSender.replaceTrack(newTrack);
          if (newTrack != null && !(isScreenShare && WebRTC.platformIsIOS)) {
            unawaited(_tunePeerVideoSender(pc, isScreenShare: isScreenShare));
          }
          _log(' track replaced for peer ${entry.key}');
          if (needsRenegotiate) {
            await _renegotiateIfNeeded(entry.key);
          }
        } else if (newTrack != null) {
          final ownerStream = localStream ??
              fallbackStream ??
              await createLocalMediaStream('group_video_${entry.key}');
          await pc.addTrack(newTrack, ownerStream);
          if (!(isScreenShare && WebRTC.platformIsIOS)) {
            unawaited(_tunePeerVideoSender(pc, isScreenShare: isScreenShare));
          }
          _log('➕ video track added for peer ${entry.key}, renegotiating');
          await _renegotiateIfNeeded(entry.key);
        }
      } catch (e) {
        _log(' replaceVideoTrack error for ${entry.key}: $e');
      }
    }
  }

  Future<RTCPeerConnection> _createPeerConnection(String remoteUserId) async {
    final remoteId = remoteUserId.toString();
    if (_peers.containsKey(remoteId)) return _peers[remoteId]!;
    const int maxMeshPeers = 31;
    if (_peers.length >= maxMeshPeers) {
      _log('Mesh peer cap ($maxMeshPeers) reached, skipping $remoteId');
      throw Exception('Maximum group call participants ($maxMeshPeers) reached');
    }

    final rtcConfig = await _buildRtcConfig();
    final pc = await createPeerConnection(rtcConfig);
    _ensureNetworkMonitor();

    // Placeholder so UI can list this member before onTrack
    _addRemoteUser(remoteId);
    if (!remoteRenderers.containsKey(remoteId)) {
      try {
        final renderer = RTCVideoRenderer();
        await renderer.initialize();
        remoteRenderers[remoteId] = renderer;
        onParticipantsUpdated?.call();
      } catch (e) {
        _log('early renderer init failed $remoteId: $e');
      }
    }

    if (localStream != null) {
      for (final track in localStream!.getAudioTracks()) {
        await pc.addTrack(track, localStream!);
      }
      final videoTrack =
          activeVideoTrack ?? localStream!.getVideoTracks().firstOrNull;
      if (videoTrack != null) {
        await pc.addTrack(videoTrack, localStream!);
      }
    }

    pc.onIceCandidate = (candidate) {
      if (candidate.candidate == null || currentCallId == null) return;
      socket?.emit("group_call_ice", {
        "callId": int.tryParse(currentCallId!) ?? currentCallId,
        "targetUserId": remoteId,
        "candidate": {
          "candidate": candidate.candidate,
          "sdpMid": candidate.sdpMid,
          "sdpMLineIndex": candidate.sdpMLineIndex,
        }
      });
    };

    pc.onTrack = (event) async {
      _log(
        "REMOTE TRACK $remoteId kind=${event.track.kind} "
            "streams=${event.streams.length} muted=${event.track.muted} "
            "enabled=${event.track.enabled}",
      );

      _addRemoteUser(remoteId);

      // Always enable incoming media
      try {
        event.track.enabled = true;
      } catch (_) {}

      if (!remoteRenderers.containsKey(remoteId)) {
        final renderer = RTCVideoRenderer();
        await renderer.initialize();
        remoteRenderers[remoteId] = renderer;
      }

      final renderer = remoteRenderers[remoteId]!;

      try {
        if (event.streams.isNotEmpty) {
          final stream = event.streams.first;
          // Bind exact trackId so a new screen track replaces an older video track in the same stream.
          try {
            await renderer.setSrcObject(stream: stream, trackId: event.track.id);
          } catch (_) {
            renderer.srcObject = stream;
          }
        } else {
          // Unified Plan: empty streams[] — build stream manually
          if (renderer.srcObject == null) {
            renderer.srcObject =
            await createLocalMediaStream('remote_$remoteId');
          }
          final stream = renderer.srcObject!;
          final exists = stream.getTracks().any((t) => t.id == event.track.id);
          if (!exists) {
            await stream.addTrack(event.track);
          }
          try {
            await renderer.setSrcObject(stream: stream, trackId: event.track.id);
          } catch (_) {
            renderer.srcObject = stream;
          }
        }
      } catch (e) {
        _log('onTrack attach error $remoteId: $e');
      }

      if (event.track.kind == 'video') {
        if (event.track.muted != true) {
          remoteCameraStates[remoteId] = true;
          onParticipantCameraChanged?.call(remoteId, true);
        }
        onParticipantsUpdated?.call();

        event.track.onEnded = () {
          remoteCameraStates[remoteId] = false;
          onParticipantCameraChanged?.call(remoteId, false);
          onParticipantsUpdated?.call();
        };

        event.track.onMute = () {
          onParticipantsUpdated?.call();
        };

        // Some devices fire unmute when first frame is ready
        event.track.onUnMute = () {
          if (event.track.enabled) {
            remoteCameraStates[remoteId] = true;
            onParticipantCameraChanged?.call(remoteId, true);
            onParticipantsUpdated?.call();
          }
        };
      } else if (event.track.kind == 'audio') {
        onRemoteAudioTrackReceived?.call(event.track);
      }

      // UI must rebuild AFTER srcObject is set
      onParticipantsUpdated?.call();
    };

    pc.onConnectionState = (state) async {
      _log("PC $remoteId => ${state.name}");
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _cancelPeerDisconnectWatchdog(remoteId);
        _addRemoteUser(remoteId);
        onParticipantsUpdated?.call();
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnecting) {
        _addRemoteUser(remoteId);
        onParticipantsUpdated?.call();
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        _startPeerDisconnectWatchdog(remoteId);
        // Attempt ICE restart after brief grace period if still disconnected.
        Future<void>.delayed(const Duration(seconds: 3), () async {
          if (_isDisposed || _peers[remoteId] != pc || currentCallId == null) return;
          if (pc.connectionState == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
            _log("PC disconnected $remoteId — attempting ICE restart");
            try {
              if (_shouldCreateOfferTo(remoteId) ||
                  pc.signalingState == RTCSignalingState.RTCSignalingStateStable) {
                final rawOffer = await pc.createOffer({'iceRestart': true});
                final offer = RTCSessionDescription(
                  optimizeOpusSdp(rawOffer.sdp ?? ''),
                  rawOffer.type,
                );
                await pc.setLocalDescription(offer);
                socket?.emit("group_call_offer", {
                  "callId": int.tryParse(currentCallId!) ?? currentCallId,
                  "targetUserId": remoteId,
                  "description": {"type": offer.type, "sdp": offer.sdp},
                });
              }
            } catch (e) {
              _log("disconnected ice restart failed $remoteId: $e");
            }
          }
        });
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        _startPeerDisconnectWatchdog(remoteId);
        _log("PC failed $remoteId — ice restart");
        try {
          if (_shouldCreateOfferTo(remoteId) ||
              pc.signalingState == RTCSignalingState.RTCSignalingStateStable) {
            final rawOffer = await pc.createOffer({'iceRestart': true});
            final offer = RTCSessionDescription(
              optimizeOpusSdp(rawOffer.sdp ?? ''),
              rawOffer.type,
            );
            await pc.setLocalDescription(offer);
            socket?.emit("group_call_offer", {
              "callId": int.tryParse(currentCallId!) ?? currentCallId,
              "targetUserId": remoteId,
              "description": {"type": offer.type, "sdp": offer.sdp},
            });
          }
        } catch (e) {
          _log("ice restart failed $remoteId: $e");
          await _removeRemotePeer(remoteId);
        }
      }
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        _cancelPeerDisconnectWatchdog(remoteId);
        await _removeRemotePeer(remoteId);
      }
    };

    pc.onIceConnectionState = (state) {
      _log("ICE $remoteId => ${state.name}");
      if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
          state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        _cancelPeerDisconnectWatchdog(remoteId);
      } else if (state == RTCIceConnectionState.RTCIceConnectionStateDisconnected ||
                 state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        _startPeerDisconnectWatchdog(remoteId);
      }
    };

    _peers[remoteId] = pc;
    return pc;
  }

  Future<void> _createOfferTo(String remoteUserId) async {
    final remoteId = remoteUserId.toString();
    if (remoteId == _selfUserId) return;

    _log("Creating offer -> $remoteId");
    final pc = await _createPeerConnection(remoteId);

    final rawOffer = await pc.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': true,
    });
    final offer = RTCSessionDescription(
      optimizeOpusSdp(rawOffer.sdp ?? ''),
      rawOffer.type,
    );
    await pc.setLocalDescription(offer);
    unawaited(_tunePeerVideoSender(pc));
    if (currentCallId == null) return;

    socket?.emit("group_call_offer", {
      "callId": int.tryParse(currentCallId!) ?? currentCallId,
      "targetUserId": remoteId,
      "description": {
        "type": offer.type,
        "sdp": offer.sdp,
      }
    });
  }

  Future<void> _handleOffer(Map<String, dynamic> data) async {
    final remoteUserId = data['fromUserId'].toString();
    final description = data['description'];
    if (description == null) return;

    final pc = await _createPeerConnection(remoteUserId);

    final signaling = pc.signalingState;
    final polite = !_shouldCreateOfferTo(remoteUserId); // higher id = polite

    // Glare: we already sent an offer
    if (signaling == RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
      if (!polite) {
        // Impolite: keep our offer, ignore theirs
        _log("glare: ignore offer from $remoteUserId (we are impolite)");
        return;
      }
      // Polite: rollback local offer, accept theirs
      _log("glare: rollback local offer, accept $remoteUserId");
      try {
        await pc.setLocalDescription(RTCSessionDescription('', 'rollback'));
      } catch (e) {
        _log("rollback failed $remoteUserId: $e");
        // Fallback: recreate peer
        await _removeRemotePeer(remoteUserId);
        final pc2 = await _createPeerConnection(remoteUserId);
        await pc2.setRemoteDescription(
          RTCSessionDescription(description['sdp'], description['type']),
        );
        await _flushPendingIce(remoteUserId);
        final rawAnswer = await pc2.createAnswer({
          'offerToReceiveAudio': true,
          'offerToReceiveVideo': true,
        });
        final answer = RTCSessionDescription(
          optimizeOpusSdp(rawAnswer.sdp ?? ''),
          rawAnswer.type,
        );
        await pc2.setLocalDescription(answer);
        unawaited(_tunePeerVideoSender(pc2));
        socket?.emit("group_call_answer", {
          "callId": data['callId'],
          "targetUserId": remoteUserId,
          "description": {"type": answer.type, "sdp": answer.sdp},
        });
        return;
      }
    }

    await pc.setRemoteDescription(
      RTCSessionDescription(description['sdp'], description['type']),
    );
    await _flushPendingIce(remoteUserId);

    // Ensure our mic/cam are on this PC before answering
    if (localStream != null) {
      await _ensureLocalTracksOnPeer(remoteUserId, pc);
    }

    final rawAnswer = await pc.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': true,
    });
    final answer = RTCSessionDescription(
      optimizeOpusSdp(rawAnswer.sdp ?? ''),
      rawAnswer.type,
    );
    await pc.setLocalDescription(answer);
    unawaited(_tunePeerVideoSender(pc));

    socket?.emit("group_call_answer", {
      "callId": data['callId'],
      "targetUserId": remoteUserId,
      "description": {"type": answer.type, "sdp": answer.sdp},
    });
  }

  Future<void> _handleAnswer(Map<String, dynamic> data) async {
    final remoteUserId = data['fromUserId'].toString();
    final pc = _peers[remoteUserId];
    if (pc == null) return;

    final description = data['description'];
    await pc.setRemoteDescription(
      RTCSessionDescription(description['sdp'], description['type']),
    );
    await _flushPendingIce(remoteUserId);
  }

  /// Full media teardown. Safe to call multiple times.
  Future<void> cleanupCallMedia() async {
    await endCallLocalCleanup(navigate: false);
  }

  Future<void> _stopAndDisposeStream(MediaStream? stream) async {
    if (stream == null) return;
    try {
      final tracks = stream.getTracks();
      for (final t in tracks) {
        try {
          t.enabled = false;
        } catch (_) {}
        try {
          await t.stop();
        } catch (_) {
          try {
            t.stop();
          } catch (_) {}
        }
      }
      try {
        await stream.dispose();
      } catch (_) {}
    } catch (e) {
      _log('_stopAndDisposeStream error: $e');
    }
  }

  Future<void> endCallLocalCleanup({bool navigate = true}) async {
    _log('endCallLocalCleanup start');
    _networkHookRegistered = false;

    // 1) Stop creating new offers / ignore late roster
    _pendingOfferUserIds.clear();
    _pendingIce.clear();

    // 2) Close peer connections FIRST (drop senders holding camera track)
    final pcs = Map<String, RTCPeerConnection>.from(_peers);
    _peers.clear();
    for (final entry in pcs.entries) {
      try {
        // Best-effort: remove senders so Android releases camera faster
        try {
          final senders = await entry.value.getSenders();
          for (final s in senders) {
            try {
              await entry.value.removeTrack(s);
            } catch (_) {}
          }
        } catch (_) {}
        await entry.value.close();
        try {
          await entry.value.dispose();
        } catch (_) {}
      } catch (e) {
        _log('PC close error ${entry.key}: $e');
      }
    }

    // 3) Dispose remote renderers
    final renderers = Map<String, RTCVideoRenderer>.from(remoteRenderers);
    remoteRenderers.clear();
    for (final r in renderers.values) {
      try {
        r.srcObject = null;
      } catch (_) {}
      try {
        await r.dispose();
      } catch (_) {}
    }

    for (final timer in _peerDisconnectWatchdogs.values) {
      timer.cancel();
    }
    _peerDisconnectWatchdogs.clear();

    remoteUsers.clear();
    remoteCameraStates.clear();
    remoteHandRaised.clear();
    remoteHeldUsers.clear();
    participantStatus.clear();
    participantMeta.clear();
    totalParticipants = 0;

    final ls = localStream;
    localStream = null;
    activeVideoTrack = null;
    await _stopAndDisposeStream(ls);

    currentCallId = null;
    currentGroupId = null;
    currentLinkToken = null;

    _log('endCallLocalCleanup done (localStream stopped)');

    if (navigate && Get.currentRoute == Routes.groupCallingScreen) {
      Get.offAllNamed(Routes.Home_Screen);
    }
  }

  void leaveCallLink() {
    final token = currentLinkToken;
    _log('emit leave_call_link token=$token');
    if (token != null && token.isNotEmpty) {
      socket?.emitWithAck(
        'leave_call_link',
        {'linkToken': token},
        ack: (r) => _log('leave_call_link ACK: $r'),
      );
    }
    unawaited(endCallLocalCleanup(navigate: false));
  }

  void leaveGroupCall({String? callId, String? groupId}) {
    // 1. Save IDs before cleanup destroys them!
    final id = (callId != null && callId.isNotEmpty) ? callId : currentCallId;
    final gid = (groupId != null && groupId.isNotEmpty) ? groupId : currentGroupId;

    _log('emit leave_group_call id=$id gid=$gid');

    // 2. Emit to server
    if (id != null && gid != null) {
      socket?.emitWithAck(
        "leave_group_call",
        {
          "callId": int.tryParse(id) ?? id,
          "groupId": int.tryParse(gid) ?? gid,
        },
        ack: (r) => _log('leave_group_call ACK: $r'),
      );
    }

    // 3. NOW release camera and clear IDs locally
    unawaited(endCallLocalCleanup(navigate: false));
  }

  void endGroupCall({String? callId, String? groupId}) {
    // 1. Save IDs before cleanup destroys them!
    final id = (callId != null && callId.isNotEmpty) ? callId : currentCallId;
    final gid = (groupId != null && groupId.isNotEmpty) ? groupId : currentGroupId;

    _log('emit end_group_call id=$id gid=$gid');

    // 2. Emit to server
    if (id != null && gid != null) {
      socket?.emitWithAck(
        "end_group_call",
        {
          "callId": int.tryParse(id) ?? id,
          "groupId": int.tryParse(gid) ?? gid,
        },
        ack: (r) => _log('end_group_call ACK: $r'),
      );
    }

    unawaited(endCallLocalCleanup(navigate: false));
  }

  Future<void> _handleRemoteIce(Map<String, dynamic> data) async {
    final remoteUserId = data['fromUserId'].toString();
    final c = data['candidate'];

    final candidate = RTCIceCandidate(
      c['candidate'],
      c['sdpMid']?.toString(),
      c['sdpMLineIndex'] is int
          ? c['sdpMLineIndex']
          : int.tryParse(c['sdpMLineIndex']?.toString() ?? ''),
    );

    final pc = _peers[remoteUserId];
    final remoteDesc = pc != null ? await pc.getRemoteDescription() : null;

    if (pc == null || remoteDesc == null) {
      _pendingIce.putIfAbsent(remoteUserId, () => []).add(candidate);
      return;
    }

    await pc.addCandidate(candidate);
  }

  Future<void> _flushPendingIce(String remoteUserId) async {
    final remoteId = remoteUserId.toString();
    final pc = _peers[remoteId];
    final remoteDesc = pc != null ? await pc.getRemoteDescription() : null;
    if (pc == null || remoteDesc == null) return;

    final pending = _pendingIce.remove(remoteId) ?? [];
    for (final ice in pending) {
      try {
        await pc.addCandidate(ice);
      } catch (_) {}
    }
  }

  void _addRemoteUser(String remoteUserId) {
    if (remoteUserId == _selfUserId) return;
    remoteUsers.add(remoteUserId);
  }

  void _startPeerDisconnectWatchdog(String remoteId) {
    if (_peerDisconnectWatchdogs.containsKey(remoteId)) return;
    _log("Starting 25s disconnect watchdog for peer $remoteId");
    _peerDisconnectWatchdogs[remoteId] = Timer(const Duration(seconds: 25), () async {
      _peerDisconnectWatchdogs.remove(remoteId);
      final pc = _peers[remoteId];
      if (pc != null &&
          (pc.connectionState == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
           pc.connectionState == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
           pc.iceConnectionState == RTCIceConnectionState.RTCIceConnectionStateDisconnected ||
           pc.iceConnectionState == RTCIceConnectionState.RTCIceConnectionStateFailed)) {
        _log("Peer $remoteId watchdog expired, removing dropped participant");
        participantStatus[remoteId] = 'left';
        await _removeRemotePeer(remoteId);
        onParticipantLeft?.call(remoteId);
        onParticipantsUpdated?.call();
      }
    });
  }

  void _cancelPeerDisconnectWatchdog(String remoteId) {
    _peerDisconnectWatchdogs.remove(remoteId)?.cancel();
  }

  Future<void> _removeRemotePeer(String remoteUserId) async {
    final remoteId = remoteUserId.toString();
    _cancelPeerDisconnectWatchdog(remoteId);

    final pc = _peers.remove(remoteId);
    final hadState = pc != null ||
        remoteUsers.contains(remoteId) ||
        remoteRenderers.containsKey(remoteId);

    if (pc != null) {
      try { await pc.close(); } catch (_) {}
    }

    _pendingIce.remove(remoteId);
    remoteCameraStates.remove(remoteId);
    final renderer = remoteRenderers.remove(remoteId);
    if (renderer != null) {
      renderer.srcObject = null;
      try { await renderer.dispose(); } catch (_) {}
    }

    remoteUsers.remove(remoteId);
    participantStatus[remoteId] = 'left';

    if (!hadState) return;
    onParticipantLeft?.call(remoteId);
    onParticipantsUpdated?.call();
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await endCallLocalCleanup(navigate: false);
    socket?.clearListeners();
    socket?.disconnect();
    socket?.dispose();
    socket = null;
    _listenersBound = false;
    _selfUserId = null;
    participantMeta.clear();
    participantStatus.clear();
  }
}

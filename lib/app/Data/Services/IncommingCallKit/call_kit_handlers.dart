import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/global/launchedFromCall.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_SignallingService.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_platform.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/voip_token_uploader.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/phone_normalizer.dart';
import 'package:fgtracker/app/modules/call/Controller/contact_controller.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:flutter/material.dart' show BuildContext;
import 'package:fgtracker/app/modules/mediaStream/Controller/call_audio_route_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/calling_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_entry.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

bool _isGroupCall(Map<dynamic, dynamic>? extra) {
  if (extra == null) return false;
  final screen =
      (extra['screen_name'] ?? extra['screenName'] ?? extra['screen'] ?? '')
          .toString();
  if (screen == 'incomingGroupCall' ||
      screen == 'groupCallNotify' ||
      screen == 'group_call') return true;
  final type = (extra['type'] ?? extra['callType'] ?? '').toString();
  if (type == 'group_voice_call' || type == 'group_video_call') return true;
  final groupId =
      (extra['groupId'] ?? extra['group_id'] ?? '').toString().trim();
  if (groupId.isNotEmpty && groupId != '0' && groupId != 'null') return true;
  return false;
}

/// Wires the CallKit / Android full-screen call actions to the app.
/// Moved out of main.dart so it can be unit tested (doc 02 §5).
void setupCallKitHandlers() {
  final CallKitService callKit = CallKitService.instance;

  callKit.onAcceptCall = (callId, extra, uuid) async {
    if (extra['direction'] == 'outgoing') {
      log('[CALL] Ignored onAcceptCall for outgoing call: $extra');
      return;
    }
    final bool isGroup = _isGroupCall(extra);
    CallSessionState.sessionId = uuid ?? '';

    if (isGroup) {
      log('[CallKit] Group call accepted: $extra');
      final String effectiveCallId = (callId.isNotEmpty
              ? callId
              : (extra['callId'] ?? extra['call_id'] ?? ''))
          .toString();
      final GroupCallingController? liveGroup = _liveGroupCall();
      if (liveGroup != null &&
          effectiveCallId.isNotEmpty &&
          liveGroup.callId?.toString() == effectiveCallId) {
        log('[CallKit] Ignored duplicate accept for live group callId=$effectiveCallId');
        return;
      }
      CallSessionState.isCallActive = true;
      CallSessionState.launchedFromCall = true;
      final CallingController? live = _liveCall();
      if (live != null) {
        await live.endCall(type: 'switchFromSystemUi');
      }

      final String effectiveGroupId =
          (extra['groupId'] ?? extra['group_id'] ?? '').toString();
      final String effectiveGroupName =
          (extra['groupName'] ?? extra['group_name'] ?? 'Group Call')
              .toString();
      final String effectiveCallerId =
          (extra['callerId'] ?? extra['caller_id'] ?? '').toString();
      final String effectiveCallerName = (extra['callerName'] ??
              extra['nameCaller'] ??
              extra['caller_name'] ??
              '')
          .toString();
      final bool isVideo = extra['isVideo'] == 'true' ||
          extra['isVideo'] == true ||
          extra['type'] == 1 ||
          extra['type'] == '1';

      final bool isEscalated = GroupCallService.isEscalatedCallData(extra);
      if (!GroupCallService.canAllowGroupCallScreen(extra)) {
        if (uuid != null && uuid.isNotEmpty) {
          unawaited(
              CallPlatform.instance.dismissCallKit(uuid).catchError((_) {}));
        }
        GroupCallService.showComingSoon();
        return;
      }

      if (uuid != null && uuid.isNotEmpty) {
        // Do NOT call dismissCallKit here as it triggers CXEndCallAction on iOS ("Call Ended" on CallKit UI).
        // Instead, mark call as connected in CallKit.
        unawaited(CallPlatform.instance
            .markCallKitConnected(uuid)
            .catchError((_) {}));
      }

      final String routeNow = Get.currentRoute;
      final bool replaceRoute = routeNow == Routes.groupIncomingCallScreen ||
          routeNow == Routes.IncomingCallScreen ||
          routeNow == Routes.callScreen ||
          routeNow == Routes.Splash ||
          routeNow.isEmpty;
      final Map<String, dynamic> groupArgs = {
        "groupId": effectiveGroupId,
        "groupName": effectiveGroupName,
        "groupProfile": extra['groupProfile'] ??
            extra['callerProfileImage'] ??
            extra['caller_profile_image'],
        "callerId": effectiveCallerId,
        "callerName": effectiveCallerName,
        "callerProfileImage":
            extra['callerProfileImage'] ?? extra['caller_profile_image'],
        "isVideo": isVideo,
        "callId": effectiveCallId,
        "sessionId": (uuid ??
                extra['sessionId'] ??
                extra['session_id'] ??
                effectiveCallId)
            .toString(),
        "callType": isEscalated ? "escalated" : "incoming",
        "isEscalated": isEscalated,
        "fromCallKit": true,
      };
      if (replaceRoute) {
        Get.offNamed(
          Routes.groupCallingScreen,
          arguments: groupArgs,
          preventDuplicates: false,
        );
      } else {
        Get.toNamed(
          Routes.groupCallingScreen,
          arguments: groupArgs,
          preventDuplicates: false,
        );
      }
      return;
    }

    // Accept on the system UI while already in a call (iOS "End & Accept",
    // Android second full-screen call): end the current call first, then
    // join the new one (BUG-CALL-05). Before, the accept was ignored.
    CallSessionState.isCallActive = true;
    CallSessionState.launchedFromCall = true;
    final CallingController? live = _liveCall();
    if (live != null) {
      final String liveCid = live.callId?.toString() ?? '';
      final String liveSid = live.args['sessionId']?.toString() ?? '';
      final bool isSameCall = (callId.isNotEmpty && liveCid == callId) ||
          (uuid != null &&
              uuid.isNotEmpty &&
              (liveSid == uuid || liveCid == uuid)) ||
          (callId.isEmpty && (uuid == null || uuid.isEmpty));
      if (isSameCall) {
        log('[CallKit] Ignored duplicate accept for live 1:1 call callId=$callId uuid=$uuid');
        return;
      }
      await live.endCall(type: 'switchFromSystemUi');
    }

    log('Incoming call accepted: $extra');

    final String resolvedCallerId = (extra['callerId'] ??
                extra['caller_id'] ??
                extra['remoteUserId'] ??
                extra['user_id'] ??
                extra['userId'])
            ?.toString() ??
        '';

    final String resolvedCallerName =
        (extra['callerName'] ?? extra['caller_name'] ?? extra['name'])
                ?.toString() ??
            '';

    final dynamic resolvedProfileImage = extra['profileImage'] ??
        extra['callerProfileImage'] ??
        extra['caller_profile_image'] ??
        extra['avatar'];

    final bool resolvedIsVideo = extra['isVideo'] == 'true' ||
        extra['isVideo'] == true ||
        extra['is_video'] == 'true' ||
        extra['is_video'] == true ||
        extra['type'] == 1 ||
        extra['type'] == '1';

    final dynamic resolvedOffer = CallKitService.decodeOffer(
            extra['sdpOfferCompressed'] ??
                extra['sdpOfferCompressed_string']) ??
        extra['sdpOffer'] ??
        extra['offer'];

    if (uuid != null && uuid.isNotEmpty) {
      unawaited(
          CallPlatform.instance.markCallKitConnected(uuid).catchError((_) {}));
    }

    final args = incomingCallArgs(
      callerId: resolvedCallerId,
      callId: callId,
      sessionId: uuid,
      isVideo: resolvedIsVideo,
      callerName: resolvedCallerName,
      profileImage: resolvedProfileImage,
      offer: resolvedOffer,
      fromCallKit: true,
    );

    if (Get.currentRoute == Routes.callScreen ||
        Get.currentRoute == Routes.Splash ||
        Get.currentRoute.isEmpty) {
      Get.offNamed(Routes.callScreen,
          arguments: args, preventDuplicates: false);
    } else {
      Get.toNamed(Routes.callScreen, arguments: args);
    }
  };

  callKit.onDeclineCall = (callId, extra, uuid) async {
    final String declinedId = (callId.isNotEmpty
            ? callId
            : (extra['callId'] ?? extra['call_id'] ?? ''))
        .toString();
    final live1to1 = _liveCall();
    if (live1to1 != null &&
        declinedId.isNotEmpty &&
        live1to1.waitingCall.value?.callId == declinedId) {
      live1to1.declineWaitingCall();
      return;
    }
    final liveGroup = _liveGroupCall();
    if (liveGroup != null &&
        declinedId.isNotEmpty &&
        liveGroup.waitingCall.value?['callId']?.toString() == declinedId) {
      liveGroup.declineWaitingCall();
      return;
    }

    if (_isGroupCall(extra)) {
      final String effectiveCallId = (callId.isNotEmpty
              ? callId
              : (extra['callId'] ?? extra['call_id'] ?? ''))
          .toString();
      final String effectiveGroupId =
          (extra['groupId'] ?? extra['group_id'] ?? '').toString();
      if (effectiveCallId.isNotEmpty && effectiveGroupId.isNotEmpty) {
        await Socket_GroupCallService.instance
            .rejectGroupCall(effectiveCallId, effectiveGroupId);
      } else if (effectiveCallId.isNotEmpty) {
        await rejectCallViaRest(
          effectiveCallId,
          callerId: (extra['callerId'] ?? extra['caller_id'] ?? '').toString(),
          uuid: uuid,
        );
      }
      return;
    }

    final String resolvedCallerId = (extra['callerId'] ??
                extra['caller_id'] ??
                extra['remoteUserId'] ??
                extra['user_id'] ??
                extra['userId'])
            ?.toString() ??
        '';

    final String effectiveCallId = (callId.isNotEmpty
            ? callId
            : (extra['callId'] ?? extra['call_id'] ?? ''))
        .toString();

    final s = SignallingService.instance.socket;
    if (s != null && s.connected) {
      s.emit(
        'rejectCall',
        rejectCallPayload(
          callId: effectiveCallId,
          callerId: resolvedCallerId,
        ),
      );
    } else {
      await rejectCallViaRest(
        effectiveCallId,
        callerId: resolvedCallerId,
        uuid: uuid,
      );
    }
  };

  callKit.onEndCall = (callId, extra, uuid) => handleSystemEndCall(
        callId: callId,
        uuid: uuid,
        extra: extra,
      );

  callKit.onTimeoutCall = (callId, extra, uuid) async {
    log('Incoming call timed out: $callId');
  };

  callKit.onMuteChanged = (id, muted) {
    final CallingController? live = _liveCall();
    if (live != null) {
      live.setMutedFromSystem(muted);
      return;
    }
    _liveGroupCall()?.setMutedFromSystem(muted);
  };

  CallKitService.onRecentsCallback = (String handle, bool isVideo) async {
    log('[CallKit] onRecentsCallback handle=$handle isVideo=$isVideo');
    if (handle.isEmpty) return true;

    final String myId =
        (Global.storageServices.get(PrefConst.userId) ?? '').toString();
    final BuildContext? context = Get.context;
    if (myId.isEmpty || context == null) {
      log('[CallKit] onRecentsCallback deferred: myIdEmpty=${myId.isEmpty} contextNull=${context == null}');
      return false;
    }

    unawaited(ContactNameResolver.instance.ensureLoadedForBackground());
    try {
      await SignallingService.instance.ensureConnected();
    } catch (_) {}

    final mapping = await CallKitService.lookupHandleMapping(handle);

    if (handle.startsWith('group:') || mapping?['isGroup'] == true) {
      final groupId = handle.startsWith('group:')
          ? handle.substring(6).trim()
          : (mapping?['groupId'] ?? '').toString().trim();
      final groupName = (mapping?['groupName'] ?? '').toString().trim();
      final groupProfile = (mapping?['profileImage'] ?? '').toString().trim();
      if (groupId.isNotEmpty) {
        await GroupCallService.instance.startGroupCall(
          context,
          groupId: groupId,
          groupName: groupName.isNotEmpty ? groupName : 'Group Call',
          groupProfile: groupProfile.isNotEmpty ? groupProfile : null,
          isVideo: isVideo,
        );
      }
      return true;
    }

    String remoteUserId = (mapping?['userId'] ?? '').toString().trim();
    String resolvedPhone = (mapping?['phone'] ?? '').toString().trim();
    String dbName = (mapping?['dbName'] ?? '').toString().trim();
    String? callerProfile = (mapping?['profileImage'] ?? '').toString().trim();
    if (callerProfile.isEmpty) callerProfile = null;

    if (resolvedPhone.isEmpty &&
        RegExp(r'^\+?[0-9\s\-()]{7,18}$').hasMatch(handle)) {
      resolvedPhone = handle;
    }

    try {
      final ContactController cc = ContactController.instance;
      final match = cc.allUserProfileData.firstWhereOrNull((u) {
        final uid = u.userId?.toString() ?? '';
        if (uid.isNotEmpty && (uid == handle || uid == remoteUserId)) {
          return true;
        }
        return PhoneNormalizer.numbersMatch(u.mobileNo, handle) ||
            (resolvedPhone.isNotEmpty &&
                PhoneNormalizer.numbersMatch(u.mobileNo, resolvedPhone));
      });
      if (match != null) {
        remoteUserId = match.userId?.toString() ?? remoteUserId;
        if ((match.mobileNo ?? '').trim().isNotEmpty) {
          resolvedPhone = match.mobileNo!.trim();
        }
        if ((match.name ?? '').trim().isNotEmpty) {
          dbName = match.name!.trim();
        }
        if ((match.profileImage ?? '').trim().isNotEmpty) {
          callerProfile = match.profileImage!.trim();
        }
      }
    } catch (e) {
      log('[CallKit] onRecentsCallback contact resolution error: $e');
    }

    if (remoteUserId.isEmpty) {
      remoteUserId = handle;
    }

    final resolvedName = ContactNameResolver.instance.resolve(
      phone: resolvedPhone,
      dbName: dbName,
      fallback: PhoneNormalizer.formatDisplay(
        resolvedPhone.isNotEmpty ? resolvedPhone : handle,
      ),
    );

    await CallService().startOutGoingCall(
      context,
      callerId: myId,
      remoteUserId: remoteUserId,
      is_video: isVideo,
      callerName: resolvedName,
      callerProfile: callerProfile,
      phoneNumber: resolvedPhone.isNotEmpty ? resolvedPhone : handle,
    );
    return true;
  };

  if (!kIsWeb && (Platform.isIOS || Platform.isAndroid)) {
    const MethodChannel('com.fgtracker.audio_route')
        .setMethodCallHandler((call) async {
      if (call.method == 'onCallKitMuteChanged') {
        final bool muted = call.arguments?['muted'] == true;
        final CallingController? live = _liveCall();
        if (live != null) {
          live.setMutedFromSystem(muted);
        } else {
          _liveGroupCall()?.setMutedFromSystem(muted);
        }
      } else if (call.method == 'onCallKitHoldChanged') {
        final bool held = call.arguments?['held'] == true;
        final CallingController? live = _liveCall();
        if (live != null) {
          live.setOnHoldFromSystem(held);
        } else {
          _liveGroupCall()?.setOnHoldFromSystem(held);
        }
      } else if (call.method == 'onNativeCallHoldChanged') {
        final bool held = call.arguments?['held'] == true;
        final CallingController? live = _liveCall();
        if (live != null) {
          live.setNativeInterruptionHold(held);
        } else {
          _liveGroupCall()?.setNativeInterruptionHold(held);
        }
      }
      return null;
    });
  }

  CallAudioRouteController.onSystemInterruptionChanged = (bool interrupted) {
    if (!kIsWeb && Platform.isAndroid) {
      final CallingController? live = _liveCall();
      if (live != null) {
        live.setAudioFocusHold(interrupted);
      } else {
        _liveGroupCall()?.setAudioFocusHold(interrupted);
      }
    }
  };

  // Clears stale ringing calls on start / resume. `null` (unknown, offline)
  // never dismisses anything (BUG-CALL-10, BUG-CALL-24).
  callKit.getCallStatus = (callId) => CallRepo.fetchCallStatus(callId);

  // Upload comes in Phase 3 (needs a backend endpoint, BUG-CALL-11).
  // Never log the token itself.
  callKit.onVoipToken = (token) async {
    if (kDebugMode) log('[CALL] VoIP token updated (length ${token.length})');
    // Upload every new token (BUG-CALL-11); OtpController is not touched.
    if (Platform.isIOS)
      await VoipTokenUploader.instance.upload(token, force: true);
  };

  // Hang-up push for the live call (its socket `callEnded` may be lost).
  callKit.onRemoteEndPush = (String sessionId, String callId) {
    final CallingController? live = _liveCall();
    if (live != null) {
      live.onRemoteEndHint(sessionId: sessionId, callId: callId);
    } else {
      _liveGroupCall()?.onRemoteEndHint(sessionId: sessionId, callId: callId);
    }
  };

  // Second call while in a call: waiting banner, not the system UI.
  callKit.isInCall = () => _liveCall() != null || _liveGroupCall() != null;
  callKit.onCallWaiting = (Map<String, dynamic> data) {
    final CallingController? live = _liveCall();
    if (live != null) {
      live.showWaitingCall(data);
    } else {
      _liveGroupCall()?.showWaitingCall(data);
    }
  };

  // Lock screen / CallKit / headset mute and hold (BUG-CALL-12).
  callKit.onMuteChanged = (String id, bool muted) {
    final CallingController? live = _liveCall();
    if (live != null) {
      live.setMutedFromSystem(muted);
    } else {
      _liveGroupCall()?.setMutedFromSystem(muted);
    }
  };
  callKit.onHoldChanged = (String id, bool held) {
    final CallingController? live = _liveCall();
    if (live != null) {
      live.setOnHoldFromSystem(held);
    } else {
      _liveGroupCall()?.setOnHoldFromSystem(held);
    }
  };

  // "Call back" on the missed-call notification.
  callKit.onCallback = (Map<String, dynamic> extra) async {
    final String callerId =
        (extra['callerId'] ?? extra['caller_id'] ?? '').toString();
    final BuildContext? ctx = Get.context;
    if (callerId.isEmpty || ctx == null) return;
    final String me = Global.storageServices.get(PrefConst.userId).toString();
    await CallService().startOutGoingCall(
      ctx,
      callerId: me,
      remoteUserId: callerId,
      is_video: extra['isVideo']?.toString() == 'true',
      callerName: extra['callerName'],
      callerProfile: extra['callerProfileImage']?.toString(),
    );
  };
}

/// The live 1:1 call, if any.
CallingController? _liveCall() {
  if (!Get.isRegistered<CallingController>()) return null;
  final CallingController c = Get.find<CallingController>();
  return c.isCallLive ? c : null;
}

/// The live group call, if any.
GroupCallingController? _liveGroupCall() {
  if (!Get.isRegistered<GroupCallingController>()) return null;
  final GroupCallingController g = Get.find<GroupCallingController>();
  return g.isCallLive ? g : null;
}

/// "End" pressed in the system call UI (iOS CallKit, Android call
/// notification).
///
/// Always ends the call, also while it is still connecting (BUG-CALL-09:
/// it used to be ignored then, leaving a ghost call). The only `End` that is
/// ignored is the one Android fires when the app itself releases the Telecom
/// call after accept (audio handover); that one is not a user action.
Future<void> handleSystemEndCall({
  required String callId,
  String? uuid,
  Map<String, dynamic> extra = const <String, dynamic>{},
}) async {
  final bool isGroup = _isGroupCall(extra) || _liveGroupCall() != null;
  if (isGroup) {
    final GroupCallingController? gCtrl = _liveGroupCall();
    if (gCtrl != null) {
      final Set<String> gIds = <String>{
        callId,
        if (uuid != null) uuid,
        extra['sessionId']?.toString() ?? '',
        extra['session_id']?.toString() ?? '',
        gCtrl.callId?.toString() ?? '',
      }..removeWhere((String id) => id.isEmpty || id == 'null');

      if (extra['direction'] == 'outgoing' && gCtrl.isCallLive) {
        log('[CALL] system End ignored: active outgoing group call');
        return;
      }
      if (gIds.any(CallKitService.isAudioHandoverActive)) {
        log('[CALL] system End ignored: audio handover of group call');
        return;
      }
      await gCtrl.endCall();
      return;
    }

    final String effectiveCallId = (callId.isNotEmpty
            ? callId
            : (extra['callId'] ?? extra['call_id'] ?? ''))
        .toString();
    final String effectiveGroupId =
        (extra['groupId'] ?? extra['group_id'] ?? '').toString();
    if (effectiveCallId.isNotEmpty && effectiveGroupId.isNotEmpty) {
      await Socket_GroupCallService.instance
          .rejectGroupCall(effectiveCallId, effectiveGroupId);
    } else if (effectiveCallId.isNotEmpty) {
      await rejectCallViaRest(effectiveCallId);
    }
    return;
  }

  if (!Get.isRegistered<CallingController>()) {
    final String resolvedCallerId = (extra['callerId'] ??
                extra['caller_id'] ??
                extra['remoteUserId'] ??
                extra['user_id'] ??
                extra['userId'])
            ?.toString() ??
        '';
    final s = SignallingService.instance.socket;
    if (s != null && s.connected) {
      s.emit(
        'rejectCall',
        rejectCallPayload(
          callId: callId,
          callerId: resolvedCallerId,
        ),
      );
      s.emit(
        'endCall',
        {
          'callId': callId,
          'to': resolvedCallerId,
          'remoteUserId': resolvedCallerId,
          'sessionId': uuid ?? extra['sessionId'],
        },
      );
    }
    await rejectCallViaRest(callId);
    await endCallViaRest(callId, targetUserId: resolvedCallerId);
    return;
  }
  final CallingController ctrl = Get.find<CallingController>();

  final Set<String> ids = <String>{
    callId,
    if (uuid != null) uuid,
    extra['sessionId']?.toString() ?? '',
    extra['session_id']?.toString() ?? '',
    extra['callId']?.toString() ?? '',
    extra['call_id']?.toString() ?? '',
  }..removeWhere((String id) => id.isEmpty || id == 'null');

  // If this system End event matches the waiting call (User C), decline ONLY the
  // waiting call and never touch the ongoing active call (User A <-> User B).
  final WaitingCall? waiting = ctrl.waitingCall.value;
  if (waiting != null && ids.isNotEmpty) {
    final Set<String> waitingIds = <String>{
      waiting.callId,
      if (waiting.sessionId != null && waiting.sessionId!.isNotEmpty)
        waiting.sessionId!,
    };
    if (ids.any(waitingIds.contains)) {
      log('[CALL] system End matched waiting call ${waiting.callId}; declining waiting call only');
      ctrl.declineWaitingCall();
      return;
    }
  }

  // If we have an active call with known IDs and the system End event carries
  // identifiers for a DIFFERENT call, ignore it so we never drop the active call.
  if (ctrl.isCallLive && ids.isNotEmpty) {
    final Set<String> activeIds = <String>{
      if (ctrl.callId != null &&
          ctrl.callId.toString().isNotEmpty &&
          ctrl.callId.toString() != 'null')
        ctrl.callId.toString(),
      if (ctrl.args['sessionId'] != null &&
          ctrl.args['sessionId'].toString().isNotEmpty &&
          ctrl.args['sessionId'].toString() != 'null')
        ctrl.args['sessionId'].toString(),
    };
    if (activeIds.isNotEmpty && !ids.any(activeIds.contains)) {
      log('[CALL] system End ignored: event ids=$ids do not match active call=$activeIds');
      return;
    }
  }

  final Set<String> handoverIds = <String>{
    ...ids,
    if (ctrl.callId != null) ctrl.callId.toString(),
  }..removeWhere((String id) => id.isEmpty || id == 'null');

  if (extra['direction'] == 'outgoing' && ctrl.isCallLive) {
    log('[CALL] system End ignored: active outgoing call');
    return;
  }

  if (handoverIds.any(CallKitService.isAudioHandoverActive)) {
    log('[CALL] system End ignored: audio handover of this call');
    return;
  }
  await ctrl.endCall(type: 'callkit');
}

Future<void> endCallViaRest(dynamic callId, {String? targetUserId}) async {
  if (callId == null ||
      callId.toString().isEmpty ||
      callId.toString() == 'null') return;
  final String cid = callId.toString();
  try {
    final shared = await SharedPreferences.getInstance();
    final token = shared.getString(PrefConst.STORAGE_USER_TOKEN_KEY) ?? '';
    if (token.isEmpty) return;

    final url =
        Uri.parse('${ConstRes.aBaseUrl}callRejected?callId=$cid&reason=ended');
    unawaited(http
        .get(
          url,
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 5))
        .catchError((e) {
          log('REST endCall error: $e');
          return http.Response('', 500);
        }));

    if (targetUserId != null && targetUserId.isNotEmpty) {
      unawaited(CallRepo.updateCallingStatus(
        callId: cid,
        remoteUserId: targetUserId,
        callingStatus: "ended",
      ).catchError((_) {}));
    }
  } catch (e) {
    log('REST endCall error: $e');
  }
}

Future<void> rejectCallViaRest(
  String callId, {
  String? callerId,
  String? uuid,
  String? reason,
}) async {
  try {
    final shared = await SharedPreferences.getInstance();
    final token = shared.getString(PrefConst.STORAGE_USER_TOKEN_KEY) ?? '';
    final myUserId = shared.getString(PrefConst.userId) ?? '';

    final queryParams = <String, String>{
      'callId': callId,
      'reason': reason ?? 'declined',
      if (myUserId.isNotEmpty) 'userId': myUserId,
      if (callerId != null && callerId.isNotEmpty) 'callerId': callerId,
      if (uuid != null && uuid.isNotEmpty) 'sessionId': uuid,
    };
    final uri = Uri.parse('${ConstRes.aBaseUrl}callRejected')
        .replace(queryParameters: queryParams);
    final response = await http.get(
      uri,
      headers: {
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    ).timeout(const Duration(seconds: 10));

    log('REST reject status: ${response.statusCode}');
  } catch (e) {
    log('REST reject error: $e');
  }
}

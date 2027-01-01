import 'dart:async';
import 'package:fgtracker/app/Data/Services/CallStateTracker.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_platform.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import '../../../routes/app_pages.dart';

class GroupIncomingCallController extends GetxController {
  final args = Get.arguments;

  late String groupId;
  late String groupName;
  late String callerName;
  String? groupProfile;
  String? callerProfileImage;
  late int activeMemberCount;
  late int totalMemberCount;
  late bool isVideo;
  String? callId;
  String? callerId;
  bool isEscalated = false;
  RxBool isMuted = false.obs;
  Timer? _ringTimeoutTimer;

  @override
  void onInit() {
    super.onInit();
    final safeArgs = args is Map ? Map<String, dynamic>.from(args as Map) : const <String, dynamic>{};

    groupId = safeArgs["groupId"]?.toString() ?? "";
    groupName = safeArgs["groupName"]?.toString() ?? "Unknown Group";
    final dbCallerName =
        (safeArgs["callerName"] ?? safeArgs["name"] ?? appL10n.call_unknownUser)
            .toString();
    final callerPhone = (safeArgs["callerPhone"] ??
            safeArgs["phone"] ??
            safeArgs["mobileNo"] ??
            safeArgs["MobileNo"] ??
            "")
        .toString();
    callerName = ContactNameResolver.instance.resolve(
      phone: callerPhone,
      dbName: dbCallerName,
      fallback: appL10n.call_unknownUser,
    );
    groupProfile = safeArgs["groupProfile"]?.toString();
    callerProfileImage =
        (safeArgs["callerProfileImage"] ?? safeArgs["profileImage"] ?? groupProfile)
            ?.toString();
    activeMemberCount = int.tryParse((safeArgs["activeMemberCount"] ?? '1').toString()) ?? 1;
    totalMemberCount = int.tryParse((safeArgs["totalMemberCount"] ?? '0').toString()) ?? 0;
    final dynamic rawIsVideo = safeArgs["isVideo"];
    isVideo = rawIsVideo == true || rawIsVideo?.toString().toLowerCase() == 'true';
    callId = safeArgs["callId"]?.toString();
    callerId = safeArgs["callerId"]?.toString();
    isEscalated = GroupCallService.isEscalatedCallData(safeArgs);
    if (callerId != null && callerId!.isNotEmpty) {
      Socket_GroupCallService.instance.participantMeta[callerId!] = {
        "name": callerName,
        "profileImage": callerProfileImage ?? "",
        "isMuted": false,
      };
    }
    Socket_GroupCallService.instance.onCallEnded = () {
      _ringTimeoutTimer?.cancel();
      _stopRingtone();
      CallStateTracker.isIncomingCallScreenOpen = false;
      if (Get.currentRoute == Routes.groupIncomingCallScreen) {
        Get.back();
      }
    };
    _playRingtone();
    _ringTimeoutTimer?.cancel();
    _ringTimeoutTimer = Timer(const Duration(seconds: 45), () {
      _stopRingtone();
      CallStateTracker.isIncomingCallScreenOpen = false;
      if (Get.currentRoute == Routes.groupIncomingCallScreen) {
        Get.back();
      }
    });
  }

  void _playRingtone() {
    try {
      FlutterRingtonePlayer().play(
        asAlarm: false,
        fromAsset: Assets.music.incomingCall,
        looping: true,
        volume: 1.0,
      );
    } catch (_) {
      try {
        FlutterRingtonePlayer().playRingtone(
          asAlarm: false,
          looping: true,
          volume: 1.0,
        );
      } catch (_) {}
    }
  }

  void _stopRingtone() {
    try {
      CallPlatform.instance.stopRingtone();
    } catch (_) {}
    try {
      FlutterRingtonePlayer().stop();
    } catch (_) {}
  }

  void joinCall() {
    _stopRingtone();
    CallStateTracker.isIncomingCallScreenOpen = false;
    if (!GroupCallService.canAllowGroupCallScreen(args)) {
      GroupCallService.showComingSoon();
      Get.back();
      return;
    }
    Get.offNamed(
      Routes.groupCallingScreen,
      arguments: {
        "groupId": groupId,
        "groupName": groupName,
        "groupProfile": groupProfile ?? callerProfileImage,
        "callerId": callerId,
        "callerName": callerName,
        "callerProfileImage": callerProfileImage,
        "isVideo": isVideo,
        "memberCount": totalMemberCount,
        "callId": callId,
        "callType": isEscalated ? "escalated" : "incoming",
        "isEscalated": isEscalated,
        "initialMuted": isMuted.value,
      },
    );
  }

  void declineCall() {
    _ringTimeoutTimer?.cancel();
    _stopRingtone();
    CallStateTracker.isIncomingCallScreenOpen = false;
    if (callId != null && callId!.isNotEmpty) {
      Socket_GroupCallService.instance.rejectGroupCall(callId!, groupId);
    }
    if (Get.currentRoute == Routes.groupIncomingCallScreen) {
      Get.back();
    }
  }

  void toggleMute() {
    isMuted.value = !isMuted.value;
  }

  @override
  void onClose() {
    _ringTimeoutTimer?.cancel();
    _stopRingtone();
    Socket_GroupCallService.instance.onCallEnded = null;
    CallStateTracker.isIncomingCallScreenOpen = false;
    super.onClose();
  }
}

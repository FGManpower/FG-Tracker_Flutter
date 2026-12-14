import 'dart:convert';

import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_permissions.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

class GroupCallService {
  static final GroupCallService instance = GroupCallService._internal();
  GroupCallService._internal();

  /// Master switch for STARTING standalone outgoing group calls from Group Chat / tabs.
  /// Escalated 1-to-1 calls ("Add person") and explicit call links remain allowed.
  static const bool isGroupCallEnabled = false;

  static bool _isTruthyFlag(dynamic val) =>
      val == true || val?.toString().trim().toLowerCase() == 'true';

  /// Returns true when the payload or navigation arguments represent a 1-to-1
  /// call escalated to multi-party or an explicit call link session.
  static bool isEscalatedCallData(dynamic raw) {
    if (raw is! Map) return false;
    if (_isTruthyFlag(raw['isEscalated']) ||
        _isTruthyFlag(raw['is_escalated']) ||
        _isTruthyFlag(raw['isCallLink']) ||
        _isTruthyFlag(raw['is_call_link'])) {
      return true;
    }
    final String callType =
        (raw['callType'] ?? raw['call_type'] ?? '').toString().trim().toLowerCase();
    if (callType == 'escalated' || callType == 'escalated_group') {
      return true;
    }
    final nested = raw['callData'] ?? raw['extra'];
    if (nested is Map) {
      return isEscalatedCallData(nested);
    }
    if (nested is String && nested.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(nested);
        if (decoded is Map) return isEscalatedCallData(decoded);
      } catch (_) {}
    }
    return false;
  }

  /// True when group-call UI / signaling should proceed (either standalone
  /// group calling is enabled or this session was escalated from a 1-to-1 call).
  static bool canAllowGroupCallScreen(dynamic raw) =>
      isGroupCallEnabled || isEscalatedCallData(raw);

  /// Shared "Coming soon" feedback for disabled standalone group call buttons.
  static void showComingSoon() {
    Utils().fluttertoast(appL10n.call_groupCallComingSoon);
  }

  Future<void> startGroupCall(
      BuildContext context, {
        required String groupId,
        required String groupName,
        required bool isVideo,
        String? groupProfile,
        int? memberCount,
      }) async {
    if (!isGroupCallEnabled) {
      showComingSoon();
      return;
    }

    final CallPermResult perm =
        await CallPermissionFlow().beforeCall(video: isVideo, incoming: false);
    if (!perm.proceed) return;

    Get.toNamed(
      Routes.groupCallingScreen,
      arguments: {
        "groupId": groupId,
        "groupName": groupName,
        "groupProfile": groupProfile,
        "isVideo": perm.video,
        "memberCount": memberCount ?? 0,
        "callType": "outgoing",
      },
    );
  }
}

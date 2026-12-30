import 'package:fgtracker/app/Core/util/chat_navigation.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/Notification/Controller/Notification_Controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';

import 'dart:convert';
import 'package:fgtracker/app/modules/mediaStream/Views/contact_profile_screen.dart';
import 'package:fgtracker/app/modules/call/Views/call_recent_calls_tab.dart';
import '../../call/Controller/call_controller.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Services/NotificationServices.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_history_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_trial_details_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/view_attendance_sheet.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_notification_card.dart';
import 'package:fgtracker/app/modules/call/widget/group_call_parity_sheets.dart';
import '../../Messages/widgets/chat_history_widgets.dart'
    show ChatRefreshFailedBar;

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late final NotificationController controller;

  final Color bgColor = const Color(0xffFFFFFF);
  final Color textDark = const Color(0xff17142B);
  final Color primaryPurple = const Color(0xff4F2BFF);

  @override
  void initState() {
    super.initState();

    controller = Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : Get.put(NotificationController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.refreshNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryPurple,
      body: Column(
        children: [
          _buildPurpleHeader(context),
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
              ),
              child: Obx(() {
                // Skeleton only when there is nothing to show yet: cached /
                // earlier notifications stay visible while refreshing (doc 07).
                if (controller.isLoading.value &&
                    controller.filteredNotifications.isEmpty) {
                  return const _NotificationSkeletonList();
                }

                if (controller.responseError.value.isNotEmpty &&
                    controller.filteredNotifications.isEmpty) {
                  return LostinternetConnection(
                    retry: controller.refreshNotifications,
                    messgae: controller.responseError.value,
                  );
                }

                if (controller.filteredNotifications.isEmpty) {
                  return RefreshIndicator(
                    color: primaryPurple,
                    onRefresh: controller.refreshNotifications,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 300.h,
                          child: _emptyWidget(),
                        ),
                      ],
                    ),
                  );
                }

                final list = RefreshIndicator(
                  color: primaryPurple,
                  onRefresh: controller.refreshNotifications,
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: controller.filteredNotifications.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      color: Color(0xffF0EFF5),
                    ),
                    itemBuilder: (context, index) {
                      final item = controller.filteredNotifications[index];
                      return _buildNotificationCard(item);
                    },
                  ),
                );
                if (!controller.refreshFailed.value) return list;
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
                      child: ChatRefreshFailedBar(
                        visible: true,
                        onRetry: controller.refreshNotifications,
                      ),
                    ),
                    Expanded(child: list),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurpleHeader(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
        child: Row(
          children: [
            AppBackButton(
              onTap: () => Navigator.pop(context),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                context.l10n.notifications_title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            Obx(() {
              final hideClear = (controller.isLoading.value &&
                      controller.filteredNotifications.isEmpty) ||
                  (controller.responseError.value.isNotEmpty &&
                      controller.filteredNotifications.isEmpty);
              if (hideClear) return const SizedBox.shrink();
              return Material(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12.r),
                child: InkWell(
                  onTap: () async {
                    await controller.clearAllNotifications();
                    controller.selectedFilter.value = "all";
                    controller.applyFilter();
                  },
                  borderRadius: BorderRadius.circular(12.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                          size: 16.sp,
                        ),
                        SizedBox(width: 5.w),
                        const Text(
                          'Clear all',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(dynamic item) {
    final data = item?.data;
    final String screenName = data?["screen_name"]?.toString() ?? "";
    final String itemType = item?.type?.toString() ?? "";

    final bool isUnread = item?.isRead == false;

    // Call check condition (exclude scheduledCallReminder which opens the schedule sheet)
    final bool isCallType = screenName != "scheduledCallReminder" &&
        (itemType.contains("call") ||
            screenName.toLowerCase().contains("call") ||
            screenName == "incomingCall" ||
            screenName == "groupCall" ||
            itemType == "missed_call" ||
            itemType == "voice_call" ||
            itemType == "video_call" ||
            itemType == "group_call");

    IconData leadingIcon = Icons.notifications_none_rounded;
    Color iconColor = isUnread ? primaryPurple : const Color(0xff3B3753);
    Color iconBgColor =
        isUnread ? const Color(0xffEEEAFF) : const Color(0xffF3F2F8);
    String? profileImage;

    if (screenName == "chatScreen" || itemType == "chat") {
      leadingIcon = Icons.chat_bubble_outline_rounded;
      iconColor = isUnread ? primaryPurple : const Color(0xff3B3753);
      iconBgColor =
          isUnread ? const Color(0xffEEEAFF) : const Color(0xffF3F2F8);

      final memberData = data?["memberData"];
      if (memberData is Map) {
        profileImage = memberData["ProfileImage"]?.toString() ??
            memberData["profileImage"]?.toString();
      }
    } else if (screenName == "groupChatScreen" && !isCallType) {
      leadingIcon = Icons.people_alt_outlined;
      iconColor = isUnread ? primaryPurple : const Color(0xff3B3753);
      iconBgColor =
          isUnread ? const Color(0xffEEEAFF) : const Color(0xffF3F2F8);

      profileImage = data?["groupImage"]?.toString() ??
          data?["groupData"]?["groupImage"]?.toString() ??
          data?["groupData"]?["profileImage"]?.toString();
    } else if (isCallType) {
      leadingIcon = itemType.contains("missed")
          ? Icons.phone_missed_rounded
          : (screenName.contains("group") || itemType.contains("group"))
              ? Icons.phone_in_talk_rounded
              : Icons.phone_callback_rounded;

      iconColor = const Color(0xffFF8C00);
      iconBgColor = const Color(0xffFF8C00).withOpacity(0.1);

      dynamic callData = data?["callData"];
      if (callData is String && callData.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(callData);
          if (decoded is Map) {
            callData = decoded;
          }
        } catch (_) {}
      }

      if (callData is Map) {
        profileImage = callData["caller_profile_image"]?.toString() ??
            callData["callerProfileImage"]?.toString() ??
            callData["callerImage"]?.toString() ??
            callData["caller_image"]?.toString() ??
            callData["profile_image"]?.toString() ??
            callData["profileImage"]?.toString() ??
            callData["avatar"]?.toString();
      } else {
        profileImage = data?["caller_profile_image"]?.toString() ??
            data?["callerProfileImage"]?.toString() ??
            data?["callerImage"]?.toString() ??
            data?["caller_image"]?.toString() ??
            data?["groupImage"]?.toString() ??
            data?["group_image"]?.toString() ??
            data?["profile_image"]?.toString() ??
            data?["profileImage"]?.toString() ??
            data?["avatar"]?.toString();
      }
    }

    if (profileImage != null) {
      profileImage = profileImage.trim();
      if (profileImage.isEmpty || profileImage == "null") {
        profileImage = null;
      }
    }

    return GestureDetector(
      onTap: () async {
        // <-- async banaya
        try {
          if (item.id != null && isUnread) {
            controller.markAsRead(item.id!);

            await Future.delayed(const Duration(milliseconds: 200));
          }

          final notificationData = item.data;

          if (isCallType) {
            // 1. Decode nested callData if it's a Map or JSON String
            Map<String, dynamic> callDataMap = {};
            final rawCallData = notificationData?["callData"];
            if (rawCallData is Map) {
              callDataMap = Map<String, dynamic>.from(rawCallData);
            } else if (rawCallData is String && rawCallData.trim().isNotEmpty) {
              try {
                final decoded = jsonDecode(rawCallData);
                if (decoded is Map) {
                  callDataMap = Map<String, dynamic>.from(decoded);
                }
              } catch (_) {}
            }

            // 2. Extract callId from all possible keys
            String callId = (notificationData?["callId"] ??
                    notificationData?["call_id"] ??
                    notificationData?["callID"] ??
                    callDataMap["callId"] ??
                    callDataMap["call_id"] ??
                    callDataMap["callID"] ??
                    callDataMap["sessionId"] ??
                    callDataMap["session_id"] ??
                    notificationData?["sessionId"] ??
                    notificationData?["session_id"] ??
                    notificationData?["id"] ??
                    callDataMap["id"] ??
                    "")
                .toString()
                .trim();

            if (callId == "null") callId = "";

            // If callId is pure digits, prepend 'call_' to match backend format (call_9700)
            if (callId.isNotEmpty && RegExp(r'^\d+$').hasMatch(callId)) {
              callId = "call_$callId";
            }

            // 3. Determine if this is a group call
            final bool isGroup = itemType.contains("group") ||
                screenName.toLowerCase().contains("group") ||
                notificationData?["isGroup"] == true ||
                notificationData?["isGroup"] == "true" ||
                callDataMap["isGroup"] == true ||
                callDataMap["isGroup"] == "true" ||
                (item.groupId != null && item.groupId != 0) ||
                callDataMap["groupId"] != null;

            final String groupId = (item.groupId ??
                    notificationData?["groupId"] ??
                    notificationData?["group_id"] ??
                    callDataMap["groupId"] ??
                    callDataMap["group_id"] ??
                    "")
                .toString()
                .trim();

            final String groupName = (notificationData?["groupName"] ??
                    notificationData?["group_name"] ??
                    callDataMap["groupName"] ??
                    callDataMap["name"] ??
                    item.title ??
                    "Group")
                .toString()
                .trim();

            final String? groupAvatar =
                notificationData?["groupImage"]?.toString() ??
                    notificationData?["group_image"]?.toString() ??
                    notificationData?["groupAvatar"]?.toString() ??
                    callDataMap["groupImage"]?.toString() ??
                    callDataMap["avatar"]?.toString();

            // 4. Contact data for 1-to-1 call
            final String callerName = (callDataMap["callerName"] ??
                    callDataMap["name"] ??
                    notificationData?["callerName"] ??
                    notificationData?["name"] ??
                    item.title ??
                    "User")
                .toString()
                .trim();

            final String callerPhone = (callDataMap["mobileNo"] ??
                    callDataMap["phone"] ??
                    notificationData?["mobileNo"] ??
                    notificationData?["phone"] ??
                    "")
                .toString()
                .trim();

            final int callerId = int.tryParse(
                  (callDataMap["callerId"] ??
                          notificationData?["callerId"] ??
                          notificationData?["senderId"] ??
                          item.senderId ??
                          "0")
                      .toString(),
                ) ??
                0;

            final String? callerAvatar = profileImage ??
                callDataMap["caller_profile_image"]?.toString() ??
                callDataMap["callerProfileImage"]?.toString() ??
                callDataMap["callerImage"]?.toString() ??
                callDataMap["caller_image"]?.toString() ??
                callDataMap["profile_image"]?.toString() ??
                callDataMap["profileImage"]?.toString() ??
                callDataMap["avatar"]?.toString() ??
                notificationData?["caller_profile_image"]?.toString() ??
                notificationData?["callerProfileImage"]?.toString() ??
                notificationData?["profile_image"]?.toString() ??
                notificationData?["profileImage"]?.toString() ??
                notificationData?["avatar"]?.toString();

            // If callId is present, navigate directly to Call Detail screen
            // which triggers: /getCallDetail?callId=$callId
            if (callId.isNotEmpty) {
              Get.to(
                () => ContactProfileScreen(
                  isGroup: isGroup,
                  groupId: groupId.isNotEmpty ? groupId : null,
                  groupName: isGroup ? groupName : null,
                  groupAvatar: groupAvatar,
                  contactData: isGroup
                      ? null
                      : MemberData(
                          userId: callerId,
                          name: callerName,
                          mobileNo: callerPhone,
                          profileImage: callerAvatar,
                          isOnline: callDataMap["isOnline"] == true ||
                              callDataMap["isOnline"] == "true",
                        ),
                  callId: callId,
                ),
              );
              return;
            }

            // Fallback to Recent Calls list if no callId could be extracted
            if (!Get.isRegistered<CallController>()) {
              Get.put(CallController());
            }

            Get.to(
              () => Scaffold(
                backgroundColor: bgColor,
                appBar: AppBar(
                  elevation: 0,
                  centerTitle: false,
                  automaticallyImplyLeading: false,
                  backgroundColor: bgColor,
                  titleSpacing: 0,
                  title: Padding(
                    padding: EdgeInsets.only(left: 8.w),
                    child: Row(
                      children: [
                        AppBackButton(onTap: () => Get.back()),
                        SizedBox(width: 4.w),
                        Text(
                          appL10n.notifications_recentCalls,
                          style: TextStyle(
                            color: textDark,
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                body: const CallRecentCallsTab(),
              ),
            );
            return;
          }

          if (notificationData == null) {
            return;
          }

          final String notifModule = resolveNotificationModule({
            ...Map<String, dynamic>.from(notificationData),
            if ((notificationData["type"] ?? "").toString().isEmpty &&
                itemType.isNotEmpty)
              "type": itemType,
          });

          if (notifModule == "chat" ||
              notificationData["screen_name"] == "chatScreen") {
            MemberData? memberData;
            if (notificationData["memberData"] != null) {
              final raw = notificationData["memberData"];
              memberData = MemberData.fromJson(
                raw is String
                    ? jsonDecode(raw)
                    : Map<String, dynamic>.from(raw),
              );
            }
            String? candidatePeerId;
            for (final v in [
              notificationData["senderId"],
              notificationData["otherUserId"],
              notificationData["fromUserId"],
              notificationData["peerUserId"],
              notificationData["peerId"],
              notificationData["userId"],
              item.senderId,
            ]) {
              final s = v?.toString().trim();
              if (s != null && s.isNotEmpty && s != "null" && s != "0") {
                candidatePeerId = s;
                break;
              }
            }
            final int? chatId = int.tryParse(
              (notificationData["chatId"] ??
                          notificationData["conversationId"] ??
                          notificationData["privateChatId"] ??
                          item.chatId ??
                          item.conversationId ??
                          item.privateChatId ??
                          "")
                      .toString(),
            );
            if (memberData == null &&
                (candidatePeerId != null || (chatId != null && chatId > 0))) {
              memberData = MemberData(
                userId: candidatePeerId != null
                    ? int.tryParse(candidatePeerId)
                    : null,
                name: (notificationData["senderName"] ??
                        notificationData["otherUserName"] ??
                        item.title)
                    ?.toString(),
                profileImage: notificationData["senderAvatar"]?.toString(),
                chatId: chatId,
              );
            }
            if (memberData == null) {
              Get.toNamed(Routes.Home_Screen);
              return;
            }

            memberData.chatId = chatId ?? memberData.chatId;

            AppLog.d("Notification chatId => $chatId");
            await ChatNavigation.openPrivateChat({
              "userData": memberData,
              "groupName": "",
              "chatId": memberData.chatId,
              "type": "chatScreen",
              "chatType": "private",
            });
          } else if (notifModule == "group_chat" ||
              notificationData["screen_name"] == "groupChatScreen") {
            final groupId = int.tryParse(
              (item.groupId ??
                          notificationData["groupId"] ??
                          notificationData["group_id"] ??
                          notificationData["chatId"] ??
                          "")
                      .toString(),
            );

            if (groupId == null || groupId <= 0) {
              Get.toNamed(Routes.GroupsList);
              return;
            }

            await ChatNavigation.openGroupChat({
              "groupId": groupId.toString(),
              "groupName": notificationData["groupName"]?.toString() ?? "",
              "groupImage": notificationData["groupImage"]?.toString() ?? "",
            });
          } else if (notifModule == "attendance") {
            final pollId = int.tryParse((notificationData["pollId"] ??
                    notificationData["poll_id"] ??
                    notificationData["attendanceId"] ??
                    notificationData["attendance_id"] ??
                    "0")
                .toString());
            final groupId = int.tryParse(
                (item.groupId ?? notificationData["groupId"] ?? "0")
                    .toString());
            if (pollId != null && pollId > 0) {
              Get.to(() => ViewAttendanceSheet(pollId: pollId));
            } else if (groupId != null && groupId > 0) {
              Get.to(() => AttendanceHistoryScreen(
                    groupId: groupId,
                    groupName:
                        (notificationData["groupName"] ?? "").toString(),
                  ));
            } else {
              Get.to(() => const AttendanceTrialDetailsScreen());
            }
          } else if (screenName == "safetyDashboard" ||
              notificationData["module"]?.toString().toLowerCase() == "safe" ||
              itemType == "safe-zone-assigned" ||
              itemType == "safe-route-assigned" ||
              itemType.contains("safe_zone") ||
              itemType.contains("safe_route") ||
              itemType.startsWith("safe_") ||
              itemType.startsWith("safe-")) {
            SafeNotificationOverlay.openSafeScreenFromTap(
              Map<String, dynamic>.from(notificationData),
            );
          } else if (notifModule == "walkie" ||
              screenName == "group_walkie" ||
              screenName == "groupWalkie" ||
              screenName == "walkie" ||
              itemType.contains("walkie")) {
            final gid = (item.groupId ??
                    notificationData["groupId"] ??
                    notificationData["group_id"] ??
                    "")
                .toString();
            if (gid.isNotEmpty) {
              await firebaseNotificationServices.navigateToWalkieScreen(
                groupId: gid,
                groupName: (notificationData["groupName"] ??
                        notificationData["group_name"] ??
                        "Walkie-Talkie")
                    .toString(),
                speakerName: (notificationData["speakerName"] ??
                        notificationData["speaker_name"] ??
                        appL10n.walkie_someone)
                    .toString(),
                speakerImage: (notificationData["speakerImage"] ??
                        notificationData["speaker_image"] ??
                        "")
                    .toString(),
              );
            }
          } else if (notifModule == "group" ||
              screenName == "MemberPage" ||
              screenName == "memberScreen" ||
              notificationData["parameter_screen_name"] == "memberScreen") {
            Get.toNamed(Routes.Memberscreen, arguments: {
              "groupId": notificationData["groupId"] ?? item.groupId,
              "groupName": notificationData["groupName"],
              "isCreator": notificationData["isCreator"],
              "isActive": notificationData["isActive"],
            });
          } else if (notifModule == "sos" ||
              screenName == "SOSScreen" ||
              screenName == "sos" ||
              itemType.toLowerCase().contains("sos")) {
            Get.toNamed(Routes.SOSScreen);
          } else if (notifModule == "tracking" ||
              screenName == "LocationTracking" ||
              screenName == "trackingScreen") {
            final gid = (item.groupId ??
                    notificationData["groupId"] ??
                    notificationData["group_id"] ??
                    "")
                .toString();
            if (gid.isNotEmpty) {
              Get.toNamed(Routes.LocationTracking, arguments: {
                "groupId": gid,
                "groupName":
                    (notificationData["groupName"] ?? "").toString(),
              });
            }
          } else if (screenName == "scheduledCallReminder") {
            final gid = (notificationData["groupId"] ?? "").toString();
            final gName = (notificationData["groupName"] ?? "").toString();
            showScheduleCallSheet(
              context,
              groupId: gid.isNotEmpty ? gid : null,
              groupName: gName.isNotEmpty ? gName : null,
            );
          }
        } catch (e) {
          AppLog.d("Notification Navigation Error => $e");
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        color: Colors.white,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: profileImage != null && profileImage.isNotEmpty
                    ? Image.network(
                        profileImage.startsWith("http://") ||
                                profileImage.startsWith("https://")
                            ? profileImage
                            : "${ConstRes.aImageBaseUrl.replaceAll(RegExp(r'/+$'), '')}/${profileImage.replaceAll(RegExp(r'^/+'), '')}",
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            leadingIcon,
                            color: iconColor,
                            size: 21.sp,
                          );
                        },
                      )
                    : Icon(
                        leadingIcon,
                        color: iconColor,
                        size: 21.sp,
                      ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          item?.title ?? appL10n.notifications_loadingDetails,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: textDark,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        controller.formatTime(
                          item.createdAt ?? "",
                        ),
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xff5E5A73),
                        ),
                      ),
                      if (isUnread) ...[
                        SizedBox(width: 6.w),
                        Container(
                          width: 7.w,
                          height: 7.w,
                          decoration: BoxDecoration(
                            color: primaryPurple,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    item?.body ?? appL10n.notifications_loadingDetails,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      color: const Color(0xff5E5A73),
                      fontWeight: FontWeight.w400,
                      height: 1.38,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 60.sp,
            color: Colors.grey.shade300,
          ),
          SizedBox(height: 16.h),
          Text(
            appL10n.notifications_emptyTitle,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            appL10n.notifications_emptySubtitle,
            style: TextStyle(
              fontSize: 13.sp,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationSkeletonList extends StatelessWidget {
  const _NotificationSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        separatorBuilder: (_, __) => const Divider(
          height: 1,
          color: Color(0xffF0EFF5),
        ),
        itemBuilder: (_, __) {
          return const _NotificationSkeletonCard();
        },
      ),
    );
  }
}

class _NotificationSkeletonCard extends StatelessWidget {
  const _NotificationSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: const Color(0xffF3F2F8),
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Loading notification title",
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      "1 hour ago",
                      style: TextStyle(fontSize: 11.5.sp),
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  "Loading notification details line one and line two",
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

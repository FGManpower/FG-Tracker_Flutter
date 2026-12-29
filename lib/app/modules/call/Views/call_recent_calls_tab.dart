import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/profile_navigation.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import 'package:fgtracker/app/modules/call/Controller/call_link_handler.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/call/widget/call_widget.dart';
import 'package:fgtracker/app/modules/call/Controller/call_controller.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:fgtracker/l10n/l10n.dart';

import '../../../Model/MemberDataRes.dart';
import '../../mediaStream/Views/contact_profile_screen.dart';
import '../../Messages/widgets/chat_history_widgets.dart' show ChatRefreshFailedBar;

class CallRecentCallsTab extends StatefulWidget {
  const CallRecentCallsTab({super.key});

  @override
  State<CallRecentCallsTab> createState() => _CallRecentCallsTabState();
}

class _CallRecentCallsTabState extends State<CallRecentCallsTab>
    with AutomaticKeepAliveClientMixin<CallRecentCallsTab> {
  @override
  bool get wantKeepAlive => true;

  final CallController controller = CallController.instance;
  final ScrollController _scrollController = ScrollController();
  final _SwipeActionCoordinator _swipeCoordinator = _SwipeActionCoordinator();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (controller.recentCallList.isEmpty &&
        !controller.recentCallLoading.value) {
      controller.getRecentCall();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final double position = _scrollController.position.pixels;
    final double maxExtent = _scrollController.position.maxScrollExtent;
    if (position > 50 && (maxExtent - position < 350.h)) {
      controller.loadMoreRecentCalls();
    }
  }

  /// Row tap + DP tap: seedha profile screen, API screen ke andar hit hoti hai.
  void _startGroupCall(Map<String, String> call, bool isVideo) {
    final gId = call['groupId'] ?? call['callerId'] ?? '';
    GroupCallService.instance.startGroupCall(
      context,
      groupId: gId,
      groupName: call['name'] ?? context.l10n.call_kindGroupCall,
      groupProfile: call['avatar'],
      isVideo: isVideo,
      memberCount: int.tryParse(call['memberCount'] ?? '0') ?? 0,
    );
  }

  /// Group call avatar tap → group photo popup with
  /// Chat / Audio call / Video call / Info (call history profile).
  void _handleCall(Map<String, String> callItem, [String? explicitType]) {
    if (controller.isSelectionMode.value) return;
    final String linkToken = (callItem['linkToken'] ?? '').trim();
    if (linkToken.isNotEmpty || (callItem['recordCallType'] ?? '') == 'link') {
      if (linkToken.isNotEmpty) {
        CallLinkHandler.openCallLink(linkToken);
      } else {
        CallLinkHandler.createAndPresentSheet(context);
      }
      return;
    }
    final String callType = (explicitType ??
            callItem['callType'] ??
            callItem['type'] ??
            'audio')
        .toLowerCase();
    final isGroup = callItem['isGroup'] == 'true';
    final bool isVideo = callType.contains("video");

    if (isGroup) {
      final String gid = (callItem['groupId'] ?? '').trim();
      final String myId =
          Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
      if (gid.startsWith('direct_') || gid.isEmpty) {
        final List<String> pIds = (callItem['participantIds'] ?? '')
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty && s != myId)
            .toList();
        if (pIds.length >= 2) {
          GroupCallService.instance.startDirectGroupCall(
            context,
            participantIds: pIds,
            isVideo: isVideo,
            callName: callItem['name'],
          );
          return;
        }
        final String cid = (callItem['callerId'] ?? '').trim();
        final String rid = (callItem['receiverId'] ?? callItem['remoteUserId'] ?? '').trim();
        final String targetId = pIds.isNotEmpty
            ? pIds.first
            : ((cid.isNotEmpty && cid != myId)
                ? cid
                : (rid.isNotEmpty && rid != myId ? rid : ''));
        if (targetId.isNotEmpty) {
          CallService().startOutGoingCall(
            context,
            callerId: myId,
            remoteUserId: targetId,
            is_video: isVideo,
            callerName: callItem['name'] ?? context.l10n.call_user,
            callerProfile: callItem['avatar'] ?? 'User',
          );
          return;
        }
        Utils().fluttertoast('Unable to start call');
        return;
      }
      _startGroupCall(callItem, isVideo);
    } else {
      final remoteId = callItem['callerId']?.toString() ?? '';
      final String phone =
          callItem['mobileNo'] ?? callItem['phone'] ?? '';

      if (!CallValidation.validateCall(
        destinationPhone: phone,
        destinationUserId: remoteId,
      )) {
        return;
      }

      final callerName =
          callItem['name']?.toString() ?? context.l10n.call_user;
      final profileImage =
          callItem['avatar']?.toString() ?? 'User';

      if (remoteId.isNotEmpty &&
          remoteId !=
              Global.storageServices
                  .get(PrefConst.userId)
                  ?.toString()) {
        CallService().startOutGoingCall(
          context,
          callerId: Global.storageServices
              .get(PrefConst.userId)
              .toString(),
          remoteUserId: remoteId,
          is_video: isVideo,
          callerName: callerName,
          callerProfile: profileImage,
        );
      } else {
        if (phone.isNotEmpty) {
          controller.dialNumber.value = phone;
          controller.makeCall(isVideo: isVideo);
        } else {
          Utils().fluttertoast(
              context.l10n.call_unableToCallContact);
        }
      }
    }
  }

  void _showGroupCallPopup(Map<String, String> call) {
    final String gId = (call['groupId']?.isNotEmpty == true)
        ? call['groupId']!
        : (call['callerId'] ?? '');
    if (gId.startsWith('direct_') || gId.isEmpty) {
      _openProfile(call);
      return;
    }
    showGroupQuickProfile(
      groupId: gId,
      groupName: call['name'] ?? context.l10n.call_groupBadge,
      groupProfile: call['avatar'],
      memberCount: int.tryParse(call['memberCount'] ?? '0'),
      onInfo: () => _openProfile(call),
    );
  }

  void _openProfile(Map<String, String> call) {
    final String callId = (call['callId'] ?? call['id'] ?? '').trim();
    final String linkToken = (call['linkToken'] ?? '').trim();
    final bool isLink = linkToken.isNotEmpty || (call['recordCallType'] ?? '') == 'link';
    final bool isGroup = call['isGroup'] == 'true';

    if (isLink) {
      Get.to(
        () => ContactProfileScreen(
          isGroup: isGroup,
          groupId: call['groupId'],
          groupName: call['name'] ?? 'Call Link',
          groupAvatar: call['avatar'],
          callId: callId,
          linkToken: linkToken,
        ),
      );
      return;
    }

    if (isGroup) {
      final String gId = (call['groupId']?.isNotEmpty == true)
          ? call['groupId']!
          : (call['callerId'] ?? '');

      Get.to(
        () => ContactProfileScreen(
          isGroup: true,
          groupId: gId,
          groupName: call['name'] ?? context.l10n.call_groupBadge,
          groupAvatar: call['avatar'],
          callId: callId,
        ),
      );
    } else {
      final String phone = (call['mobileNo']?.isNotEmpty == true)
          ? call['mobileNo']!
          : (call['phone'] ?? '');

      Get.to(
        () => ContactProfileScreen(
          isGroup: false,
          contactData: MemberData(
            userId: int.tryParse(call['callerId'] ?? '0'),
            name: call['name'],
            mobileNo: phone,
            profileImage: call['avatar'],
            isOnline: call['isOnline'] == 'true',
          ),
          callId: callId,
        ),
      );
    }
  }

  void _showDeleteConfirmationBottomSheet(Map<String, String> call) {
    final String callId = (call['callId'] ?? call['id'] ?? '').trim();
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 24.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Container(
                      width: 56.w,
                      height: 56.w,
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red.shade600,
                        size: 28.sp,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      context.l10n.call_deleteHistoryTitle,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontFamily: FontFamily.interBold,
                        color: const Color(0xFF1E1B4B),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Text(
                        context.l10n.call_deleteHistoryMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: FontFamily.interRegular,
                          color: const Color(0xFF64748B),
                          height: 1.4,
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isProcessing
                                ? null
                                : () => Navigator.pop(sheetContext),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 13.h),
                              side: const BorderSide(
                                color: Color(0xFFE2E8F0),
                                width: 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                              backgroundColor: Colors.white,
                            ),
                            child: Text(
                              context.l10n.common_no,
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontFamily: FontFamily.interSemiBold,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: (isProcessing ||
                                    controller.isDeletingCall(callId))
                                ? null
                                : () async {
                                    setModalState(() {
                                      isProcessing = true;
                                    });
                                    final bool success =
                                        await controller.deleteRecentCall(call);
                                    if (sheetContext.mounted) {
                                      if (success) {
                                        Navigator.pop(sheetContext);
                                      } else {
                                        setModalState(() {
                                          isProcessing = false;
                                        });
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(vertical: 13.h),
                              elevation: 0,
                              backgroundColor: Colors.red.shade600,
                              disabledBackgroundColor: Colors.red.shade300,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: isProcessing
                                ? SizedBox(
                                    width: 18.w,
                                    height: 18.w,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    context.l10n.call_yesDelete,
                                    style: TextStyle(
                                      fontSize: 15.sp,
                                      fontFamily: FontFamily.interSemiBold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // moved to selection bar (long-press now starts multi-select)
  // ignore: unused_element
  void _showDeleteDialog(Map<String, String> call) {
    _showDeleteConfirmationBottomSheet(call);
  }

  // moved to selection bar (see RecentCallsSelectionBar)
  // ignore: unused_element
  void _showDeleteSelectedConfirmationDialog() {
    final int count = controller.selectedCallIds.length;
    if (count == 0) return;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return Obx(() {
          final bool isProcessing = controller.isDeletingMultiple.value;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
            ),
            backgroundColor: Colors.white,
            title: Text(
              context.l10n.call_deleteSelectedTitle,
              style: TextStyle(
                fontSize: 18.sp,
                fontFamily: FontFamily.interBold,
                color: const Color(0xFF1E1B4B),
              ),
            ),
            content: Text(
              context.l10n.call_deleteSelectedMessage(count),
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: FontFamily.interRegular,
                color: const Color(0xFF4B5563),
              ),
            ),
            actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isProcessing
                          ? null
                          : () {
                              Navigator.pop(dialogContext);
                            },
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: AutoFitText(
                        context.l10n.common_cancel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: FontFamily.interMedium,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isProcessing
                          ? null
                          : () async {
                              final success =
                                  await controller.deleteSelectedRecentCalls();
                              if (dialogContext.mounted && success) {
                                Navigator.pop(dialogContext);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        elevation: 0,
                        backgroundColor: Colors.red.shade600,
                        disabledBackgroundColor: Colors.red.shade300,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: isProcessing
                          ? SizedBox(
                              width: 18.w,
                              height: 18.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : AutoFitText(
                              context.l10n.common_delete,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: FontFamily.interSemiBold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          );
        });
      },
    );
  }

  /// Confirmation dialog for "Delete All" (clears the entire call log via
  /// `CallController.clearAllRecentCalls`, matching WhatsApp's Clear call log).
  void _showDeleteAllConfirmationDialog() {
    if (controller.isClearingAll.value || controller.isDeletingMultiple.value) {
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return Obx(() {
          final bool isProcessing = controller.isClearingAll.value;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
            ),
            backgroundColor: Colors.white,
            title: Text(
              'Delete all call history?',
              style: TextStyle(
                fontSize: 18.sp,
                fontFamily: FontFamily.interBold,
                color: const Color(0xFF1E1B4B),
              ),
            ),
            content: Text(
              'This will permanently clear all your recent calls.',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: FontFamily.interRegular,
                color: const Color(0xFF4B5563),
              ),
            ),
            actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isProcessing
                          ? null
                          : () => Navigator.pop(dialogContext),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: AutoFitText(
                        context.l10n.common_cancel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: FontFamily.interMedium,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isProcessing
                          ? null
                          : () async {
                              Navigator.pop(dialogContext);
                              await controller.clearAllRecentCalls();
                            },
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        elevation: 0,
                        backgroundColor: const Color(0xFFB91C1C),
                        disabledBackgroundColor: Colors.red.shade300,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: isProcessing
                          ? SizedBox(
                              width: 18.w,
                              height: 18.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : AutoFitText(
                              'Delete All',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontFamily: FontFamily.interSemiBold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          );
        });
      },
    );
  }

  /// Multi-select: bottom bar with Close (`X`), `Delete (n)`, and `Delete All`.
  Widget _buildFixedBottomClearButton(bool isDialOpen) {
    final bool isSelectionMode = controller.isSelectionMode.value;
    final int selectedCount = controller.selectedCallIds.length;

    if (!isSelectionMode || selectedCount == 0) {
      return const SizedBox.shrink();
    }

    final bool deletingSel = controller.isDeletingMultiple.value;
    final bool clearingAll = controller.isClearingAll.value;
    final bool busy = deletingSel || clearingAll;

    return Positioned(
      left: 16.w,
      right: 16.w,
      bottom: isDialOpen ? 390.h : 20.h,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Close / exit selection mode
            GestureDetector(
              onTap: busy ? null : controller.exitSelectionMode,
              child: Container(
                height: 48.h,
                width: 48.h,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 22.sp,
                  color: const Color(0xFF5B4CE6),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            // Delete selected
            Expanded(
              child: Container(
                height: 48.h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: busy
                      ? null
                      : () => RecentCallsSelectionBar._confirmDelete(
                          context, controller),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                    elevation: 0,
                    backgroundColor: Colors.red.shade600,
                    disabledBackgroundColor: Colors.red.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: busy
                      ? SizedBox(
                          width: 20.w,
                          height: 20.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18.sp,
                              color: Colors.white,
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: AutoFitText(
                                selectedCount > 1
                                    ? context.l10n
                                        .call_deleteWithCount(selectedCount)
                                    : context.l10n.common_delete,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: FontFamily.interSemiBold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            // Delete All
            Expanded(
              child: Container(
                height: 48.h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF991B1B).withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: busy ? null : _showDeleteAllConfirmationDialog,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                    elevation: 0,
                    backgroundColor: const Color(0xFFB91C1C),
                    disabledBackgroundColor: Colors.red.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: clearingAll
                      ? SizedBox(
                          width: 20.w,
                          height: 20.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.delete_sweep_rounded,
                        size: 18.sp,
                        color: Colors.white,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: AutoFitText(
                          'Delete All',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontFamily: FontFamily.interSemiBold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Obx(() {
      if (controller.recentCallLoading.value &&
          controller.recentCallList.isEmpty) {
        return const _RecentSkeletonList();
      }
      if (controller.recentCallResponseError.value.isNotEmpty &&
          controller.recentCallList.isEmpty) {
        return LostinternetConnection(
          retry: controller.refreshRecentCalls,
          messgae: controller.recentCallResponseError.value,
        );
      }

      final Map<String, List<Map<String, String>>> groupedCalls =
          controller.groupedRecentCalls;

      final bool isDialOpen = controller.isDialPadOpen.value;
      final bool isSelectionMode = controller.isSelectionMode.value;
      final bool hasSelectedCalls = controller.selectedCallIds.isNotEmpty;

      if (controller.recentCallList.isEmpty || groupedCalls.isEmpty) {
        return RefreshIndicator(
          color: const Color(0xFF4818F0),
          onRefresh: controller.refreshRecentCalls,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: isDialOpen ? 390.h : 90.h),
            children: [
              _EmptyState(
                isDialOpen: isDialOpen,
                message: controller.searchQuery.value.isNotEmpty
                    ? context.l10n.call_noRecentMatch
                    : context.l10n.call_noRecentYet,
              ),
            ],
          ),
        );
      }

      return Stack(
        children: [
          RefreshIndicator(
            color: const Color(0xFF4818F0),
            onRefresh: controller.refreshRecentCalls,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification) {
                  _swipeCoordinator.closeAll();
                } else if (notification is ScrollUpdateNotification) {
                  final metrics = notification.metrics;
                  if (metrics.pixels > 50 &&
                      (metrics.maxScrollExtent - metrics.pixels < 350.h)) {
                    controller.loadMoreRecentCalls();
                  }
                }
                return false;
              },
              child: ListView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16.w,
                  4.h,
                  16.w,
                  (isSelectionMode && hasSelectedCalls)
                      ? (isDialOpen ? 430.h : 90.h)
                      : (isDialOpen ? 390.h : 90.h),
                ),
                children: [
                  for (final entry in groupedCalls.entries) ...[
                    Padding(
                      padding:
                          EdgeInsets.only(top: 10.h, bottom: 8.h, left: 2.w),
                      child: Text(
                        localizedSectionTitle(context.l10n, entry.key),
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontFamily: FontFamily.interBold,
                          color: const Color(0xFF1E1B4B),
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < entry.value.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 0.8,
                                color: const Color(0xFFF1F3F9),
                                indent: 62.w,
                                endIndent: 14.w,
                              ),
                            Builder(
                              builder: (context) {
                                final callItem = entry.value[i];
                                final String callId =
                                    (callItem['callId'] ?? callItem['id'] ?? '')
                                        .trim();
                                final bool isSelected =
                                    controller.selectedCallIds.contains(callId);

                                return _SwipeableRecentCallItem(
                                  key: ValueKey(
                                    callItem['localEntryId'] ??
                                        callItem['callId'] ??
                                        '${entry.key}_$i',
                                  ),
                                  itemId: callItem['localEntryId'] ??
                                      callItem['callId'] ??
                                      '${entry.key}_$i',
                                  coordinator: _swipeCoordinator,
                                  call: callItem,
                                  isSelectionMode: isSelectionMode,
                                  isSelected: isSelected,
                                  borderRadius: BorderRadius.vertical(
                                    top: i == 0
                                        ? Radius.circular(20.r)
                                        : Radius.zero,
                                    bottom: i == entry.value.length - 1
                                        ? Radius.circular(20.r)
                                        : Radius.zero,
                                  ),
                                  onTap: isSelectionMode
                                      ? () =>
                                          controller.toggleCallSelection(callId)
                                      : () => _openProfile(callItem),
                                  onLongPress: isSelectionMode
                                      ? () =>
                                          controller.toggleCallSelection(callId)
                                      : () {
                                          HapticFeedback.lightImpact();
                                          controller.startSelection(callId);
                                        },
                                  onCallSwipe: () => _handleCall(callItem),
                                  onDeleteSwipe: () =>
                                      _showDeleteConfirmationBottomSheet(
                                          callItem),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w,
                                      vertical: 10.h,
                                    ),
                                    child: _RecentCallTile(
                                      call: callItem,
                                      isSelectionMode: isSelectionMode,
                                      isSelected: isSelected,
                                      onAvatarTap: isSelectionMode
                                          ? () => controller
                                              .toggleCallSelection(callId)
                                          : ((callItem['linkToken'] ?? '').trim().isNotEmpty ||
                                                  (callItem['recordCallType'] ?? '') == 'link')
                                              ? () {
                                                  final tok = (callItem['linkToken'] ?? '').trim();
                                                  if (tok.isNotEmpty) {
                                                    CallLinkHandler.openCallLink(tok);
                                                  } else {
                                                    _openProfile(callItem);
                                                  }
                                                }
                                              : callItem['isGroup'] == 'true'
                                                  ? () =>
                                                      _showGroupCallPopup(callItem)
                                                  : () => showUserQuickProfile(
                                                    userId:
                                                        callItem['callerId'],
                                                    name: callItem['name'],
                                                    profileImage:
                                                        callItem['avatar'],
                                                    mobileNo:
                                                        callItem['mobileNo'] ??
                                                            callItem['phone'],
                                                  ),
                                      onCallTap: (type) =>
                                          _handleCall(callItem, type?.toString()),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: 6.h),
                  ],
                  if (controller.recentCallLoadingMore.value) ...[
                    SizedBox(height: 12.h),
                    const _BottomSkeletonLoader(),
                  ],
                ],
              ),
            ),
          ),
          _buildFixedBottomClearButton(isDialOpen),
          // Cached calls stay when the refresh fails (doc 07).
          Positioned(
            top: 6.h,
            left: 0,
            right: 0,
            child: ChatRefreshFailedBar(
              visible: controller.recentRefreshFailed.value,
              onRetry: controller.refreshRecentCalls,
            ),
          ),
        ],
      );
    });
  }
}

class _RecentCallTile extends StatelessWidget {
  const _RecentCallTile({
    required this.call,
    required this.onCallTap,
    required this.onAvatarTap,
    this.isSelectionMode = false,
    this.isSelected = false,
  });

  final Map<String, String> call;
  final void Function(dynamic) onCallTap;
  final VoidCallback onAvatarTap;
  final bool isSelectionMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final String type = call['type'] ?? '';
    final String callType = call['callType'] ?? '';
    final bool missed = type.toLowerCase().contains('missed');
    final bool incoming = type.toLowerCase().contains('incoming');
    final bool cancelled = type.toLowerCase().contains('cancelled') ||
        type.toLowerCase().contains('reject');

    final Color statusColor = missed
        ? const Color(0xFFEF4444)
        : incoming
            ? const Color(0xFF3B82F6)
            : cancelled
                ? const Color(0xFF9CA3AF)
                : const Color(0xFF10B981);

    final IconData statusIcon = missed
        ? Icons.south_west_rounded
        : cancelled
            ? Icons.call_end_rounded
            : incoming
                ? Icons.south_west_rounded
                : Icons.arrow_outward_rounded;

    final bool isGroup = (call['isGroup'] ?? '').toLowerCase() == 'true';
    final String name = isGroup
        ? (call['name'] ?? '')
        : ContactNameResolver.instance.resolve(
            phone: call['phone'] ?? call['mobileNo'] ?? call['callerPhone'],
            dbName: call['name'],
          );
    final String? avatar = call['avatar'];
    final bool isOnline = (call['isOnline'] ?? '').toLowerCase() == 'true';

    return Row(
      children: [
        GestureDetector(
          onTap: onAvatarTap,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _buildAvatar(name, avatar, isOnline, isGroup: isGroup),
              // Multi-select: check circle overlaid on the avatar.
              if (isSelectionMode)
                Positioned(
                  right: -3.w,
                  bottom: -3.w,
                  child: Container(
                    width: 20.w,
                    height: 20.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          isSelected ? const Color(0xFF704AFA) : Colors.white,
                      border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFFCBD5E1),
                        width: 1.8,
                      ),
                    ),
                    child: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 13.sp,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interSemiBold,
                        color: const Color(0xFF1E1B4B),
                      ),
                    ),
                  ),
                  if (isGroup) ...[
                    SizedBox(width: 6.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 5.w,
                        vertical: 1.5.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECEAFD),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        context.l10n.call_groupBadge,
                        style: TextStyle(
                          fontSize: 9.sp,
                          fontFamily: FontFamily.interSemiBold,
                          color: const Color(0xFF4818F0),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 3.h),
              Row(
                children: [
                  Icon(
                    statusIcon,
                    size: 13.sp,
                    color: statusColor,
                  ),
                  SizedBox(width: 4.w),
                  Expanded(
                    child: Text(
                      () {
                        final base = recentCallTypeLabel(context.l10n, call);
                        final dur = (call['duration'] ?? '').trim();
                        return dur.isNotEmpty ? '$base · $dur' : base;
                      }(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: const Color(0xFF6B7280),
                        fontFamily: FontFamily.interMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          _formatDisplayTime(call['time'] ?? ''),
          style: TextStyle(
            fontSize: 10.5.sp,
            color: const Color(0xFF6B4DFF),
            fontFamily: FontFamily.interMedium,
          ),
        ),
        SizedBox(width: 10.w),
        // Multi-select: call-back icon hidden (space kept) while selecting.
        Visibility(
          visible: !isSelectionMode,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: CallActionChip(
            icon: callType.toLowerCase().contains("video")
                ? Icons.videocam_rounded
                : Icons.call_rounded,
            onTap: () {
              onCallTap(callType);
            },
          ),
        ),
      ],
    );
  }

  String _formatDisplayTime(String raw) {
    final String trimmed = raw.trim();
    final String cleaned = trimmed
        .replaceAll(
            RegExp(r'^(today|yesterday),?\s*', caseSensitive: false), '')
        .trim();
    return cleaned.isNotEmpty ? cleaned : trimmed;
  }

  String _buildAvatarUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';

    final String profile = raw.trim();

    if (profile.toLowerCase() == 'null') return '';

    if (profile.startsWith('http://') || profile.startsWith('https://')) {
      return profile;
    }

    return '${ConstRes.aImageBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/${profile.replaceFirst(RegExp(r'^/+'), '')}';
  }

  Widget _buildAvatar(
    String name,
    String? avatar,
    bool isOnline, {
    bool isGroup = false,
  }) {
    final String avatarUrl = _buildAvatarUrl(avatar);

    Widget placeholderOrFallback() {
      if (isGroup) {
        return Center(
          child: Icon(
            Icons.groups_rounded,
            size: 20.sp,
            color: const Color(0xFF4818F0),
          ),
        );
      }
      return DefaultProfileAvatar(
        size: 42.w,
        iconSize: 22.sp,
        isCircle: false,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: Container(
            width: 42.w,
            height: 42.w,
            color: const Color(0xFFECEAFD),
            child: avatarUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: avatarUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => placeholderOrFallback(),
                    errorWidget: (context, url, error) =>
                        placeholderOrFallback(),
                  )
                : placeholderOrFallback(),
          ),
        ),
        if (isOnline && !isGroup)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 8.5.w,
              height: 8.5.w,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5.w),
              ),
            ),
          ),
      ],
    );
  }
}

class _RecentSkeletonList extends StatelessWidget {
  const _RecentSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 90.h),
        children: [
          Padding(
            padding: EdgeInsets.only(top: 10.h, bottom: 8.h, left: 2.w),
            child: Text(
              "Today",
              style: TextStyle(
                fontSize: 16.sp,
                fontFamily: FontFamily.interBold,
                color: const Color(0xFF1E1B4B),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Column(
              children: [
                for (int i = 0; i < 5; i++) ...[
                  const _RecentSkeletonTile(),
                  if (i < 4) SizedBox(height: 12.h),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomSkeletonLoader extends StatelessWidget {
  const _BottomSkeletonLoader();

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Column(
          children: [
            for (int i = 0; i < 2; i++) ...[
              const _RecentSkeletonTile(),
              if (i < 1) SizedBox(height: 12.h),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecentSkeletonTile extends StatelessWidget {
  const _RecentSkeletonTile();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(radius: 21.r, backgroundColor: Colors.grey.shade200),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Loading contact",
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: FontFamily.interSemiBold,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                "Outgoing Video Call",
                style: TextStyle(fontSize: 11.sp),
              ),
            ],
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          "Today, 10:24 AM",
          style: TextStyle(fontSize: 10.5.sp),
        ),
        SizedBox(width: 10.w),
        Container(
          width: 38.w,
          height: 38.w,
          decoration: const BoxDecoration(
            color: Color(0xFFF1F0FE),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message, this.isDialOpen = false});

  final String message;
  final bool isDialOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: isDialOpen ? 15.h : 60.h),
        Center(
          child: Image.asset(
            Assets.images.notFount.path,
            width: isDialOpen ? 140.w : 240.w,
            height: isDialOpen ? 140.w : 240.w,
            fit: BoxFit.contain,
          ),
        ),
        SizedBox(height: 12.h),
        Center(
          child: Text(
            message,
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: FontFamily.interMedium,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }
}

class _SwipeActionCoordinator {
  String? _openedId;
  final Set<void Function(String?)> _listeners = {};

  String? get openedId => _openedId;

  void addListener(void Function(String?) listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function(String?) listener) {
    _listeners.remove(listener);
  }

  void onStartSwipe(String id) {
    if (_openedId != null && _openedId != id) {
      _openedId = null;
      _notify(null);
    }
  }

  void setOpened(String? id) {
    if (_openedId != id) {
      _openedId = id;
      _notify(id);
    }
  }

  void closeAll() {
    if (_openedId != null) {
      _openedId = null;
      _notify(null);
    }
  }

  void _notify(String? id) {
    for (final listener in List.of(_listeners)) {
      listener(id);
    }
  }
}

class _SwipeableRecentCallItem extends StatefulWidget {
  final String itemId;
  final _SwipeActionCoordinator coordinator;
  final Map<String, String> call;
  final BorderRadius borderRadius;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onCallSwipe;
  final VoidCallback onDeleteSwipe;
  final Widget child;
  final bool isSelectionMode;
  final bool isSelected;

  const _SwipeableRecentCallItem({
    super.key,
    required this.itemId,
    required this.coordinator,
    required this.call,
    required this.borderRadius,
    required this.onTap,
    required this.onLongPress,
    required this.onCallSwipe,
    required this.onDeleteSwipe,
    required this.child,
    this.isSelectionMode = false,
    this.isSelected = false,
  });

  @override
  State<_SwipeableRecentCallItem> createState() =>
      _SwipeableRecentCallItemState();
}

class _SwipeableRecentCallItemState extends State<_SwipeableRecentCallItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  static const double _maxReveal = 84.0;
  static const double _commitThreshold = 0.85;
  bool _didReachThreshold = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      lowerBound: -1.0,
      upperBound: 1.0,
      value: 0.0,
    );
    widget.coordinator.addListener(_onCoordinatorUpdate);
  }

  void _onCoordinatorUpdate(String? openId) {
    if (!mounted) return;
    if (openId != widget.itemId && _animController.value.abs() > 0.01) {
      _didReachThreshold = false;
      _animController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void didUpdateWidget(covariant _SwipeableRecentCallItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coordinator != widget.coordinator) {
      oldWidget.coordinator.removeListener(_onCoordinatorUpdate);
      widget.coordinator.addListener(_onCoordinatorUpdate);
    }
    if (oldWidget.itemId != widget.itemId) {
      _didReachThreshold = false;
      _animController.value = 0.0;
    }
    if (widget.isSelectionMode && _animController.value.abs() > 0) {
      _didReachThreshold = false;
      _animController.value = 0.0;
    }
  }

  @override
  void dispose() {
    widget.coordinator.removeListener(_onCoordinatorUpdate);
    if (widget.coordinator.openedId == widget.itemId) {
      widget.coordinator.setOpened(null);
    }
    _animController.dispose();
    super.dispose();
  }

  void _close() {
    _didReachThreshold = false;
    if (widget.coordinator.openedId == widget.itemId) {
      widget.coordinator.setOpened(null);
    }
    _animController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double rowWidth = constraints.maxWidth.isFinite &&
                constraints.maxWidth > 0
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final double minSwipeTravel =
            (_maxReveal.w > 0 ? _maxReveal.w : _maxReveal) * 1.8;
        // Require a proper swipe (~55% of row width) for both Call and Delete
        final double swipeDistance =
            (rowWidth * 0.55).clamp(minSwipeTravel, rowWidth * 0.65);

        return AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            // RIGHT SWIPE (drag to right, value < 0): reveals LEFT side -> Green CALL
            // LEFT SWIPE (drag to left, value >= 0): reveals RIGHT side -> Red DELETE
            final bool isRightSwipe = _animController.value < 0.0;
            final double translateX = -_animController.value * swipeDistance;
            final bool isRevealed = _animController.value.abs() > 0.05;
            final bool isActionReady =
                _animController.value.abs() >= _commitThreshold;
            final Alignment backgroundAlignment =
                isRightSwipe ? Alignment.centerLeft : Alignment.centerRight;
            final Color actionBgColor = isRightSwipe
                ? const Color(0xFF22C55E) // Green for Call
                : Colors.red.shade600; // Red for Delete
            final IconData actionIcon = isRightSwipe
                ? Icons.call_rounded
                : Icons.delete_outline_rounded;
            final String actionLabel = isRightSwipe
                ? context.l10n.chat_call
                : context.l10n.common_delete;
            final VoidCallback onActionTap = isRightSwipe
                ? () {
                    _close();
                    HapticFeedback.lightImpact();
                    widget.onCallSwipe();
                  }
                : () {
                    _close();
                    HapticFeedback.lightImpact();
                    widget.onDeleteSwipe();
                  };

            return ClipRRect(
              borderRadius: widget.borderRadius,
              child: Stack(
                children: [
                  // Background action: Green Call (revealed on Left by Right-swipe) / Red Delete (revealed on Right by Left-swipe)
                  Positioned.fill(
                    child: Container(
                      color: actionBgColor,
                      alignment: backgroundAlignment,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onActionTap,
                          child: SizedBox(
                            width: _maxReveal.w,
                            height: double.infinity,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedScale(
                                  scale: isActionReady ? 1.15 : 1.0,
                                  duration: const Duration(milliseconds: 120),
                                  curve: Curves.easeOut,
                                  child: Icon(
                                    actionIcon,
                                    color: Colors.white,
                                    size: 24.sp,
                                  ),
                                ),
                                SizedBox(height: 3.h),
                                AutoFitText(
                                  actionLabel,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontFamily: FontFamily.interSemiBold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Foreground: normal call item translating with swipe
                  Transform.translate(
                    offset: Offset(translateX, 0),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (details) {
                        if (widget.isSelectionMode) return;
                        final double? primaryDelta = details.primaryDelta;
                        if (primaryDelta == null || primaryDelta == 0) return;

                        if (_animController.value == 0.0) {
                          widget.coordinator.onStartSwipe(widget.itemId);
                        }

                        final double delta = -primaryDelta / swipeDistance;
                        final double nextValue =
                            (_animController.value + delta).clamp(-1.0, 1.0);
                        _animController.value = nextValue;

                        final bool reachedThreshold =
                            nextValue.abs() >= _commitThreshold;
                        if (reachedThreshold && !_didReachThreshold) {
                          _didReachThreshold = true;
                          HapticFeedback.selectionClick();
                        } else if (!reachedThreshold && _didReachThreshold) {
                          _didReachThreshold = false;
                        }
                      },
                      onHorizontalDragEnd: (details) {
                        if (widget.isSelectionMode) return;
                        // RIGHT SWIPE: require proper full swipe completion before placing call
                        if (_animController.value <= -_commitThreshold) {
                          _close();
                          HapticFeedback.mediumImpact();
                          widget.onCallSwipe();
                        }
                        // LEFT SWIPE: require proper full swipe completion before opening delete dialog
                        else if (_animController.value >= _commitThreshold) {
                          _close();
                          HapticFeedback.mediumImpact();
                          widget.onDeleteSwipe();
                        }
                        // Incomplete swipe -> smoothly return to 0
                        else {
                          _close();
                        }
                      },
                      onHorizontalDragCancel: () {
                        if (!widget.isSelectionMode) {
                          _close();
                        }
                      },
                      child: Stack(
                        children: [
                          Material(
                            color: widget.isSelected
                                ? const Color(0xFFEEEDFD)
                                : Colors.white,
                            child: InkWell(
                              onTap: () {
                                if (widget.isSelectionMode) {
                                  widget.onTap();
                                  return;
                                }
                                if (widget.coordinator.openedId != null) {
                                  widget.coordinator.closeAll();
                                  return;
                                }
                                if (isRevealed) {
                                  _close();
                                } else {
                                  widget.onTap();
                                }
                              },
                              onLongPress: widget.onLongPress,
                              child: widget.child,
                            ),
                          ),
                          if (isRevealed)
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _close,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Multi-select top bar (replaces the Call screen header while selecting).
// X · "<n> selected" · Select all / Unselect all
// (Delete is the red button at the bottom of the list, as before.)
// ---------------------------------------------------------------------------

class RecentCallsSelectionBar extends StatelessWidget {
  const RecentCallsSelectionBar({super.key});

  static const Color _ink = Color(0xFF1E1B4B);
  static const Color _accent = Color(0xFF4818F0);

  static void _confirmDelete(BuildContext context, CallController controller) {
    final int n = controller.selectedIds.length;
    if (n == 0 || controller.isDeletingMultiple.value) return;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
          ),
          backgroundColor: Colors.white,
          title: Text(
            context.l10n.call_deleteCallsTitle(n),
            style: TextStyle(
              fontSize: 18.sp,
              fontFamily: FontFamily.interBold,
              color: _ink,
            ),
          ),
          content: Text(
            context.l10n.call_deleteCallsMessage,
            style: TextStyle(
              fontSize: 14.sp,
              fontFamily: FontFamily.interRegular,
              color: const Color(0xFF4B5563),
            ),
          ),
          actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      side: const BorderSide(color: Color(0xFFE5E7EB)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: AutoFitText(
                      context.l10n.common_cancel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interMedium,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      controller.deleteSelected();
                    },
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      elevation: 0,
                      backgroundColor: Colors.red.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: AutoFitText(
                      context.l10n.common_delete,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interSemiBold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _box({
    required Widget child,
    VoidCallback? onTap,
    EdgeInsetsGeometry? padding,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 40.w,
        constraints: BoxConstraints(minWidth: 40.w),
        padding: padding,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CallController controller = CallController.instance;

    return Obx(() {
      final int n = controller.selectedIds.length;
      final bool busy = controller.isDeletingMultiple.value;
      final bool allSelected = controller.areAllVisibleSelected;

      return Row(
        children: [
          _box(
            onTap: busy ? null : controller.exitSelectionMode,
            child: Icon(Icons.close_rounded, size: 20.sp, color: _accent),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              "$n selected",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17.sp,
                fontFamily: FontFamily.interBold,
                color: _ink,
              ),
            ),
          ),
          _box(
            onTap: busy
                ? null
                : (allSelected
                    ? controller.clearSelection
                    : controller.selectAll),
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 150.w),
              child: AutoFitText(
                allSelected ? context.l10n.call_unselectAll : context.l10n.call_selectAll,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: busy ? const Color(0xFF9CA3AF) : _accent,
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_pip.dart';
import 'package:fgtracker/app/modules/mediaStream/Views/Group/group_call_pip_bubble.dart';
import 'package:fgtracker/app/modules/mediaStream/Views/Group/group_screen_share_fullscreen.dart';
import 'package:fgtracker/app/modules/mediaStream/Widget/group_call_controls.dart';
import 'package:fgtracker/app/modules/mediaStream/Widget/group_participant_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/modules/call/widget/call_widget.dart';
import '../../../../../gen/fonts.gen.dart';

class GroupCallingScreen extends StatelessWidget {
  const GroupCallingScreen({super.key});

  GroupCallingController? get _maybeController =>
      Get.isRegistered<GroupCallingController>()
          ? Get.find<GroupCallingController>()
          : null;

  GroupCallingController get _controller {
    if (!Get.isRegistered<GroupCallingController>()) {
      Get.put<GroupCallingController>(GroupCallingController());
    }
    return Get.find<GroupCallingController>();
  }

  @override
  Widget build(BuildContext context) {
    if (!GroupCallService.canAllowGroupCallScreen(Get.arguments)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        GroupCallService.showComingSoon();
        if (Get.currentRoute == Routes.groupCallingScreen) {
          Get.back();
        }
      });
      return const Scaffold(
        backgroundColor: Color(0xFF0E0C14),
        body: SizedBox.shrink(),
      );
    }
    if (GroupCallingController.isExitingRoute && _maybeController == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF0E0C14),
        body: SizedBox.expand(),
      );
    }
    final ctrl = _controller;
    return Obx(() {
      if (CallPip.inPip.value) {
        return const Scaffold(
          backgroundColor: Colors.black,
          body: GroupCallPipBubble(),
        );
      }
      return PopScope(
        canPop: ctrl.isMinimized.value,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (ctrl.fullScreenShareUserId.value != null) {
            ctrl.closeFullScreenShare();
            return;
          }
          ctrl.minimizeCall();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFF0E0C14),
          body: GestureDetector(
            onTap: ctrl.toggleControls,
            behavior: HitTestBehavior.opaque,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Obx(() {
                    final c = _maybeController;
                    if (c == null) return const SizedBox.shrink();
                    final fullUserId = c.fullScreenShareUserId.value;

                    // Subscribe explicitly to BOTH roster tick and RxList length
                    final _ = c.participantsUiTick.value;
                    final int count = c.activeParticipants.length;
                    final participants = List.of(c.activeParticipants);

                    if (fullUserId != null && fullUserId.isNotEmpty) {
                      final participant = participants.firstWhereOrNull(
                        (p) => p.userId.toString().trim() == fullUserId.trim(),
                      );
                      if (participant != null) {
                        return GroupScreenShareFullScreen(
                          controller: c,
                          participant: participant,
                        );
                      }
                    }

                    if (count == 0 || participants.isEmpty) {
                      return const Center(
                        child: CircularProgressIndicator(color: Color(0xFF7B61FF)),
                      );
                    }

                    return GroupParticipantGrid(
                      pinnedUserId: c.pinnedUserId.value,
                      onTogglePin: c.togglePinUser,
                      participants: participants,
                      isVideoMode: c.isVideo,
                      screenSharingUserIds: c.screenSharingUsers
                          .map((e) => e.toString().trim())
                          .toSet(),
                      onSwitchCamera: c.switchCamera,
                    );
                  }),
                ),
                Positioned(
                  left: 16.w,
                  bottom: 120.h,
                  child: Obx(() {
                    final c = _maybeController;
                    if (c == null || c.activeReactions.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return IgnorePointer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: c.activeReactions
                            .map(
                              (r) => Container(
                                margin: EdgeInsets.only(bottom: 6.h),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 10.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.65),
                                  borderRadius: BorderRadius.circular(18.r),
                                ),
                                child: Text(
                                  '${r['emoji']} ${r['name']}',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.sp,
                                    fontFamily: FontFamily.interMedium,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    );
                  }),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 68.h,
                  left: 16.w,
                  right: 16.w,
                  child: Obx(() {
                    final c = _maybeController;
                    final w = c?.waitingCall.value;
                    if (c == null || w == null) return const SizedBox.shrink();
                    final callerName = (w['callerName'] ??
                            w['groupName'] ??
                            context.l10n.call_incomingCall)
                        .toString();
                    return Material(
                      color: const Color(0xFF1F1738),
                      elevation: 8,
                      borderRadius: BorderRadius.circular(16.r),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                        child: Row(
                          children: [
                            const Icon(Icons.call_rounded, color: Color(0xFF25D366)),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                context.l10n.call_waitingCall(callerName),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.sp,
                                  fontFamily: FontFamily.interMedium,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: c.declineWaitingCall,
                              child: Text(
                                context.l10n.call_decline,
                                style: const TextStyle(color: Colors.redAccent),
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366),
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(horizontal: 10.w),
                              ),
                              onPressed: c.acceptWaitingCall,
                              child: Text(context.l10n.call_switch),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Obx(() {
                    final c = _maybeController;
                    if (c == null || c.fullScreenShareUserId.value != null) {
                      return const SizedBox.shrink();
                    }
                    final show = c.showControls.value;
                    return IgnorePointer(
                      ignoring: !show,
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 280),
                        offset: show ? Offset.zero : const Offset(0, -1.2),
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 280),
                          opacity: show ? 1.0 : 0.0,
                          child: Listener(
                            onPointerDown: (_) => c.resetControlsTimer(),
                            child: Container(
                              padding: EdgeInsets.only(
                                top: MediaQuery.of(context).padding.top,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withOpacity(0.7),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: _buildHeader(context, c),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                Positioned(
                  bottom: 112.h,
                  left: 0,
                  right: 0,
                  child: Obx(() {
                    final c = _maybeController;
                    if (c == null || !c.isScreenSharing.value) {
                      return const SizedBox.shrink();
                    }
                    return Center(
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(24.r),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.screen_share_rounded, color: Colors.white, size: 16.sp),
                              SizedBox(width: 8.w),
                              Text(
                                context.l10n.call_youAreSharingScreen,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(width: 10.w),
                              GestureDetector(
                                onTap: c.toggleScreenShare,
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                  child: Text(
                                    context.l10n.call_stopSharing,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Obx(() {
                    final c = _maybeController;
                    if (c == null || c.fullScreenShareUserId.value != null) {
                      return const SizedBox.shrink();
                    }
                    final show = c.showControls.value;
                    return IgnorePointer(
                      ignoring: !show,
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 280),
                        offset: show ? Offset.zero : const Offset(0, 1.2),
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 280),
                          opacity: show ? 1.0 : 0.0,
                          child: Listener(
                            onPointerDown: (_) => c.resetControlsTimer(),
                            child: SafeArea(
                              top: false,
                              child: GroupCallControls(controller: c),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildHeader(BuildContext context, GroupCallingController controller) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => controller.minimizeCall(),
            child: Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white12, width: 0.8),
              ),
              child: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 22.sp),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.groupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontFamily: FontFamily.interSemiBold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 3.h),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7.r,
                      height: 7.r,
                      decoration: const BoxDecoration(
                        color: Color(0xFF16B364),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Obx(
                      () => Text(
                        controller.callStatus.value == "Connected"
                            ? controller.formattedDuration
                            : "${callStatusLabel(context.l10n, controller.callStatus.value)}...",
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: FontFamily.interMedium,
                          color: const Color(0xFF7B61FF),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Obx(() {
            final bool held = controller.isOnHold.value;
            return GestureDetector(
              onTap: controller.toggleHold,
              child: Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: held
                      ? const Color(0xFFFFB020).withOpacity(0.25)
                      : Colors.black.withOpacity(0.35),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: held ? const Color(0xFFFFB020) : Colors.white12,
                    width: 0.8,
                  ),
                ),
                child: Icon(
                  held ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  color: held ? const Color(0xFFFFB020) : Colors.white,
                  size: 18.sp,
                ),
              ),
            );
          }),
          Obx(() {
            if (!controller.isPoorConnection.value) return const SizedBox.shrink();
            final msg = controller.poorConnectionMessage.value;
            return Container(
              margin: EdgeInsets.only(left: 6.w),
              constraints: BoxConstraints(maxWidth: 150.w),
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.22),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.signal_cellular_alt_1_bar_rounded,
                    color: Colors.amber,
                    size: 14.sp,
                  ),
                  if (msg.isNotEmpty) ...[
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        msg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: controller.openParticipantsSheet,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: const Color(0xFF261D45),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: Colors.white12, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_add_alt_1_rounded,
                    color: Colors.white,
                    size: 16.sp,
                  ),
                  SizedBox(width: 6.w),
                  Obx(
                    () => Text(
                      '${controller.activeParticipants.length}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.sp,
                        fontFamily: FontFamily.interSemiBold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

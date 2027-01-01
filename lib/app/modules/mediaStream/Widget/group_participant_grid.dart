import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import '../../../../gen/fonts.gen.dart';
import '../../../Core/constant/const_res.dart';
import '../../../Core/theme/appTheme.dart';
import '../../../Core/values/utility.dart';
import '../../../global_widget/common_widget.dart';
import '../../../Model/group_call_participant.dart';

class GroupParticipantGrid extends StatelessWidget {
  final List<GroupCallParticipant> participants;
  final bool isVideoMode;
  final Set<String> screenSharingUserIds;
  final String? pinnedUserId;
  final void Function(String userId)? onTogglePin;
  final VoidCallback? onSwitchCamera;

  const GroupParticipantGrid({
    super.key,
    required this.participants,
    required this.isVideoMode,
    this.screenSharingUserIds = const {},
    this.pinnedUserId,
    this.onTogglePin,
    this.onSwitchCamera,
  });

  bool _isSharing(String userId) {
    return screenSharingUserIds
        .map((e) => e.toString().trim())
        .contains(userId.toString().trim());
  }

  GroupCallingController? get _groupController =>
      Get.isRegistered<GroupCallingController>()
          ? Get.find<GroupCallingController>()
          : null;

  RTCVideoRenderer? _getLiveRenderer(GroupCallParticipant participant) {
    if (participant.isLocal) {
      final c = _groupController;
      if (c != null && c.localRenderer.textureId != null) return c.localRenderer;
      return participant.renderer;
    }
    return Socket_GroupCallService.instance.remoteRenderers[participant.userId] ??
        participant.renderer;
  }

  bool _hasRenderableVideo(RTCVideoRenderer? renderer) {
    if (renderer == null || renderer.srcObject == null) return false;
    final videos = renderer.srcObject!.getVideoTracks();
    if (videos.isEmpty) return false;
    return videos.first.enabled;
  }

  @override
  Widget build(BuildContext context) {
    if (participants.isEmpty) return const SizedBox();

    final count = participants.length;

    if (count == 1) {
      return _buildTile(participants[0], isFullScreen: true);
    }

    final pinnedIndex =
    participants.indexWhere((p) => p.userId == pinnedUserId);

    if (pinnedIndex >= 0 && count >= 2) {
      final pinnedUser = participants[pinnedIndex];
      final others = <GroupCallParticipant>[
        for (int i = 0; i < participants.length; i++)
          if (i != pinnedIndex) participants[i],
      ];

      final isPinnedSharing = _isSharing(pinnedUser.userId);

      return Padding(
        padding: EdgeInsets.only(
          left: 6.w,
          right: 6.w,
          top: 72.h,
          bottom: 120.h,
        ),
        child: Column(
          children: [
            Expanded(
              flex: 11,
              child: _buildTile(
                pinnedUser,
                isFullScreen: false,
                isPinned: true,
                forceContain: isPinnedSharing,
              ),
            ),
            SizedBox(height: 6.h),
            SizedBox(
              height: 78.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: others.length,
                separatorBuilder: (_, __) => SizedBox(width: 6.w),
                itemBuilder: (context, index) {
                  return SizedBox(
                    width: 72.w,
                    child: _buildTile(
                      others[index],
                      isFullScreen: false,
                      isThumbnail: true,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    if (count == 2) {
      return Padding(
        padding: EdgeInsets.only(
          left: 12.w,
          right: 12.w,
          top: 72.h,
          bottom: 120.h,
        ),
        child: Column(
          children: [
            Expanded(child: _buildTile(participants[0], isFullScreen: false)),
            SizedBox(height: 8.h),
            Expanded(child: _buildTile(participants[1], isFullScreen: false)),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.only(
        left: 12.w,
        right: 12.w,
        top: 72.h,
        bottom: 120.h,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8.w,
        mainAxisSpacing: 8.h,
        childAspectRatio: 0.78,
      ),
      itemCount: count,
      itemBuilder: (context, index) {
        if (count == 5 && index == 4) {
          return Center(
            child: SizedBox(
              width: 190.w,
              child: _buildTile(participants[index], isFullScreen: false),
            ),
          );
        }
        return _buildTile(participants[index], isFullScreen: false);
      },
    );
  }

  Widget _buildTile(
      GroupCallParticipant participant, {
        required bool isFullScreen,
        bool isThumbnail = false,
        bool isPinned = false,
        bool forceContain = false,
      }) {
    final sharing = _isSharing(participant.userId);
    final useContain = forceContain || sharing;

    Widget tileContent = ClipRRect(
      borderRadius: BorderRadius.circular(
        isFullScreen ? 0 : (isThumbnail ? 12.r : 16.r),
      ),
      child: Obx(() {
        final bool isSpeaking = participant.isSpeaking.value && !participant.isMuted.value;
        final Border? activeBorder = sharing
            ? Border.all(color: const Color(0xFF7B61FF), width: 2.2)
            : (isSpeaking
                ? Border.all(color: const Color(0xFF25D366), width: 2.5)
                : null);

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF141024),
            borderRadius: BorderRadius.circular(
              isFullScreen ? 0 : (isThumbnail ? 12.r : 16.r),
            ),
            border: activeBorder,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
            Obx(() {
              // 1. Force UI rebuild when new WebRTC streams attach to peers
              final c = _groupController;
              if (c != null) {
                c.participantsUiTick.value;
              }

              final isVideoOn = participant.isLocal
                  ? (c != null ? (c.isVideo && c.isVideoOn.value) : participant.isVideoOn.value)
                  : participant.isVideoOn.value;

              // 2. Fetch the live renderer from the Socket Service directly
              final liveRenderer = _getLiveRenderer(participant);
              final rendererReady = liveRenderer?.textureId != null;
              final hasVideo = _hasRenderableVideo(liveRenderer);
              final streamId = liveRenderer?.srcObject?.id ?? 'none';

              // 3. Render video only if data is actually flowing
              if ((isVideoOn || sharing) && rendererReady && hasVideo && liveRenderer != null) {
                return RTCVideoView(
                  liveRenderer,
                  // Key forces Texture refresh if stream id changes avoiding blank screens
                  key: ValueKey('rtc_${participant.userId}_$streamId'),
                  mirror: participant.isLocal && !sharing,
                  objectFit: useContain
                      ? RTCVideoViewObjectFit.RTCVideoViewObjectFitContain
                      : RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                );
              }

              return _buildFallback(
                participant,
                cameraOff: !isVideoOn && !sharing,
                isFullScreen: isFullScreen,
                isThumbnail: isThumbnail,
              );
            }),

            if (!isThumbnail)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: isPinned ? 70.h : 48.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            if (sharing && !isThumbnail)
              Positioned(
                top: 10.h,
                left: 10.w,
                child: _badge(
                  icon: Icons.present_to_all_rounded,
                  text: participant.isLocal
                      ? appL10n.call_youAreSharing
                      : appL10n.call_personIsSharing(participant.name.toString()),
                ),
              ),

            if (!isPinned &&
                !isFullScreen &&
                !isThumbnail &&
                (isVideoMode || sharing || participant.isVideoOn.value || participants.length >= 2))
              Positioned(
                top: 10.h,
                right: 10.w,
                child: _roundIconBtn(
                  icon: Icons.fullscreen_rounded,
                  onTap: () => onTogglePin?.call(participant.userId),
                ),
              ),

            if (isPinned &&
                !isFullScreen &&
                !isThumbnail)
              Positioned(
                right: 12.w,
                bottom: 12.h,
                child: _pillBtn(
                  icon: Icons.fullscreen_exit_rounded,
                  label: appL10n.call_zoomOut,
                  onTap: () => onTogglePin?.call(participant.userId),
                ),
              ),

            if (!isFullScreen)
              Positioned(
                left: isThumbnail ? 4.w : 10.w,
                bottom: isThumbnail ? 4.h : 12.h,
                child: Obx(() {
                  final isConnected = participant.isConnected.value;
                  final statusText = participant.isLocal
                      ? appL10n.common_you
                      : (!isConnected ? '${participant.name} • Ringing...' : participant.name.toString());
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isThumbnail ? 6.w : 8.w,
                      vertical: isThumbnail ? 2.h : 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: reausabletext(
                      statusText,
                      fontsize: isThumbnail ? 10 : 12,
                      fontfamily: FontFamily.interSemiBold,
                      color: Colors.white,
                    ),
                  );
                }),
              ),

            if (participant.isLocal &&
                isVideoMode &&
                !isThumbnail &&
                !isFullScreen &&
                onSwitchCamera != null)
              Positioned(
                left: 10.w,
                top: 10.h,
                child: GestureDetector(
                  onTap: onSwitchCamera,
                  child: Container(
                    padding: EdgeInsets.all(6.r),
                    decoration: BoxDecoration(
                      color: const Color(0xFF261D45),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 0.8),
                    ),
                    child: Icon(
                      Icons.cameraswitch_rounded,
                      color: Colors.white,
                      size: 18.sp,
                    ),
                  ),
                ),
              ),

            if (!isFullScreen && !isThumbnail)
              Positioned(
                right: 12.w,
                bottom: isPinned ? 52.h : 12.h,
                child: Obx(() {
                  final bool held = participant.isOnHold.value;
                  final bool muted = participant.isMuted.value;
                  final bool raised = participant.handRaised.value;
                  if (!held && !muted && !raised) return const SizedBox.shrink();
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (held)
                        Container(
                          margin: EdgeInsets.only(right: (raised || muted) ? 6.w : 0),
                          padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700.withOpacity(0.92),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.pause_rounded, color: Colors.white, size: 12.sp),
                              SizedBox(width: 2.w),
                              Text(
                                'On Hold',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (raised)
                        Container(
                          margin: EdgeInsets.only(right: muted ? 6.w : 0),
                          padding: EdgeInsets.all(5.r),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFB020).withOpacity(0.9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.front_hand_rounded,
                            color: Colors.black,
                            size: 13.sp,
                          ),
                        ),
                      if (muted)
                        Container(
                          padding: EdgeInsets.all(5.r),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEA4335).withOpacity(0.85),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.mic_off_rounded,
                            color: Colors.white,
                            size: 13.sp,
                          ),
                        ),
                    ],
                  );
                }),
              ),
          ],
        ),
        );
      }),
    );

    if (isThumbnail) {
      return GestureDetector(
        onTap: () => onTogglePin?.call(participant.userId),
        child: tileContent,
      );
    }

    return tileContent;
  }

  Widget _badge({required IconData icon, required String text}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: const Color(0xFF5B3FD0),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14.sp),
          SizedBox(width: 5.w),
          Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.sp,
              fontFamily: FontFamily.interSemiBold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundIconBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(6.r),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 18.sp),
      ),
    );
  }

  Widget _pillBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.96),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16.sp, color: const Color(0xFF5B3FD0)),
            SizedBox(width: 4.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.sp,
                fontFamily: FontFamily.interSemiBold,
                color: const Color(0xFF5B3FD0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallback(
      GroupCallParticipant participant, {
        required bool cameraOff,
        required bool isFullScreen,
        bool isThumbnail = false,
      }) {
        final rawImg = (participant.profileImage ?? '').trim();
      final hasCustomImage = !Utility.isNullEmptyOrFalse(rawImg);
      final imageUrl = !hasCustomImage
          ? ''
          : (rawImg.startsWith('http://') || rawImg.startsWith('https://')
              ? rawImg
              : ConstRes.aImageBaseUrl + rawImg);
      return Stack(
        fit: StackFit.expand,
        children: [
          Container(color: const Color(0xFF141024)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: isFullScreen ? 70.r : (isThumbnail ? 18.r : 36.r),
                  backgroundColor: Colors.white12,
                  backgroundImage: hasCustomImage ? NetworkImage(imageUrl) : null,
                  onBackgroundImageError: hasCustomImage ? (_, __) {} : null,
                  child: !hasCustomImage
                      ? Icon(
                    Icons.person,
                    color: Colors.white,
                    size: isFullScreen ? 72.r : (isThumbnail ? 20.r : 40.r),
                  )
                      : null,
                ),
              if (!participant.isLocal && !isThumbnail)
                Obx(() {
                  if (participant.isConnected.value) return const SizedBox.shrink();
                  return Padding(
                    padding: EdgeInsets.only(top: 8.h),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5B3FD0).withOpacity(0.85),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Text(
                        'Ringing...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.sp,
                          fontFamily: FontFamily.interMedium,
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        if (cameraOff && !isThumbnail)
          Positioned(
            top: isFullScreen ? 100.h : 10.h,
            left: 12.w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam_off, color: Colors.white, size: 12.sp),
                  SizedBox(width: 4.w),
                  reausabletext(
                    appL10n.call_cameraOff,
                    fontsize: 11,
                    fontfamily: FontFamily.interMedium,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
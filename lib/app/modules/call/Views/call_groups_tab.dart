import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Model/GroupRes.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/call/widget/call_widget.dart';
import 'package:fgtracker/app/modules/call/widget/group_call_parity_sheets.dart';
import 'package:fgtracker/app/modules/call/Controller/call_controller.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../Core/constant/const_res.dart';
import '../../../Core/util/profile_navigation.dart';
import '../../../Data/Services/group_call_service.dart';
import '../../../routes/app_pages.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/l10n/l10n.dart';
class CallGroupsTab extends StatefulWidget {
  const CallGroupsTab({super.key});

  @override
  State<CallGroupsTab> createState() => _CallGroupsTabState();
}

class _CallGroupsTabState extends State<CallGroupsTab>
    with AutomaticKeepAliveClientMixin<CallGroupsTab> {
  @override
  bool get wantKeepAlive => true;

  final CallController controller = CallController.instance;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Obx(() {
      if (controller.groupsError.isNotEmpty) {
        return LostinternetConnection(
          retry: controller.loadGroups,
          messgae: controller.groupsError,
        );
      }
      if (controller.isGroupsLoading) {
        return const _GroupListSkeleton();
      }
      final List<GroupsResData> groups = controller.filteredGroups;
      if (groups.isEmpty) {
        return _EmptyState(
          message:
              controller.groups.isEmpty
                  ? context.l10n.call_noGroupsYet
                  : context.l10n.call_noGroupsFound,
        );
      }
      return RefreshIndicator(
        color: const Color(0xFF4818F0),
        onRefresh: () async => controller.loadGroups(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 90.h),
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showDirectGroupCallPicker(context),
                      icon: const Icon(Icons.group_add_rounded, size: 18),
                      label: const Text('New Group Call'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4818F0),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: const Color(0xFF4818F0).withValues(alpha: 0.25),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showScheduleCallSheet(context),
                      icon: const Icon(Icons.event_available_rounded, size: 18),
                      label: const Text('Scheduled Calls'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4818F0),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: const Color(0xFF4818F0).withValues(alpha: 0.25),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                  ),
                ],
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
                  for (int index = 0; index < groups.length; index++) ...[
                    if (index > 0)
                      Divider(
                        height: 1,
                        thickness: 0.8,
                        color: const Color(0xFFF1F3F9),
                        indent: 62.w,
                        endIndent: 14.w,
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 10.h,
                      ),
                      child: _GroupTile(group: groups[index]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

Future<void> _initiateGroupCall({
  required dynamic group,
  required bool isVideo,
}) async {
  final BuildContext? ctx = Get.context;
  if (ctx == null) return;
  await GroupCallService.instance.startGroupCall(
    ctx,
    groupId: group.id.toString(),
    groupName: group.groupName ?? appL10n.call_unknownGroup,
    groupProfile: group.groupProfile,
    isVideo: isVideo,
    memberCount: group.memberCount ?? 0,
  );
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group});

  final GroupsResData group;

  void _openGroup() {
    Get.toNamed(
      Routes.groupChatScreen,
      arguments: {
        "groupId": group.id.toString(),
        "groupName": group.groupName ?? "",
        "groupImage": group.groupProfile ?? "",
        "groupCode": group.groupCode ?? "",
        "isCreator": group.isCreator?.toString() ?? "false",
        "isActive": group.isActive?.toString() ?? "false",
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final String groupName = group.groupName ?? context.l10n.call_noNameGroup;
    final int memberCount = group.memberCount ?? 0;
    final String rawProfile = (group.groupProfile ?? '').trim();

    final String groupImageUrl = rawProfile.isEmpty ||
            rawProfile.toLowerCase() == 'null'
        ? ''
        : rawProfile.startsWith('http://') || rawProfile.startsWith('https://')
            ? rawProfile
            : '${ConstRes.aImageBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/${rawProfile.replaceFirst(RegExp(r'^/+'), '')}';
    return GestureDetector(
      onTap: _openGroup,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => showGroupQuickProfile(groupId: group.id, groupName: groupName, groupProfile: group.groupProfile, memberCount: memberCount, onMessage: _openGroup),
            child: ClipOval(
            child: SizedBox(
              width: 42.w,
              height: 42.w,
              child: groupImageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: groupImageUrl,
                      width: 42.w,
                      height: 42.w,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: const Color(0xFFF1F0FE),
                        child: const Icon(
                          Icons.groups_rounded,
                          color: Color(0xFF4818F0),
                          size: 20,
                        ),
                      ),
                      errorWidget: (context, url, error) {
                        AppLog.d('Group DP URL: $url');
                        AppLog.d('Group DP Error: $error');

                        return Container(
                          color: const Color(0xFFF1F0FE),
                          child: const Icon(
                            Icons.groups_rounded,
                            color: Color(0xFF4818F0),
                            size: 20,
                          ),
                        );
                      },
                    )
                  : Container(
                      color: const Color(0xFFF1F0FE),
                      child: const Icon(
                        Icons.groups_rounded,
                        color: Color(0xFF4818F0),
                        size: 20,
                      ),
                    ),
            ),
          ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  groupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interSemiBold,
                    color: const Color(0xFF1E1B4B),
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  context.l10n.common_membersCount(memberCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: const Color(0xFF6B4DFF),
                    fontFamily: FontFamily.interMedium,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          CallActionChip(
            icon: Icons.videocam_rounded,
            onTap: () => _initiateGroupCall(
              group: group,
              isVideo: true,
            ),
          ),
          SizedBox(width: 8.w),
          CallActionChip(
            icon: Icons.call_rounded,
            onTap: () => _initiateGroupCall(
              group: group,
              isVideo: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupListSkeleton extends StatelessWidget {
  const _GroupListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 90.h),
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Column(
              children: [
                for (int i = 0; i < 5; i++) ...[
                  const _GroupSkeletonTile(),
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

class _GroupSkeletonTile extends StatelessWidget {
  const _GroupSkeletonTile();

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
                "Group name placeholder",
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: FontFamily.interSemiBold,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                "Members placeholder",
                style: TextStyle(fontSize: 11.sp),
              ),
            ],
          ),
        ),
        SizedBox(width: 8.w),
        const CallActionChip(icon: Icons.videocam_rounded),
        SizedBox(width: 8.w),
        const CallActionChip(icon: Icons.call_rounded),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 40.h),
      child: Center(
        child: Text(
          message,
          style: TextStyle(
            fontSize: 14.sp,
            color: Colors.grey,
            fontFamily: FontFamily.interRegular,
          ),
        ),
      ),
    );
  }
}

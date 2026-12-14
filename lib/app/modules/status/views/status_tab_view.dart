import 'package:fgtracker/app/Model/status_model.dart';
import 'package:fgtracker/app/modules/status/controller/status_feed_controller.dart';
import 'package:fgtracker/app/modules/status/views/StatusViewScreen.dart';
import 'package:fgtracker/app/modules/status/views/add_status_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class StatusTabView extends StatefulWidget {
  const StatusTabView({super.key});

  @override
  State<StatusTabView> createState() => _StatusTabViewState();
}

class _StatusTabViewState extends State<StatusTabView> {
  StatusFeedController get controller =>
      Get.isRegistered<StatusFeedController>()
          ? Get.find<StatusFeedController>()
          : Get.put(StatusFeedController(), permanent: true);

  @override
  void initState() {
    super.initState();
    controller.ensureLoadedForCurrentUser();
  }

  static const List<List<Color>> _cardGradients = [
    [Color(0xFF5B4CE6), Color(0xFF4335C7)],
    [Color(0xFF0E9F6E), Color(0xFF057A55)],
    [Color(0xFFDB2777), Color(0xFFBE185D)],
    [Color(0xFF2563EB), Color(0xFF1D4ED8)],
    [Color(0xFFD97706), Color(0xFFB45309)],
  ];

  Color? _parseHexColor(String? hex) {
    if (hex == null || hex.trim().isEmpty) return null;
    final clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      return val != null ? Color(val) : null;
    }
    if (clean.length == 8) {
      final val = int.tryParse(clean, radix: 16);
      return val != null ? Color(val) : null;
    }
    return null;
  }

  String _relativeShort(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  String _relativeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) {
      return diff.inHours == 1 ? '1 hour ago' : '${diff.inHours} hours ago';
    }
    return diff.inDays == 1 ? 'Yesterday' : '${diff.inDays} days ago';
  }

  void _openMyStatusOptions() {
    final myStatuses = controller.myStatuses.toList();
    if (myStatuses.isEmpty) {
      Get.to(() => const AddStatusScreen());
      return;
    }
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              SizedBox(height: 14.h),
              ListTile(
                leading: const Icon(Icons.visibility_outlined,
                    color: Color(0xFF5B4CE6)),
                title: Text(
                  appL10n.status_viewMyStatus,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interSemiBold,
                  ),
                ),
                onTap: () {
                  Get.back();
                  Get.to(
                    () => StatusViewScreen(
                      isOwnStatus: true,
                      userName: appL10n.status_myStatus,
                      statuses: myStatuses,
                      currentIndex: 0,
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded,
                    color: Color(0xFF5B4CE6)),
                title: Text(
                  appL10n.status_addToMyStatus,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interSemiBold,
                  ),
                ),
                onTap: () {
                  Get.back();
                  Get.to(() => const AddStatusScreen());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final groups = controller.contactGroups.toList();
      final myStatuses = controller.myStatuses.toList();

      return RefreshIndicator(
        color: const Color(0xFF5B4CE6),
        onRefresh: () => controller.refreshAll(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 90.h),
          children: [
            Text(
              'STORIES',
              style: TextStyle(
                fontSize: 11.sp,
                letterSpacing: 0.9,
                fontFamily: FontFamily.interBold,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 10.h),
            SizedBox(
              height: 144.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: groups.length + 1,
                separatorBuilder: (_, __) => SizedBox(width: 10.w),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildMyStatusCard(myStatuses);
                  }
                  final gIdx = index - 1;
                  return _buildStoryCard(
                    group: groups[gIdx],
                    groups: groups,
                    groupIndex: gIdx,
                  );
                },
              ),
            ),
            SizedBox(height: 18.h),
            Text(
              'RECENT UPDATES',
              style: TextStyle(
                fontSize: 11.sp,
                letterSpacing: 0.9,
                fontFamily: FontFamily.interBold,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 8.h),
            if (groups.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 28.h),
                child: Center(
                  child: Text(
                    'No recent status updates yet',
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.grey.shade500,
                      fontFamily: FontFamily.interMedium,
                    ),
                  ),
                ),
              )
            else
              ...List.generate(groups.length, (i) {
                final group = groups[i];
                final initial = group.user.name.trim().isNotEmpty
                    ? group.user.name.trim()[0].toUpperCase()
                    : '?';
                final hasPic = group.user.profilePic != null &&
                    group.user.profilePic!.isNotEmpty;
                final palette = _cardGradients[i % _cardGradients.length];

                return InkWell(
                  borderRadius: BorderRadius.circular(14.r),
                  onTap: () {
                    if (group.statuses.isEmpty) return;
                    final firstUnviewed =
                        group.statuses.indexWhere((s) => !s.isViewed);
                    Get.to(
                      () => StatusViewScreen(
                        isOwnStatus: false,
                        userName: group.user.name,
                        userAvatar: group.user.profilePic,
                        statuses: group.statuses.toList(),
                        currentIndex: firstUnviewed >= 0 ? firstUnviewed : 0,
                        allContactGroups: groups,
                        initialGroupIndex: i,
                      ),
                    );
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    child: Row(
                      children: [
                        Container(
                          width: 48.w,
                          height: 48.w,
                          padding: EdgeInsets.all(2.5.w),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: group.ringColor,
                              width: 2.2,
                            ),
                          ),
                          child: CircleAvatar(
                            backgroundColor: palette.first,
                            backgroundImage: hasPic
                                ? NetworkImage(group.user.profilePic!)
                                : null,
                            child: !hasPic
                                ? Text(
                                    initial,
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontFamily: FontFamily.interBold,
                                      color: Colors.white,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5.sp,
                                  fontFamily: FontFamily.interBold,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                _relativeAgo(group.latestTimestamp),
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.grey.shade600,
                                  fontFamily: FontFamily.interRegular,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      );
    });
  }

  Widget _buildMyStatusCard(List<StatusItemModel> myStatuses) {
    final bool hasMyStatus = myStatuses.isNotEmpty;
    final last = hasMyStatus ? myStatuses.last : null;
    final String? preview = last == null
        ? null
        : (last.type == 'video' ? last.thumbnailUrl : last.mediaUrl);

    return GestureDetector(
      onTap: _openMyStatusOptions,
      child: Container(
        width: 102.w,
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: const Color(0xFFD6CEFA), width: 1.2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 23.r,
                  backgroundColor: const Color(0xFF94A3B8),
                  backgroundImage: (preview != null && preview.isNotEmpty)
                      ? NetworkImage(preview)
                      : null,
                  child: (preview == null || preview.isEmpty)
                      ? Icon(Icons.person, color: Colors.white, size: 24.sp)
                      : null,
                ),
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    width: 20.w,
                    height: 20.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFF5B4CE6),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(Icons.add, size: 12.sp, color: Colors.white),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Text(
              appL10n.status_myStatus,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: FontFamily.interBold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              hasMyStatus
                  ? appL10n.status_activeCount(myStatuses.length)
                  : 'Add update',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5.sp,
                fontFamily: FontFamily.interSemiBold,
                color: const Color(0xFF5B4CE6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoryCard({
    required ContactStatusGroupModel group,
    required List<ContactStatusGroupModel> groups,
    required int groupIndex,
  }) {
    final latest = group.statuses.isNotEmpty ? group.statuses.last : null;
    final palette = _cardGradients[groupIndex % _cardGradients.length];
    final parsedBg = _parseHexColor(latest?.backgroundColor);
    final String? mediaImg = latest == null
        ? null
        : (latest.type == 'video' ? latest.thumbnailUrl : latest.mediaUrl);
    final bool hasMedia = mediaImg != null && mediaImg.isNotEmpty;
    final hasAvatar =
        group.user.profilePic != null && group.user.profilePic!.isNotEmpty;
    final initial = group.user.name.trim().isNotEmpty
        ? group.user.name.trim()[0].toUpperCase()
        : '?';

    return GestureDetector(
      onTap: () {
        if (group.statuses.isEmpty) return;
        final firstUnviewed = group.statuses.indexWhere((s) => !s.isViewed);
        Get.to(
          () => StatusViewScreen(
            isOwnStatus: false,
            userName: group.user.name,
            userAvatar: group.user.profilePic,
            statuses: group.statuses.toList(),
            currentIndex: firstUnviewed >= 0 ? firstUnviewed : 0,
            allContactGroups: groups,
            initialGroupIndex: groupIndex,
          ),
        );
      },
      child: Container(
        width: 102.w,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18.r),
          gradient: parsedBg != null
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [parsedBg, parsedBg.withValues(alpha: 0.85)],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: palette,
                ),
          image: hasMedia
              ? DecorationImage(
                  image: NetworkImage(mediaImg),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.28),
                    BlendMode.darken,
                  ),
                )
              : null,
        ),
        padding: EdgeInsets.all(10.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32.w,
              height: 32.w,
              padding: EdgeInsets.all(2.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.8),
              ),
              child: CircleAvatar(
                backgroundColor: Colors.black87,
                backgroundImage:
                    hasAvatar ? NetworkImage(group.user.profilePic!) : null,
                child: !hasAvatar
                    ? Text(
                        initial,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontFamily: FontFamily.interBold,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
            ),
            const Spacer(),
            if (latest != null &&
                latest.type == 'text' &&
                latest.content.trim().isNotEmpty) ...[
              Text(
                latest.content.trim(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
              const Spacer(),
            ],
            Text(
              group.user.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontFamily: FontFamily.interBold,
                color: Colors.white,
              ),
            ),
            Text(
              _relativeShort(group.latestTimestamp),
              style: TextStyle(
                fontSize: 10.sp,
                color: Colors.white.withValues(alpha: 0.85),
                fontFamily: FontFamily.interMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

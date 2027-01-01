import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Model/status_model.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/modules/status/controller/status_feed_controller.dart';
import 'package:fgtracker/app/modules/status/views/StatusViewScreen.dart';
import 'package:fgtracker/app/modules/status/views/add_status_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class StatusSection extends StatefulWidget {
  const StatusSection({super.key});

  @override
  State<StatusSection> createState() => _StatusSectionState();
}

class _StatusSectionState extends State<StatusSection> {
  final GlobalKey _myStatusKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The feed controller is permanent: after logging in with another
    // account it must load that account's statuses (doc 07).
    controller.ensureLoadedForCurrentUser();
  }

  StatusFeedController get controller =>
      Get.isRegistered<StatusFeedController>()
          ? Get.find<StatusFeedController>()
          : Get.put(StatusFeedController(), permanent: true);

  void _showPrivacySheet() {
    final options = [
      {
        'label': appL10n.status_allContacts,
        'value': 'ALL_CONTACTS',
        'icon': Icons.public_rounded,
      },
      {
        'label': appL10n.status_exceptContacts,
        'value': 'EXCEPT_USERS',
        'icon': Icons.person_remove_alt_1_rounded,
      },
      {
        'label': appL10n.status_onlyShareWith,
        'value': 'ONLY_SHARE_WITH',
        'icon': Icons.lock_outline_rounded,
      },
    ];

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              reausabletext(
                appL10n.status_privacyTitle,
                fontsize: 16.sp,
                fontfamily: FontFamily.interBold,
                color: Colors.black87,
              ),
              SizedBox(height: 12.h),
              ...options.map((opt) {
                final label = opt['label'] as String;
                final value = opt['value'] as String;
                final icon = opt['icon'] as IconData;
                return Obx(() {
                  final selected = controller.defaultPrivacyType.value == value;
                  return InkWell(
                    onTap: () {
                      controller.defaultPrivacyType.value = value;
                      Get.back();
                    },
                    borderRadius: BorderRadius.circular(12.r),
                    child: Container(
                      margin: EdgeInsets.only(bottom: 8.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 14.h,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFE9E7FF)
                            : const Color(0xFFF7F7FB),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF6B4DFF)
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            icon,
                            color: const Color(0xFF6B4DFF),
                            size: 22.sp,
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: reausabletext(
                              label,
                              fontsize: 14.sp,
                              fontfamily: FontFamily.interMedium,
                              color: Colors.black87,
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_circle_rounded,
                              color: const Color(0xFF6B4DFF),
                              size: 20.sp,
                            ),
                        ],
                      ),
                    ),
                  );
                });
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showMyStatusPopup() {
    final RenderBox? box =
        _myStatusKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final Offset pos = box.localToGlobal(Offset.zero);
    final Size size = box.size;

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: "MyStatusMenu",
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(dialogContext).pop(),
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              left: pos.dx.clamp(
                8.0,
                MediaQuery.of(dialogContext).size.width - 190.w,
              ),
              top: pos.dy + size.height - 18.h,
              child: Material(
                color: Colors.transparent,
                child: FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                    alignment: Alignment.topLeft,
                    child: Container(
                      width: 175.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (controller.myStatuses.isNotEmpty) ...[
                            _popupTile(
                              icon: Icons.visibility_outlined,
                              title: appL10n.status_viewMyStatus,
                              onTap: () {
                                Navigator.of(dialogContext).pop();
                                Get.to(
                                  () => StatusViewScreen(
                                    isOwnStatus: true,
                                    userName: appL10n.status_myStatus,
                                    statuses: controller.myStatuses.toList(),
                                    currentIndex: 0,
                                  ),
                                );
                              },
                            ),
                            Divider(
                              height: 1,
                              color: Colors.grey.withValues(alpha: 0.15),
                              indent: 12.w,
                              endIndent: 12.w,
                            ),
                          ],
                          _popupTile(
                            icon: Icons.add_circle_outline_rounded,
                            title: appL10n.status_addToMyStatus,
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              Get.to(() => const AddStatusScreen());
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _popupTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = const Color(0xFF6B4DFF),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: Row(
          children: [
            Icon(icon, size: 18.sp, color: color),
            SizedBox(width: 10.w),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interMedium,
                  color: color,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 16.w, right: 16.w, top: 0, bottom: 4.h),
          child: reausabletext(
            context.l10n.status_title,
            fontsize: 15.5.sp,
            fontfamily: FontFamily.interBold,
            color: Colors.black87,
          ),
        ),
        SizedBox(
          height: 38.h,
          child: Obx(() {
            final groups = controller.contactGroups.toList();
            final myStatuses = controller.myStatuses.toList();
            final hasMyStatus = myStatuses.isNotEmpty;

            return ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              itemCount: groups.length + 1,
              separatorBuilder: (_, __) => SizedBox(width: 8.w),
              itemBuilder: (context, index) {
                if (index == 0) {
                  final lastStatus = hasMyStatus ? myStatuses.last : null;
                  final myPreviewImage = lastStatus == null
                      ? null
                      : (lastStatus.type == 'video'
                          ? lastStatus.thumbnailUrl
                          : lastStatus.mediaUrl);

                  return _statusItem(
                    key: _myStatusKey,
                    name: context.l10n.status_myStatus,
                    subtitle: hasMyStatus ? context.l10n.status_activeCount(myStatuses.length) : '',
                    image: myPreviewImage,
                    borderColor: const Color(0xFF6B4DFF),
                    dotColor: null,
                    isMe: true,
                    onTap: _showMyStatusPopup,
                  );
                }

                final int groupIndex = index - 1;
                if (groupIndex < 0 || groupIndex >= groups.length) {
                  return const SizedBox.shrink();
                }

                final ContactStatusGroupModel group = groups[groupIndex];
                final bool isHighlighted =
                    controller.highlightedUserIds.contains(group.user.id);

                return Obx(() {
                  ContactNameResolver.instance.version.value;
                  final resolvedName = ContactNameResolver.instance.resolve(
                    phone: group.user.mobileNo,
                    countryCode: group.user.countryCode,
                    dbName: group.user.name,
                  );
                  return _statusItem(
                    name: resolvedName,
                    subtitle: group.isAllViewed
                        ? context.l10n.status_viewed
                        : context.l10n.status_new,
                    image: group.user.profilePic,
                    borderColor: isHighlighted
                        ? const Color(0xFF6B4DFF)
                        : group.ringColor,
                    dotColor: group.ringColor,
                    isMe: false,
                    onTap: () {
                      if (group.statuses.isEmpty) return;
                      final firstUnviewedIndex =
                          group.statuses.indexWhere((s) => !s.isViewed);
                      Get.to(
                        () => StatusViewScreen(
                          isOwnStatus: false,
                          userName: resolvedName,
                          userAvatar: group.user.profilePic,
                          statuses: group.statuses.toList(),
                          currentIndex:
                              firstUnviewedIndex >= 0 ? firstUnviewedIndex : 0,
                          allContactGroups: groups,
                          initialGroupIndex: groupIndex,
                        ),
                      );
                    },
                  );
                });
              },
            );
          }),
        ),
        SizedBox(height: 4.h),
      ],
    );
  }

  Widget _statusItem({
    Key? key,
    required String name,
    required String subtitle,
    required String? image,
    required Color borderColor,
    required Color? dotColor,
    required bool isMe,
    required VoidCallback onTap,
  }) {
    final bool hasImage = image != null && image.isNotEmpty;
    final String initial =
        name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(5.w, 4.h, 10.w, 4.h),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFF6F4FF) : Colors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: isMe ? const Color(0xFFD6CEFA) : const Color(0xFFECE9FA),
            width: 1,
          ),
          boxShadow: isMe
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.025),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (isMe && !hasImage)
                  Container(
                    width: 28.w,
                    height: 28.w,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9E5FF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      color: const Color(0xFF5B4CE6),
                      size: 16.sp,
                    ),
                  )
                else
                  Container(
                    width: 28.w,
                    height: 28.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isMe
                          ? const Color(0xFFE9E7FF)
                          : const Color(0xFFDCE8FA),
                      border: Border.all(color: borderColor, width: 1.5),
                      image: hasImage
                          ? DecorationImage(
                              image: NetworkImage(image),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: !hasImage
                        ? Text(
                            initial,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontFamily: FontFamily.interBold,
                              color: const Color(0xFF1F2A44),
                            ),
                          )
                        : null,
                  ),
                if (!isMe && dotColor != null)
                  Positioned(
                    bottom: -1,
                    right: -1,
                    child: Container(
                      width: 10.w,
                      height: 10.w,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.6),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(width: 8.w),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 96.w),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

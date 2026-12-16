import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/connected_members_helper.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Shared styling constants for FG Tracker connected-member picker sheets
/// (group add-member modal, 1-to-1 call escalation add-participant sheet, etc.).
class ConnectedMemberPickerStyles {
  ConnectedMemberPickerStyles._();

  static const Color primaryPurple = Color(0xFF5045B9);

  static String? resolveAvatarUrl(String? raw) {
    final clean = (raw ?? '').trim();
    if (clean.isEmpty) return null;
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    return '${ConstRes.aImageBaseUrl}$clean';
  }
}

/// Lifts a modal sheet above the on-screen keyboard without rebuilding its
/// scrollable body on every keyboard inset animation frame.
class KeyboardAwareModalSheet extends StatelessWidget {
  const KeyboardAwareModalSheet({
    super.key,
    required this.maxHeight,
    required this.child,
  });

  final double maxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final room = MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).top -
        inset;
    final height = room < maxHeight ? room : maxHeight;
    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SizedBox(height: height < 0 ? 0 : height, child: child),
    );
  }
}

/// Shared modal drag handle + title/subtitle + close button header matching
/// FG Tracker's bottom-sheet visual system.
class ConnectedMemberPickerHeader extends StatelessWidget {
  const ConnectedMemberPickerHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: EdgeInsets.only(top: 10.h, bottom: 6.h),
          width: 40.w,
          height: 4.h,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(2.r),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                color: Colors.grey.shade600,
                onPressed: onClose ?? () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shared rounded light-grey search pill used inside member picker sheets.
class ConnectedMemberSearchField extends StatelessWidget {
  const ConnectedMemberSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      child: Container(
        height: 42.h,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: Colors.grey.shade200),
        ),
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: Colors.grey.shade500, size: 20.sp),
            SizedBox(width: 8.w),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                style: TextStyle(fontSize: 14.sp, color: const Color(0xFF1E202B)),
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: TextStyle(
                    fontSize: 13.sp,
                    color: Colors.grey.shade400,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (controller.text.isNotEmpty)
              GestureDetector(
                onTap: onClear,
                child: Icon(
                  Icons.clear_rounded,
                  color: Colors.grey.shade500,
                  size: 18.sp,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shared banner shown when phone contacts permission is turned off.
class ConnectedMemberPermissionBanner extends StatelessWidget {
  const ConnectedMemberPermissionBanner({
    super.key,
    this.accentColor = ConnectedMemberPickerStyles.primaryPurple,
    this.onEnablePressed,
  });

  final Color accentColor;
  final Future<void> Function()? onEnablePressed;

  Future<void> _defaultEnableFlow() async {
    await ConnectedMembersHelper.requestOrOpenContactsSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: const Color(0xFFFFE082)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.contacts_outlined,
            size: 18.sp,
            color: const Color(0xFFF57F17),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              context.l10n.groupAdmin_contactsPermissionOff,
              style: TextStyle(
                fontSize: 11.sp,
                color: const Color(0xFF5D4037),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            key: const ValueKey('connected_member_enable_contacts'),
            onTap: () async {
              if (onEnablePressed != null) {
                await onEnablePressed!();
              } else {
                await _defaultEnableFlow();
              }
            },
            child: Padding(
              padding: EdgeInsets.only(left: 6.w),
              child: Text(
                context.l10n.groupAdmin_enable,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared user candidate row rendering avatar, name, phone, source badge
/// (Saved Contact / Your Groups), and configurable trailing action control.
class ConnectedMemberRowTile extends StatelessWidget {
  const ConnectedMemberRowTile({
    super.key,
    required this.candidate,
    required this.trailing,
    this.onTap,
    this.fallbackName = 'Member',
  });

  final ConnectedMemberCandidate candidate;
  final Widget trailing;
  final VoidCallback? onTap;
  final String fallbackName;

  @override
  Widget build(BuildContext context) {
    final u = candidate.user;
    final rawName = (u.name ?? '').trim();
    final name = rawName.isEmpty ? fallbackName : rawName;
    final phone = u.mobileNo ?? '';
    final imgUrl = ConnectedMemberPickerStyles.resolveAvatarUrl(u.profileImage);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 4.w),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22.r,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: imgUrl != null ? NetworkImage(imgUrl) : null,
              child: imgUrl == null
                  ? DefaultProfileAvatar(size: 44.r, iconSize: 22.sp)
                  : null,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E202B),
                    ),
                  ),
                  if (phone.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      phone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (candidate.tag.isNotEmpty) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        candidate.isSavedContact
                            ? Icons.contacts_rounded
                            : Icons.groups_rounded,
                        size: 11.sp,
                        color: candidate.isSavedContact
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFF5E35B1),
                      ),
                      SizedBox(width: 3.w),
                      Text(
                        candidate.shortTag,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                          color: candidate.isSavedContact
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFF5E35B1),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 5.h),
                ],
                trailing,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared skeleton shimmer matching the real connected-member rows.
class ConnectedMemberSkeletonList extends StatelessWidget {
  const ConnectedMemberSkeletonList({
    super.key,
    required this.trailingPlaceholderBuilder,
    this.itemCount = 8,
  });

  final Widget Function() trailingPlaceholderBuilder;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final placeholder = ConnectedMemberCandidate(
      user: UserListData(
        name: 'Loading member name',
        mobileNo: '+91 98765 43210',
      ),
      isSavedContact: true,
      isInOtherGroup: false,
    );
    return Skeletonizer(
      key: const ValueKey('add_member_skeleton'),
      enabled: true,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        itemCount: itemCount,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: Colors.grey.shade100, indent: 56.w),
        itemBuilder: (_, __) => ConnectedMemberRowTile(
          candidate: placeholder,
          trailing: trailingPlaceholderBuilder(),
        ),
      ),
    );
  }
}

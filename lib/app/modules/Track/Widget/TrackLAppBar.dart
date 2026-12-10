import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/l10n/l10n.dart';

AppBar buildTrackAppBar(
  BuildContext context, {
  required String groupName,
  void Function()? onPressMembers,
  void Function()? onPressRefresh,
  void Function()? onPressTheme,
  void Function()? onSearch,
  void Function()? onShare,
}) {
  return AppBar(
    backgroundColor: ToggleThemeData.darkPurple,
    flexibleSpace: Container(
      decoration: const BoxDecoration(
        gradient: ToggleThemeData.joinGroupGradient,
      ),
    ),
    elevation: 4,
    centerTitle: false,
    leadingWidth: AppBarStyle.leadingWidth,
    leading: AppBarStyle.leading(onTap: () => Navigator.pop(context)),
    title: reausabletext(
      groupName,
      fontsize: 20,
      widths: 200,
      color: AppColors.white,
      fontweight: FontWeight.bold,
    ),
    actions: [
      reausableIcon(
        icon: Icons.search,
        size: 28,
        color: ToggleThemeData.white,
        ontap: onSearch,
      ),
      SizedBox(width: 15.w),
      PopupMenuButton<String>(
        onSelected: (value) {},
        color: AppColors.white,
        elevation: 5,
        offset: const Offset(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        icon: Icon(
          Icons.more_vert,
          color: AppColors.white,
          size: 26.sp,
        ),
        itemBuilder: (context) => [
          popupItem(
            context: context,
            value: "members",
            icon: Icons.groups,
            text: context.l10n.track_menuMembers,
            onTap: onPressMembers,
          ),
          dividerMenuItem(),
          popupItem(
            context: context,
            value: "refresh_Maps",
            icon: Icons.refresh,
            text: context.l10n.track_menuRefreshMap,
            onTap: onPressRefresh,
          ),
          dividerMenuItem(),
          popupItem(
            context: context,
            value: "theme",
            icon: Icons.layers,
            text: context.l10n.track_menuTheme,
            onTap: onPressTheme,
          ),
          if (onShare != null) ...[
            dividerMenuItem(),
            popupItem(
              context: context,
              value: "share",
              icon: Icons.share_rounded,
              text: context.l10n.common_share,
              onTap: onShare,
            ),
          ],
        ],
      ),
      SizedBox(width: 10.w),
    ],
  );
}

PopupMenuItem<String> popupItem({
  required BuildContext context,
  required String value,
  required IconData icon,
  required String text,
  void Function()? onTap,
}) {
  return PopupMenuItem<String>(
    value: value,
    onTap: () {
      onTap?.call();
    },
    padding: EdgeInsets.symmetric(
      horizontal: 12.w,
      vertical: 8.h,
    ),
    child: Row(
      children: [
        Container(
          height: 32.h,
          width: 32.w,
          decoration: BoxDecoration(
            color: ToggleThemeData.darkPurple.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18.sp,
            color: ToggleThemeData.darkPurple,
          ),
        ),
        SizedBox(width: 12.w),
        // Flexible (not AutoFitText): the popup menu measures intrinsic
        // widths, which LayoutBuilder cannot report. A long label wraps.
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15.sp,
              color: AppColors.primaryText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

PopupMenuEntry<String> dividerMenuItem() {
  return PopupMenuItem(
    enabled: false,
    height: 1,
    padding: EdgeInsets.zero,
    child: Container(
      height: 1,
      margin: EdgeInsets.symmetric(horizontal: 0),
      color: AppColors.textbordercolor,
    ),
  );
}

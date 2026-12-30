import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Model/GroupRes.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Group/Views/QrScreen.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Group/controller/MemberController.dart';
import 'package:fgtracker/app/modules/Group/widgets/group_membership_sheet.dart';
import 'package:fgtracker/app/modules/home/Views/LiveStatus/components/live_status_empty_state.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../Core/constant/const_res.dart';
import '../../../../Core/util/profile_navigation.dart';
import '../../widgets/chat_history_widgets.dart' show ChatRefreshFailedBar;

class GroupsListScreen extends StatefulWidget {
  const GroupsListScreen({super.key});

  @override
  State<GroupsListScreen> createState() => _GroupsListScreenState();
}

class _GroupsListScreenState extends State<GroupsListScreen> {
  final GroupController groupController = Get.isRegistered<GroupController>()
      ? Get.find<GroupController>()
      : Get.put(GroupController());
  final TextEditingController _searchController = TextEditingController();
  final RxString _searchQuery = "".obs;

  final ScrollController _scrollController = ScrollController();
  final RxBool _isSearchCollapsed = false.obs;

  @override
  void initState() {
    super.initState();
    groupController.getGroupData();
    _scrollController.addListener(() {
      if (_scrollController.offset > 40 && !_isSearchCollapsed.value) {
        _isSearchCollapsed.value = true;
      } else if (_scrollController.offset <= 40 && _isSearchCollapsed.value) {
        _isSearchCollapsed.value = false;
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FB),
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            Obx(() => AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: _isSearchCollapsed.value
                  ? const SizedBox(width: double.infinity)
                  : _buildSearchBar(),
            )),

            SizedBox(height: _isSearchCollapsed.value ? 5.h : 10.h),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: AutoFitText(
                      context.l10n.groupInfo_allGroups,
                      style: TextStyle(
                        fontSize: 18.sp.sp,
                        fontFamily: FontFamily.interSemiBold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Obx(() => reausabletext(
                    context.l10n.groupInfo_totalCount(_filteredGroups().length),
                    fontsize: 12.sp,
                    fontfamily: FontFamily.interMedium,
                    color: const Color(0xff5045B9),
                  )),
                ],
              ),
            ),
            SizedBox(height: 10.h),
            Expanded(
              child: Obx(() {
                if (groupController.responseError.value.isNotEmpty) {
                  return LostinternetConnection(
                    retry: groupController.getGroupData,
                    messgae: groupController.responseError.value.toString(),
                  );
                }
                // Skeleton only when there is nothing to show yet: cached /
                // earlier groups stay visible during a refresh (doc 07).
                final bool isLoading = groupController.groupDataLoading.value &&
                    groupController.groupData.isEmpty;
                final List<GroupsResData> data =
                isLoading ? [] : _filteredGroups();
                final bool refreshFailed = groupController.refreshFailed.value;

                if (!isLoading && data.isEmpty) {
                  final bool isSearching = _searchQuery.value.isNotEmpty;
                  return RefreshIndicator(
                    color: const Color(0xff5045B9),
                    onRefresh: () async {
                      await groupController.getGroupData();
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      children: [
                        SizedBox(height: 60.h),
                        LiveStatusEmptyState(
                          icon: isSearching
                              ? Icons.search_off_rounded
                              : Icons.groups_rounded,
                          title: isSearching
                              ? context.l10n
                                  .groupInfo_noGroupFound(_searchQuery.value)
                              : context.l10n.groupInfo_noGroupsYet,
                          subtitle: isSearching
                              ? 'Try searching with a different group name.'
                              : 'Create or join a group to start messaging.',
                        ),
                      ],
                    ),
                  );
                }

                final list = RefreshIndicator(
                  color: const Color(0xff5045B9),
                  onRefresh: () async {
                    await groupController.getGroupData();
                  },
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 5.h),
                    physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics()),
                    itemCount: isLoading ? 5 : data.length,
                    separatorBuilder: (_, __) => SizedBox(height: 14.h),
                    itemBuilder: (context, index) {
                      final GroupsResData? group =
                      isLoading ? null : data[index];
                      return _buildGroupCard(context, group, isLoading);
                    },
                  ),
                );
                if (!refreshFailed) return list;
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 6.h),
                      child: ChatRefreshFailedBar(
                        visible: true,
                        onRetry: groupController.getGroupData,
                      ),
                    ),
                    Expanded(child: list),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFF6F5FB),
      // Same bar while the list scrolls (M3 tinted / elevated it before,
      // and the back button looked broken).
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      scrolledUnderElevation: AppBarStyle.scrolledUnderElevation,
      elevation: 0,
      automaticallyImplyLeading: false,
      toolbarHeight: 75.h,
      titleSpacing: 16.w,
      title: Row(
        children: [
          AppBackButton(onTap: () => Get.back()),
          SizedBox(width: 14.w),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AutoFitText(
                  context.l10n.groupInfo_allGroups,
                  style: TextStyle(
                    fontSize: 20.sp.sp,
                    fontFamily: FontFamily.interSemiBold,
                    color: Colors.black87,
                  ),
                ),
                AutoFitText(
                  context.l10n.groupInfo_allGroupsSubtitle,
                  style: TextStyle(
                    fontSize: 12.sp.sp,
                    fontFamily: FontFamily.interMedium,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Obx(() => AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child));
          },
          child: _isSearchCollapsed.value
              ? GestureDetector(
            key: const ValueKey('search_icon'),
            onTap: () {
              _scrollController.animateTo(0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut);
            },
            child: Padding(
              padding: EdgeInsets.only(right: 12.w),
              child: Icon(
                Icons.search_rounded,
                color: const Color(0xff5045B9),
                size: 26.sp,
              ),
            ),
          )
              : const SizedBox.shrink(key: ValueKey('empty_search')),
        )),

        // Notification bell hidden here; only the Home screen shows it
//         Padding(
//           padding: EdgeInsets.only(right: 20.w),
//           child: Stack(
//             clipBehavior: Clip.none,
//             children: [
//               Icon(
//                 Icons.notifications_none_rounded,
//                 size: 28.sp,
//                 color: const Color(0xff5045B9),
//               ),
//               Positioned(
//                 right: 2,
//                 top: 2,
//                 child: Container(
//                   height: 8.h,
//                   width: 8.h,
//                   decoration: const BoxDecoration(
//                     color: Colors.red,
//                     shape: BoxShape.circle,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
      child: Container(
        height: 45.h,
        padding: EdgeInsets.symmetric(horizontal: 15.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: Colors.grey.shade500, size: 22.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (val) => _searchQuery.value = val,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: FontFamily.interMedium,
                  color: Colors.black87,
                ),
                decoration: InputDecoration(
                  hintText: context.l10n.groupInfo_searchGroupsHint,
                  hintStyle: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13.sp,
                    fontFamily: FontFamily.interRegular,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            Obx(() {
              if (_searchQuery.value.isEmpty) return const SizedBox.shrink();
              return GestureDetector(
                onTap: () {
                  _searchController.clear();
                  _searchQuery.value = "";
                  FocusScope.of(context).unfocus();
                },
                child: Icon(Icons.close, size: 18.sp, color: Colors.grey),
              );
            })
          ],
        ),
      ),
    );
  }

  List<GroupsResData> _filteredGroups() {
    final all = groupController.groupData;
    if (_searchQuery.value.trim().isEmpty) return all;
    final q = _searchQuery.value.toLowerCase();
    return all.where((g) {
      final name = (g.groupName ?? "").toLowerCase();
      final code = (g.groupCode ?? "").toLowerCase();
      return name.contains(q) || code.contains(q);
    }).toList();
  }

  Widget _buildGroupCard(
      BuildContext context, GroupsResData? data, bool isLoading) {
    final bool isActive = data?.isActive ?? false;
    final bool isCreator = data?.isCreator ?? false;
    final String rawProfile = (data?.groupProfile ?? '').trim();

    final String groupImageUrl = rawProfile.isEmpty ||
        rawProfile.toLowerCase() == 'null'
        ? ''
        : rawProfile.startsWith('http://') ||
        rawProfile.startsWith('https://')
        ? rawProfile
        : '${ConstRes.aImageBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/${rawProfile.replaceFirst(RegExp(r'^/+'), '')}';

    return Skeletonizer(
      enabled: isLoading,
      child: GestureDetector(
        onTap: () {
          if (data == null) return;
          if (isActive) {
            Get.toNamed(Routes.groupChatScreen, arguments: {
              "groupId": data.id.toString(),
              "groupName": data.groupName ?? "",
              "groupImage": data.groupProfile ?? "",
              "groupDesc": data.groupDesc ?? "",
              "groupCode": data.groupCode ?? "",
              "isCreator": data.isCreator?.toString() ?? "false",
              "isActive": data.isActive?.toString() ?? "false",
            })?.then((value) {
              if (value == true) {
                groupController.getGroupData();
              } else {
                // Name / image may have changed inside the group → refresh quietly
                groupController.refreshGroupListSilently();
              }
            });
          }
        },
        child: Opacity(
          opacity: isActive ? 1.0 : 0.7,
          child: Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: data == null ? null : () => showGroupQuickProfile(groupId: data.id, groupName: data.groupName, groupProfile: data.groupProfile, memberCount: data.memberCount),
                  child: ClipOval(
                  child: SizedBox(
                    height: 50.h,
                    width: 50.h,
                    child: groupImageUrl.isNotEmpty
                        ? CachedNetworkImage(
                      imageUrl: groupImageUrl,
                      width: 50.h,
                      height: 50.h,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF8B78FF), Color(0xFF6A5AE0)],
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.groups_rounded,
                          color: Colors.white,
                          size: 28.sp,
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF8B78FF), Color(0xFF6A5AE0)],
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.groups_rounded,
                          color: Colors.white,
                          size: 28.sp,
                        ),
                      ),
                    )
                        : Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF8B78FF), Color(0xFF6A5AE0)],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.groups_rounded,
                        color: Colors.white,
                        size: 28.sp,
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: reausabletext(
                              data?.groupName ?? appL10n.groupInfo_unnamedGroup,
                              fontsize: 14.sp,
                              fontfamily: FontFamily.interSemiBold,
                              color: Colors.black87,
                              maxline: 1,
                              textoverflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8.w, vertical: 3.h),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? const Color(0xFFE7F8EC)
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: reausabletext(
                              isActive
                                  ? appL10n.groupInfo_active
                                  : appL10n.groupInfo_inactive,
                              fontsize: 10.sp,
                              color: isActive
                                  ? const Color(0xFF2BB673)
                                  : Colors.grey.shade600,
                              fontfamily: FontFamily.interMedium,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          if (isCreator)
                            Transform.scale(
                              scale: 0.7,
                              child: CupertinoSwitch(
                                value: isActive,
                                activeTrackColor: const Color(0xff5045B9),
                                inactiveTrackColor: Colors.grey.shade300,
                                onChanged: (value) {
                                  if (data == null) return;
                                  groupController.updateGroup(
                                    groupController,
                                    groupId: data.id.toString(),
                                    groupStatus: value.toString(),
                                  );
                                },
                              ),
                            )
                        ],
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                _infoColumn(
                                  title: appL10n.groupInfo_teamCode,
                                  value: data?.groupCode ?? "--",
                                  showCopy: true,
                                  flex: 3,
                                  onCopy: () {
                                    Clipboard.setData(ClipboardData(
                                        text: data?.groupCode ?? ""));
                                    Utils().fluttertoast(appL10n.groupInfo_groupCodeCopied);
                                  },
                                ),
                                _vDivider(),
                                _infoColumn(
                                  title: appL10n.groupInfo_createdBy,
                                  value: isCreator
                                      ? appL10n.common_you
                                      : appL10n.groupInfo_admin,
                                  flex: 2,
                                ),
                                _vDivider(),
                                _infoColumn(
                                  title: appL10n.groupInfo_members,
                                  value: data?.memberCount?.toString() ?? "0",
                                  flex: 2,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          if (isActive)
                            GestureDetector(
                              onTap: () {
                                if (data == null) return;
                                QrCodeBottomSheet.show(
                                  context,
                                  groupName: data.groupName ?? appL10n.groupInfo_group,
                                  groupCode: data.groupCode ?? "",
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.all(7.r),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xff5045B9),
                                    width: 1.4,
                                  ),
                                ),
                                child: Icon(
                                  Icons.qr_code_2_rounded,
                                  size: 20.sp,
                                  color: const Color(0xff5045B9),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (!isActive && !isCreator) ...[
                        SizedBox(height: 10.h),
                        GestureDetector(
                          onTap: () {
                            if (data == null) return;
                            CommonDialog.ConfirmationDialog(
                              title: appL10n.groupInfo_areYouSure,
                              content: appL10n.groupInfo_exitGroupQuestion,
                              onConfirm: () {
                                Get.back();
                                MemberController().exitGroup(
                                  context,
                                  groupId: data.id.toString(),
                                  userId: Global.storageServices
                                      .get(PrefConst.userId)
                                      .toString(),
                                  onSuccess: (success) {
                                    if (success) {
                                      groupController.groupData
                                          .removeWhere((g) => g.id == data.id);

                                      groupController.getGroupData();
                                      // Already on the All Group List: no navigation.
                                      GroupMembershipSheet.showLeft(
                                        groupName: data.groupName ?? appL10n.groupInfo_group,
                                        groupImage: data.groupProfile,
                                        memberCount: data.memberCount,
                                      );
                                    }
                                  },
                                );
                              },
                            );
                          },
                          child: Container(
                            width: double.maxFinite,
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 7.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xffB3261E),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: AutoFitText(
                                    appL10n.groupInfo_exitGroup,
                                    style: TextStyle(
                                      fontFamily: FontFamily.interSemiBold,
                                      fontSize: 11.sp,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.exit_to_app_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoColumn({
    required String title,
    required String value,
    bool showCopy = false,
    VoidCallback? onCopy,
    int flex = 1,
  }) {
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          reausabletext(
            title,
            fontsize: 9.sp,
            color: Colors.grey.shade600,
            fontfamily: FontFamily.interRegular,
          ),
          SizedBox(height: 4.h),
          Row(
            children: [
              Flexible(
                child: reausabletext(
                  value,
                  fontsize: 11.sp,
                  color: const Color(0xff5045B9),
                  fontfamily: FontFamily.interSemiBold,
                  maxline: 1,
                  textoverflow: TextOverflow.ellipsis,
                ),
              ),
              if (showCopy) ...[
                SizedBox(width: 4.w),
                GestureDetector(
                  onTap: onCopy,
                  child: Icon(Icons.copy,
                      size: 12.sp, color: Colors.grey.shade600),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _vDivider() {
    return Container(
      height: 26.h,
      width: 1,
      margin: EdgeInsets.symmetric(horizontal: 6.w),
      color: Colors.grey.shade300,
    );
  }
}

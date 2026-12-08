import 'dart:developer';
import 'package:fgtracker/app/global_widget/app_back_button.dart';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Model/PrivateChatModel.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/modules/status/views/status_section.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import '../../../Core/constant/const_res.dart';
import '../../../Core/util/message_preview_builder.dart';
import '../Controller/chat_list_logic.dart';
import '../widgets/chat_list_row_widgets.dart';
import '../widgets/chat_history_widgets.dart'
    show ChatHistoryErrorState, ChatRefreshFailedBar;
import '../../../Core/values/Dialog/Common_dialog.dart';
import '../../../routes/app_pages.dart';
import '../../home/Controller/total_group_controller.dart';
import '../Controller/chat_list_controller.dart';
import '../widgets/custom_dropdown_menu.dart';
import '../widgets/custom_dropdown_menu.dart' as CustomDropdownMenu;
import 'ArchivedChatsScreen.dart';
import 'package:fgtracker/app/Core/util/arc_log.dart'; // TODO(arc-diagnostics)
import '../../../Core/util/chat_navigation.dart';
import '../../../Core/util/profile_navigation.dart';
import 'new_chat_screen.dart';
import '../Controller/ForwardMessageController.dart';
import '../Controller/newChat_controller.dart';

import 'package:fgtracker/app/Core/values/colorPool.dart';
import 'package:fgtracker/app/Model/GroupChatListModel.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';

class ChatListScreen extends StatelessWidget {
  ChatListScreen({super.key});

  // Reuses the session-wide store created by HomeController (Get.put keeps an
  // existing instance), so leaving this screen no longer stops the sockets.
  final ChatListController controller = Get.put(ChatListController())
    ..onChatListOpened();

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NewChatController.preWarm();
      ForwardMessageController.preWarm();
    });
    // Single Unified WhatsApp Chat List Screen:
    // TabBar and legacy separate Groups Tab are commented out as requested.
    // Both 1-to-1 chats and group chats are now presented in a single unified list.
    return Obx(
      () => PopScope(
        canPop: !controller.isSearching.value,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (controller.isSearching.value) {
            controller.closeSearch();
          }
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFF8F7FF),
          appBar: _buildAppBar(),
          floatingActionButton: FloatingActionButton(
            onPressed: () => Get.to(() => const NewChatScreen()),
            backgroundColor: const Color(0xFF5B4CE6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.r),
            ),
            elevation: 4,
            child: const Icon(
              Icons.add_comment_outlined,
              color: Colors.white,
            ),
          ),
          bottomNavigationBar: const QuickCommunicationBar(),
          body: _AllChatsBody(controller: controller),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(70.h),
      child: Obx(
        () => controller.isSearching.value
            ? _buildSearchAppBar()
            : _buildNormalAppBar(),
      ),
    );
  }

  Widget _buildNormalAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFF8F7FF),
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 70.h,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          AppBackButton(onTap: () => Get.back()),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                reausabletext(
                  appL10n.chatList_title,
                  fontsize: 18.sp,
                  fontfamily: FontFamily.interBold,
                  color: Colors.black87,
                ),
                reausabletext(
                  appL10n.chatList_subtitle,
                  fontsize: 11.sp,
                  fontweight: const FontWeight(500),
                  color: const Color(0xFF6B4DFF),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          _circleIcon(
            Icons.search_rounded,
            () => controller.openSearch(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 1,
      shadowColor: Colors.black.withOpacity(0.08),
      scrolledUnderElevation: 0,
      toolbarHeight: 70.h,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          AppBackButton(onTap: () => controller.closeSearch()),
          SizedBox(width: 12.w),
          Expanded(
            child: TextField(
              controller: controller.searchController,
              autofocus: true,
              onChanged: controller.onSearchChanged,
              cursorColor: const Color(0xFF6B4DFF),
              style: TextStyle(
                fontSize: 14.5.sp,
                color: Colors.black87,
                fontFamily: FontFamily.interMedium,
              ),
              decoration: InputDecoration(
                hintText: appL10n.chatList_searchHint,
                hintStyle: TextStyle(
                  fontSize: 13.5.sp,
                  color: Colors.grey.shade400,
                  fontFamily: FontFamily.interRegular,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              ),
            ),
          ),
          Obx(
            () => controller.searchQuery.value.isNotEmpty
                ? GestureDetector(
                    onTap: controller.clearSearch,
                    child: Container(
                      padding: EdgeInsets.all(8.w),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  /*
  // LEGACY TAB BAR UI (Commented out):
  Widget _buildCustomTabBar() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      height: 40.h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TabBar(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(24.r),
          color: const Color(0xFF6B4DFF),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.black87,
        labelStyle: TextStyle(
          fontSize: 13.sp,
          fontFamily: FontFamily.interSemiBold,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 13.sp,
          fontFamily: FontFamily.interMedium,
        ),
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat_bubble_rounded, size: 18.sp),
                SizedBox(width: 8.w),
                Text(context.l10n.chatList_allChats),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_alt_rounded, size: 18.sp),
                SizedBox(width: 8.w),
                Text(context.l10n.chatList_quickGroups),
              ],
            ),
          ),
        ],
      ),
    );
  }
  */

  Widget _circleIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40.w,
        height: 42.w,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            icon,
            size: 20.sp,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }
}

class QuickCommunicationBar extends StatefulWidget {
  const QuickCommunicationBar({Key? key}) : super(key: key);

  @override
  State<QuickCommunicationBar> createState() => _QuickCommunicationBarState();
}

class _QuickCommunicationBarState extends State<QuickCommunicationBar> {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8F7FF),
      child: SafeArea(
        top: false,
        child: Container(
          margin: EdgeInsets.fromLTRB(14.w, 6.h, 14.w, 10.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: const Color(0xFFECE9FA), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick connect',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: FontFamily.interBold,
                        color: const Color(0xFF1B1B50),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Reach your team instantly',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: Colors.grey.shade600,
                        fontFamily: FontFamily.interRegular,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              _quickConnectButton(
                icon: Icons.speaker_phone_rounded,
                bgColor: const Color(0xFFFFF3E4),
                iconColor: const Color(0xFFD9822B),
                tooltip: context.l10n.chatList_quickWalkie,
                onTap: () => Get.toNamed(Routes.WalkieGroupSelect),
              ),
              SizedBox(width: 8.w),
              _quickConnectButton(
                icon: Icons.location_on,
                bgColor: const Color(0xFFEAF2FF),
                iconColor: const Color(0xFF3574D8),
                tooltip: context.l10n.chatList_quickTracking,
                onTap: () => Get.toNamed(Routes.TrackingScreen),
              ),
              SizedBox(width: 8.w),
              _quickConnectButton(
                icon: Icons.people_alt_rounded,
                bgColor: const Color(0xFFE8F8EE),
                iconColor: const Color(0xFF239B56),
                tooltip: context.l10n.chatList_quickGroups,
                onTap: () => Get.toNamed(Routes.GroupsList),
              ),
              SizedBox(width: 8.w),
              _quickConnectButton(
                icon: Icons.verified_user_rounded,
                bgColor: const Color(0xFFFDECF3),
                iconColor: const Color(0xFFD6457A),
                tooltip: context.l10n.chatList_quickSafeZone,
                onTap: () => Get.toNamed(Routes.SafetyDashboard),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickConnectButton({
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          width: 40.w,
          height: 40.w,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12.r),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19.sp, color: iconColor),
        ),
      ),
    );
  }
}

class _AllChatsBody extends StatelessWidget {
  final ChatListController controller;
  final RxInt _selectedFilter = 0.obs;

  _AllChatsBody({
    required this.controller,
  });

  List<PrivateChatModel> _filteredChats() {
    final all = controller.displayedChats;
    switch (_selectedFilter.value) {
      case 1:
        return all
            .where((c) =>
                (c.unreadCount ?? 0) > 0 || controller.isChatMarkedUnread(c))
            .toList();
      case 2:
        return all.where((c) => ChatListRules.isGroup(c)).toList();
      default:
        return all;
    }
  }

  Widget _buildFilterChips() {
    return Obx(() {
      final all = controller.displayedChats;
      final totalCount = all.length;
      final unreadCount = all
          .where((c) =>
              (c.unreadCount ?? 0) > 0 || controller.isChatMarkedUnread(c))
          .length;
      final groupCount = all.where((c) => ChatListRules.isGroup(c)).length;

      final items = <(int, String, int)>[
        (0, 'All', totalCount),
        (1, 'Unread', unreadCount),
        (2, 'Groups', groupCount),
      ];

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(16.w, 2.h, 16.w, 10.h),
        child: Row(
          children: items.map((item) {
            final idx = item.$1;
            final label = item.$2;
            final count = item.$3;
            final selected = _selectedFilter.value == idx;
            return Padding(
              padding: EdgeInsets.only(right: 8.w),
              child: GestureDetector(
                onTap: () => _selectedFilter.value = idx,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF5B4CE6) : Colors.white,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF5B4CE6)
                          : const Color(0xFFE7E4F6),
                      width: 1,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF5B4CE6).withOpacity(0.22),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: FontFamily.interSemiBold,
                          color: selected ? Colors.white : Colors.black87,
                        ),
                      ),
                      if (count > 0) ...[
                        SizedBox(width: 5.w),
                        Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontFamily: FontFamily.interMedium,
                            color: selected
                                ? Colors.white.withOpacity(0.88)
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(
          () => controller.isSearching.value
              ? const SizedBox.shrink()
              : StatusSection(),
        ),
        Obx(
          () => controller.isSearching.value
              ? const SizedBox.shrink()
              : _buildFilterChips(),
        ),
        Expanded(
          child: RefreshIndicator(
            color: const Color(0xFF6B4DFF),
            onRefresh: controller.refreshChats,
            // Load the next page near the bottom; only page 1 was ever
            // loaded before, so chats beyond the first 20 never appeared.
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.axis == Axis.vertical &&
                    n.metrics.extentAfter < 300 &&
                    controller.hasNextPage.value &&
                    !controller.isLoading.value &&
                    !controller.isSearching.value) {
                  controller.nextPage();
                }
                return false;
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cached rows stay on screen when the refresh fails
                    // (doc 07); never an endless loader.
                    // The bar only over rows (never while searching); an
                    // empty list gets the full error view below.
                    Obx(
                      () => controller.refreshFailed.value &&
                              !controller.isSearching.value &&
                              controller.displayedChats.isNotEmpty
                          ? Padding(
                              padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
                              child: ChatRefreshFailedBar(
                                visible: true,
                                onRetry: () => controller.refreshChats(
                                    trigger: 'retry-tap'),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    Obx(
                      () {
                        arcRowBuild(
                            controller
                                .archivedChats.length, // TODO(arc-diagnostics)
                            controller.archivedUnreadCount);
                        return (!controller.isSearching.value &&
                                controller.archivedChats.isNotEmpty)
                            ? _archivedChatsRow()
                            : const SizedBox.shrink();
                      },
                    ),
                    Obx(
                      () => _sectionTitle(
                        controller.isSearching.value
                            ? appL10n.chatList_searchResults
                            : appL10n.chatList_allChats,
                        // Unread chats in the main list (archived excluded),
                        // not the number of loaded rows.
                        badgeCount: controller.mainUnreadChatCount > 0
                            ? controller.mainUnreadChatCount
                            : null,
                      ),
                    ),
                    Obx(() {
                      final visibleChats = controller.isSearching.value
                          ? controller.displayedChats
                          : _filteredChats();

                      if (controller.isLoading.value &&
                          controller.displayedChats.isEmpty) {
                        return _buildSkeletonList();
                      }

                      if (visibleChats.isEmpty) {
                        // A failed load / search is never "no chats".
                        if (controller.isSearching.value &&
                            controller.searchFailed.value) {
                          return ChatHistoryErrorState(
                            onRetry: () => controller
                                .onSearchChanged(controller.searchQuery.value),
                          );
                        }
                        if (!controller.isSearching.value &&
                            controller.refreshFailed.value) {
                          return ChatHistoryErrorState(
                            onRetry: () =>
                                controller.refreshChats(trigger: 'retry-tap'),
                          );
                        }
                        return controller.isSearching.value
                            ? _emptySearchResults()
                            : _emptyChats();
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        itemCount: visibleChats.length,
                        itemBuilder: (context, index) {
                          final chat = visibleChats[index];

                          return KeyedSubtree(
                            key: ValueKey(ChatListRules.chatKey(chat)),
                            child: _SwipeableChatCard(
                              isPinned: chat.isPinned == true,
                              onPin: () {
                                if (chat.isPinned == true) {
                                  controller.unpinChat(chat);
                                } else {
                                  controller.pinChat(chat);
                                }
                              },
                              onDelete: () {
                                CommonDialog.ConfirmationDialog(
                                  title: appL10n.chatList_deleteChat,
                                  content: appL10n.chatList_deleteChatConfirm,
                                  cancel: appL10n.common_no,
                                  confirm: appL10n.common_delete,
                                  icon: Icons.delete_outline_rounded,
                                  onConfirm: () {
                                    Get.back();
                                    controller.deleteChat(chat);
                                  },
                                );
                              },
                              child: _chatRow(
                                context: context,
                                index: index,
                                chat: chat,
                                typingLabel: controller.typingLabelFor(chat),
                                name: chatListDisplayName(
                                    chat.name ?? chat.groupName,
                                    phone: chat.phone),
                                role: chat.role ?? "",
                                msg: MessagePreviewBuilder.forChat(
                                  chat,
                                  currentUserId: controller.currentUserId,
                                ).rowText,
                                time: _formatChatTime(
                                  chat.timestamp ?? chat.time ?? "",
                                ),
                                unreadCount: chat.unreadCount ?? 0,
                                statusColor: ChatListRules.isGroup(chat)
                                    ? null
                                    : (chat.isOnline == true
                                        ? const Color(0xFF16A765)
                                        : Colors.grey),
                                isGroup: ChatListRules.isGroup(chat),
                                image: chat.image,
                              ),
                            ),
                          );
                        },
                      );
                    }),
                    SizedBox(height: 20.h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonList() {
    return Skeletonizer(
      enabled: true,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16.w),
        padding: EdgeInsets.symmetric(vertical: 4.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: 6,
          separatorBuilder: (_, __) => Divider(
            color: Colors.grey.withOpacity(0.12),
            height: 1,
            indent: 16.w,
            endIndent: 16.w,
          ),
          itemBuilder: (context, index) {
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 26.r,
                    backgroundColor: Colors.grey.shade300,
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                            width: 120.w, height: 14.h, color: Colors.grey),
                        SizedBox(height: 6.h),
                        Container(
                            width: 180.w, height: 12.h, color: Colors.grey),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 40.w, height: 11.h, color: Colors.grey),
                      SizedBox(height: 6.h),
                      Container(
                        width: 20.w,
                        height: 20.w,
                        decoration: const BoxDecoration(
                          color: Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(width: 16.w),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20.sp,
                    color: Colors.grey,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _emptyChats() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 35.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 40.sp,
              color: const Color(0xFF6B4DFF),
            ),
            SizedBox(height: 10.h),
            reausabletext(
              appL10n.chatList_noChatsFound,
              fontsize: 14.sp,
              fontfamily: FontFamily.interBold,
              color: Colors.black87,
            ),
            SizedBox(height: 5.h),
            reausabletext(
              appL10n.chatList_noChatsSubtitle,
              fontsize: 11.sp,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptySearchResults() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 35.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 40.sp,
              color: const Color(0xFF6B4DFF),
            ),
            SizedBox(height: 10.h),
            reausabletext(
              appL10n.chatList_noChatsFound,
              fontsize: 14.sp,
              fontfamily: FontFamily.interBold,
              color: Colors.black87,
            ),
            SizedBox(height: 5.h),
            Obx(
              () => reausabletext(
                controller.searchQuery.value.isNotEmpty
                    ? appL10n
                        .chatList_noResultsFor(controller.searchQuery.value)
                    : appL10n.chatList_tryDifferentSearch,
                fontsize: 11.sp,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(
    String title, {
    bool showViewAll = false,
    int? badgeCount,
    bool showDropdown = false,
  }) {
    final bool isPinned = title == "Pinned Chats 📌";

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Row(
        children: [
          Flexible(
            flex: 4,
            child: AutoFitText(
              isPinned ? appL10n.chatList_pinnedChats : title,
              style: TextStyle(
                fontSize: 13.sp.sp,
                fontFamily: FontFamily.interBold,
                color: Colors.black87,
              ),
            ),
          ),
          if (isPinned) ...[
            SizedBox(width: 5.w),
            Transform.rotate(
              angle: 0.5,
              child: Icon(
                Icons.push_pin_rounded,
                size: 16.sp,
                color: const Color(0xFF6B4DFF),
              ),
            ),
          ],
          if (badgeCount != null) ...[
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.all(4.w),
              decoration: const BoxDecoration(
                color: Color(0xFFEBE7FF),
                shape: BoxShape.circle,
              ),
              child: Text(
                badgeCount.toString(),
                style: TextStyle(
                  fontSize: 10.sp,
                  color: const Color(0xFF6B4DFF),
                ),
              ),
            ),
          ],
          const Spacer(),
          if (showViewAll)
            reausabletext(
              "${appL10n.common_viewAll} >",
              fontsize: 12.sp,
              color: const Color(0xFF6B4DFF),
            ),
          if (showDropdown)
            Icon(
              Icons.keyboard_arrow_down,
              size: 20.sp,
              color: const Color(0xFF6B4DFF),
            ),
        ],
      ),
    );
  }

  static bool _isPlaceholderImage(String? url) {
    if (url == null) return true;
    final lower = url.toLowerCase().trim();
    return lower.isEmpty ||
        lower == 'null' ||
        lower == 'undefined' ||
        lower.endsWith('/null') ||
        lower.contains('default-profile') ||
        lower.contains('default_profile') ||
        lower.contains('default-avatar') ||
        lower.contains('default_avatar') ||
        lower.contains('default-group') ||
        lower.contains('default_group') ||
        lower.contains('default.png') ||
        lower.contains('default-image') ||
        lower.contains('default_image');
  }

  static String _formatImageUrl(String? rawUrl) {
    if (rawUrl == null || _isPlaceholderImage(rawUrl)) return '';
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final baseUrl = ConstRes.aImageBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final path = trimmed.replaceFirst(RegExp(r'^/+'), '');
    return '$baseUrl/$path';
  }

  Widget _chatRow({
    required BuildContext context,
    required String name,
    required String role,
    required PrivateChatModel chat,
    required String msg,
    required String time,
    int unreadCount = 0,
    Color? statusColor,
    bool isGroup = false,
    String? image,
    int? index,
    String? typingLabel,
  }) {
    Offset tapPos = Offset.zero;

    Future<void> openChat() async {
      if (ChatListRules.isGroup(chat)) {
        final effectiveGroupId =
            chat.groupId?.toString() ?? chat.id?.toString() ?? '';
        if (effectiveGroupId.isEmpty) return;

        if (Get.isRegistered<ChatListController>()) {
          Get.find<ChatListController>().markChatAsRead(chat);
        }

        String groupCode = '';
        String isCreator = 'false';
        String isActive = 'true';
        String profileImg = chat.image ?? '';

        if (Get.isRegistered<GroupController>()) {
          final gc = Get.find<GroupController>();
          final matched = gc.groupData.firstWhereOrNull(
            (g) => g.id == (chat.groupId ?? chat.id),
          );
          if (matched != null) {
            groupCode = matched.groupCode ?? '';
            isCreator = (matched.isCreator ?? false).toString();
            isActive = (matched.isActive ?? true).toString();
            if ((profileImg.isEmpty || _isPlaceholderImage(profileImg)) &&
                matched.groupProfile != null &&
                !_isPlaceholderImage(matched.groupProfile)) {
              profileImg = matched.groupProfile!;
            }
          }
        }

        await ChatNavigation.openGroupChat({
          "groupId": effectiveGroupId,
          "groupName":
              chat.name ?? chat.groupName ?? appL10n.chatList_groupChatFallback,
          "groupProfile": profileImg,
          "groupImage": profileImg,
          "groupCode": groupCode,
          "isCreator": isCreator,
          "isActive": isActive,
          if (controller.isGroupDeactivated(chat)) "groupStatus": "deactivated",
        });
        return;
      }

      if (chat.userId == null && chat.id == null) {
        return;
      }

      if (Get.isRegistered<ChatListController>()) {
        Get.find<ChatListController>().markChatAsRead(chat);
      }

      await ChatNavigation.openPrivateChat({
        "userData": MemberData(
          userId: chat.userId,
          name: chat.name,
          profileImage: chat.image,
          groupId: 0,
        ),
        "chatId": (chat.chatId ?? chat.conversationId ?? chat.id)?.toString(),
      });
    }

    final bool isGroupChat = ChatListRules.isGroup(chat);

    void startCall(bool isVideo) => startUserCall(
          userId: chat.userId,
          name: chat.name ?? name,
          profileImage: chat.image,
          isVideo: isVideo,
        );

    void openAvatarPopup() {
      if (isGroupChat) {
        showGroupQuickProfile(
          groupId: chat.groupId ?? chat.id,
          groupName: name,
          groupProfile: image,
          memberCount: chat.memberCount,
          onMessage: openChat,
        );
        return;
      }
      showProfilePhotoPreview(
        name: name,
        imageUrl: _isPlaceholderImage(image) ? '' : _formatImageUrl(image),
        onMessage: openChat,
        onAudioCall: () => startCall(false),
        onVideoCall: () => startCall(true),
        onInfo: () => openUserProfile(
          userId: chat.userId,
          name: chat.name,
          profileImage: chat.image,
          chatId: chat.chatId ?? chat.conversationId ?? chat.id,
        ),
      );
    }

    return GestureDetector(
      onTapDown: (d) {
        tapPos = d.globalPosition;
      },
      onTap: openChat,
      onLongPressStart: (details) {
        tapPos = details.globalPosition;
        _showChatOptions(context, details.globalPosition, chat);
      },
      child: Container(
        color: Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: _chatRowContent(
          name: name,
          role: role,
          msg: msg,
          typingLabel: typingLabel,
          time: time,
          unreadCount: unreadCount,
          isMarkedUnread: controller.isChatMarkedUnread(chat),
          statusColor: statusColor,
          isGroup: isGroup,
          isPinned: chat.isPinned == true,
          isMuted: chat.isMuted == true,
          isDeletedForEveryone: chat.isDeletedForEveryone == true,
          isBlocked: chat.isBlocked == true,
          isGroupDeactivated: controller.isGroupDeactivated(chat),
          isForwarded: chat.isForwarded == true,
          forwardedLabel: chat.forwardedLabel ?? kForwardedLabel,
          image: image,
          colorIndex: (chat.groupId ?? chat.id ?? index ?? name.hashCode).abs(),
          onAvatarTap: openAvatarPopup,
        ),
      ),
    );
  }

  Widget _chatRowContent({
    required String name,
    required String role,
    required String msg,
    String? typingLabel,
    required String time,
    int unreadCount = 0,
    bool isMarkedUnread = false,
    Color? statusColor,
    bool isGroup = false,
    bool isPinned = false,
    bool isMuted = false,
    bool isDeletedForEveryone = false,
    bool isBlocked = false,
    bool isGroupDeactivated = false,
    bool isForwarded = false,
    String forwardedLabel = kForwardedLabel,
    String? image,
    int? colorIndex,
    VoidCallback? onAvatarTap,
  }) {
    final bool isDeleted = isDeletedForEveryone ||
        msg == "This message was deleted" ||
        msg == "Message deleted";

    final colors =
        colorPool[(colorIndex ?? name.hashCode.abs()) % colorPool.length];
    final bool hasValidImage = !_isPlaceholderImage(image);
    final String formattedUrl = hasValidImage ? _formatImageUrl(image) : '';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onAvatarTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (isGroup)
                ClipOval(
                  child: SizedBox(
                    width: 52.r,
                    height: 52.r,
                    child: hasValidImage && formattedUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: formattedUrl,
                            width: 52.r,
                            height: 52.r,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF8B78FF),
                                    Color(0xFF6A5AE0)
                                  ],
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.groups_rounded,
                                color: Colors.white,
                                size: 26.sp,
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF8B78FF),
                                    Color(0xFF6A5AE0)
                                  ],
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.groups_rounded,
                                color: Colors.white,
                                size: 26.sp,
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
                              size: 26.sp,
                            ),
                          ),
                  ),
                )
              else
                ClipOval(
                  child: SizedBox(
                    width: 52.r,
                    height: 52.r,
                    child: hasValidImage && formattedUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: formattedUrl,
                            width: 52.r,
                            height: 52.r,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey.shade200,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.person,
                                color: Colors.grey.shade500,
                                size: 26.sp,
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey.shade200,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.person,
                                color: Colors.grey.shade500,
                                size: 26.sp,
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.grey.shade200,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.person,
                              color: Colors.grey.shade500,
                              size: 26.sp,
                            ),
                          ),
                  ),
                ),
              if (statusColor != null)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 12.w,
                    height: 12.w,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: reausabletext(
                      name.isEmpty ? appL10n.chatList_unknown : name,
                      fontsize: 12.sp,
                      fontfamily: FontFamily.interBold,
                      color: Colors.black87,
                      maxline: 1,
                    ),
                  ),
                  if (isGroup) ...[
                    SizedBox(width: 6.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEEBFF),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        'GROUP',
                        style: TextStyle(
                          fontSize: 8.5.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF5B4CE6),
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                  // Backend v2.5.0: group deactivated by its admin.
                  if (isGroupDeactivated) ...[
                    SizedBox(width: 6.w),
                    const DeactivatedGroupBadge(),
                  ],
                  if (isPinned) ...[
                    SizedBox(width: 5.w),
                    Transform.rotate(
                      angle: 0.5,
                      child: Icon(
                        Icons.push_pin_rounded,
                        size: 14.sp,
                        color: const Color(0xFF6B4DFF),
                      ),
                    ),
                  ],
                  if (isMuted) ...[
                    SizedBox(width: 5.w),
                    Icon(
                      Icons.notifications_off_rounded,
                      size: 14.sp,
                      color: Colors.grey,
                    ),
                  ],
                ],
              ),
              SizedBox(height: 4.h),
              if (typingLabel != null)
                ChatTypingText(label: typingLabel)
              else if (isDeleted)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.block_flipped,
                      size: 12.sp,
                      color: Colors.grey.shade500,
                    ),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        // msg is the preview already in the app language
                        // (own rows: "You deleted this message").
                        (msg.isEmpty ||
                                msg == "This message was deleted" ||
                                msg == "Message deleted")
                            ? appL10n.chatList_messageDeleted
                            : msg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade500,
                          fontFamily: FontFamily.interMedium,
                        ),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    if (isBlocked) ...[
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4.w,
                          vertical: 1.h,
                        ),
                        margin: EdgeInsets.only(right: 5.w),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Text(
                          appL10n.chatList_blocked,
                          style: TextStyle(
                            fontSize: 8.5.sp,
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (isForwarded) ...[
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(3.14159),
                        child: Icon(
                          Icons.reply_rounded,
                          size: 13.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      SizedBox(width: 3.w),
                      Flexible(
                        child: AutoFitText(
                          "${chatListForwardedLabel(forwardedLabel)}: ",
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey.shade600,
                            fontFamily: FontFamily.interMedium,
                          ),
                        ),
                      ),
                    ],
                    Flexible(
                      child: reausabletext(
                        msg.isEmpty ? "" : msg,
                        fontsize: 10.5.sp,
                        fontfamily: FontFamily.interMedium,
                        color: msg.toLowerCase().contains('missed')
                            ? const Color(0xFFD9383A)
                            : Colors.grey.shade600,
                        maxline: 1,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            reausabletext(
              time,
              fontsize: 9.sp,
              color: (unreadCount > 0 || isMarkedUnread)
                  ? const Color(0xFF6B4DFF)
                  : Colors.grey,
              maxline: 1,
            ),
            SizedBox(height: 6.h),
            if (unreadCount > 0)
              Container(
                width: 18.w,
                height: 18.w,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF6B4DFF),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  unreadCount.toString(),
                  style: TextStyle(
                    fontSize: 9.sp,
                    color: Colors.white,
                    fontFamily: FontFamily.interSemiBold,
                  ),
                ),
              )
            else if (isMarkedUnread)
              Container(
                width: 10.w,
                height: 10.w,
                decoration: const BoxDecoration(
                  color: Color(0xFF6B4DFF),
                  shape: BoxShape.circle,
                ),
              )
            else
              SizedBox(height: 18.w),
          ],
        ),
        SizedBox(width: 16.w),
        Icon(
          Icons.chevron_right_rounded,
          size: 20.sp,
          color: const Color(0xFF6B4DFF),
        ),
      ],
    );
  }

  void _showChatOptions(
    BuildContext context,
    Offset position,
    PrivateChatModel chat,
  ) {
    final bool isPinned = chat.isPinned == true;
    final bool isUnread = (chat.unreadCount != null && chat.unreadCount! > 0) ||
        controller.isChatMarkedUnread(chat);
    CustomDropdownMenu.show(
      context: context,
      position: position,
      width: 210,
      items: [
        DropdownMenuItemData(
          icon: isPinned ? Icons.push_pin : Icons.push_pin_outlined,
          title:
              isPinned ? appL10n.chatList_unpinChat : appL10n.chatList_pinChat,
          onTap: () {
            if (isPinned) {
              controller.unpinChat(chat);
            } else {
              controller.pinChat(chat);
            }
          },
        ),
        DropdownMenuItemData(
          icon: isUnread
              ? Icons.mark_email_read_outlined
              : Icons.mark_email_unread_outlined,
          title: isUnread
              ? appL10n.chatList_markAsRead
              : appL10n.chatList_markAsUnread,
          onTap: () {
            if (isUnread) {
              controller.markChatAsRead(chat);
            } else {
              controller.markChatAsUnread(chat);
            }
          },
        ),
        DropdownMenuItemData(
          icon: Icons.visibility_off_outlined,
          title: appL10n.chatList_archiveChat,
          onTap: () {
            controller.archiveChat(chat);
          },
        ),
        DropdownMenuItemData(
          icon: Icons.delete_outline,
          title: appL10n.chatList_deleteChat,
          isDestructive: true,
          onTap: () {
            CommonDialog.ConfirmationDialog(
              title: appL10n.chatList_deleteChat,
              content: appL10n.chatList_deleteChatConfirm,
              cancel: appL10n.common_no,
              confirm: appL10n.common_delete,
              icon: Icons.delete_outline_rounded,
              onConfirm: () {
                Get.back();
                controller.deleteChat(chat);
              },
            );
          },
        ),
      ],
    );
  }

  String _formatChatTime(String value) {
    if (value.isEmpty) return "";
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    final local = parsed.toLocal();
    final now = DateTime.now();
    final difference = now.difference(local);

    if (difference.inMinutes < 1) return appL10n.common_justNow;
    if (difference.inHours < 1)
      return appL10n.chatList_minutesShort(difference.inMinutes);
    if (difference.inDays == 0) {
      return appTime(local);
    }
    if (difference.inDays == 1) return appL10n.common_yesterday;
    if (difference.inDays < 7)
      return appL10n.chatList_daysShort(difference.inDays);
    return "${local.day}/${local.month}/${local.year}";
  }

  void _showMuteOptions(
    BuildContext context,
    PrivateChatModel chat,
  ) {
    String selectedOption = "1_hour";

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
              titlePadding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 4.h),
              contentPadding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 2.h),
              actionsPadding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 6.h),
              title: reausabletext(
                context.l10n.chatList_muteTitle,
                fontsize: 20.sp,
                fontfamily: FontFamily.interSemiBold,
                color: Colors.black87,
                maxline: 1,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 3.h),
                  reausabletext(
                    context.l10n.chatList_muteSubtitle,
                    fontsize: 13.sp,
                    fontfamily: FontFamily.interRegular,
                    color: Colors.black,
                    maxline: 2,
                  ),
                  SizedBox(height: 8.h),
                  _muteDialogOption(
                    title: context.l10n.chatList_mute1Hour,
                    value: "1_hour",
                    groupValue: selectedOption,
                    onChanged: (value) =>
                        setState(() => selectedOption = value),
                  ),
                  _muteDialogOption(
                    title: context.l10n.chatList_mute8Hours,
                    value: "8_hours",
                    groupValue: selectedOption,
                    onChanged: (value) =>
                        setState(() => selectedOption = value),
                  ),
                  _muteDialogOption(
                    title: context.l10n.chatList_muteUntilTomorrow,
                    value: "until_tomorrow",
                    groupValue: selectedOption,
                    onChanged: (value) =>
                        setState(() => selectedOption = value),
                  ),
                  _muteDialogOption(
                    title: context.l10n.chatList_muteAlways,
                    value: "always",
                    groupValue: selectedOption,
                    onChanged: (value) =>
                        setState(() => selectedOption = value),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: reausabletext(
                    context.l10n.common_cancel,
                    fontsize: 14.sp,
                    fontfamily: FontFamily.interSemiBold,
                    color: const Color(0xFF8080EE),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    String? mutedUntil;
                    if (selectedOption == "1_hour") {
                      mutedUntil = DateTime.now()
                          .add(const Duration(hours: 1))
                          .toIso8601String();
                    } else if (selectedOption == "8_hours") {
                      mutedUntil = DateTime.now()
                          .add(const Duration(hours: 8))
                          .toIso8601String();
                    } else if (selectedOption == "until_tomorrow") {
                      final tomorrow =
                          DateTime.now().add(const Duration(days: 1));
                      mutedUntil = DateTime(
                              tomorrow.year, tomorrow.month, tomorrow.day, 8, 0)
                          .toIso8601String();
                    } else {
                      mutedUntil = null;
                    }
                    Navigator.pop(dialogContext);
                    controller.muteChat(chat, mutedUntil: mutedUntil);
                  },
                  child: reausabletext(
                    context.l10n.common_ok,
                    fontsize: 14.sp,
                    fontfamily: FontFamily.interSemiBold,
                    color: const Color(0xFF8080EE),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _muteDialogOption({
    required String title,
    required String value,
    required String groupValue,
    required ValueChanged<String> onChanged,
  }) {
    final bool selected = value == groupValue;

    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Row(
          children: [
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? const Color(0xFF8080EE) : Colors.black45,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10.w,
                        height: 10.w,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF8080EE),
                        ),
                      ),
                    )
                  : null,
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: reausabletext(
                title,
                fontsize: 14.sp,
                fontfamily: FontFamily.interRegular,
                color: Colors.black87,
                maxline: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _archivedChatsRow() {
    return Padding(
      padding: EdgeInsets.only(left: 16.w, right: 16.w, top: 2.h, bottom: 8.h),
      child: GestureDetector(
        onTap: () => Get.to(() => const ArchivedChatsScreen()),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: const Color(0xFFF1EFFF),
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: Row(
            children: [
              Icon(
                Icons.archive_outlined,
                size: 19.sp,
                color: const Color(0xFF5B4CE6),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Obx(
                  () => ArchivedEntryLabels(
                    archivedCount: controller.displayedArchivedChats.length,
                    unreadCount: controller.archivedUnreadCount,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 19.sp,
                color: const Color(0xFF5B4CE6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/*
// LEGACY GROUPS TAB BODY (Commented out - Groups are merged into the unified WhatsApp chat list):
// Previously called TotalGroupController().getGroupChatList()
class _GroupsTabBody extends StatelessWidget {
  const _GroupsTabBody();

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(TotalGroupController());

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 16.w,
        vertical: 10.h,
      ),
      child: Column(
        children: [
          Container(
            height: 48.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(
                color: Colors.grey.withOpacity(0.12),
              ),
            ),
            child: Obx(
              () => TextField(
                controller: controller.searchController,
                decoration: InputDecoration(
                  hintText: context.l10n.chatList_searchGroupsHint,
                  hintStyle: TextStyle(
                    fontSize: 13.5.sp,
                    color: Colors.grey.shade400,
                    fontFamily: FontFamily.interRegular,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20.sp,
                    color: Colors.grey.shade400,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 14.h,
                  ),
                  suffixIcon: controller.searchText.value.isNotEmpty
                      ? GestureDetector(
                          onTap: controller.clearSearch,
                          child: Icon(
                            Icons.close_rounded,
                            size: 18.sp,
                            color: Colors.grey.shade400,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.groupList.isEmpty) {
                return _buildGroupList(
                  controller: controller,
                  isLoading: true,
                );
              }

              if (controller.hasError.value && controller.groupList.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 45.sp,
                        color: Colors.grey.shade400,
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        controller.errorMessage.value.isNotEmpty
                            ? controller.errorMessage.value
                            : context.l10n.common_somethingWentWrong,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.grey.shade600,
                          fontFamily: FontFamily.interRegular,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      ElevatedButton(
                        onPressed: controller.refreshGroups,
                        child: Text(context.l10n.common_retry),
                      ),
                    ],
                  ),
                );
              }

              final groups = controller.filteredGroupList;

              if (groups.isEmpty) {
                return RefreshIndicator(
                  onRefresh: controller.refreshGroups,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 250.h,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                controller.searchText.value.isNotEmpty
                                    ? Icons.search_off_rounded
                                    : Icons.groups_outlined,
                                size: 45.sp,
                                color: Colors.grey.shade400,
                              ),
                              SizedBox(height: 10.h),
                              Text(
                                controller.searchText.value.isNotEmpty
                                    ? context.l10n.chatList_noGroupsFound
                                    : context.l10n.chatList_noGroupsAvailable,
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: Colors.grey.shade600,
                                  fontFamily: FontFamily.interRegular,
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

              return RefreshIndicator(
                onRefresh: controller.refreshGroups,
                child: _buildGroupList(
                  controller: controller,
                  data: groups,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupList({
    required TotalGroupController controller,
    List<GroupChatData>? data,
    bool isLoading = false,
  }) {
    final List<GroupChatData>? items = isLoading ? null : data;

    final int itemCount = items?.length ?? 6;

    return Skeletonizer(
      enabled: items == null,
      child: ListView.separated(
        controller: controller.scrollController,
        padding: EdgeInsets.only(bottom: 20.h),
        itemCount: itemCount,
        separatorBuilder: (_, __) => SizedBox(height: 12.h),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemBuilder: (context, index) {
          if (items == null) {
            return const _GroupCardSkeleton();
          }

          return apiGroupCard(
            items[index],
            index,
            controller,
          );
        },
      ),
    );
  }

  Widget apiGroupCard(
    GroupChatData group,
    int index,
    TotalGroupController controller,
  ) {
    final colors = colorPool[index % colorPool.length];

    final String groupName = controller.getGroupName(group);
    final String description = controller.getGroupDescription(group);
    final int memberCount = controller.getMemberCount(group);
    final int unreadCount = controller.getUnreadCount(group);
    final String groupDate = controller.getGroupDate(group);

    void openGroup() {
          final gId = group.groupId?.toString() ?? '';
          if (gId.isEmpty) return;

          String groupCode = '';
          String isCreator = 'false';
          String isActive = 'true';
          String profileImg = group.groupProfile ?? '';

          if (Get.isRegistered<GroupController>()) {
            final gc = Get.find<GroupController>();
            final matched = gc.groupData.firstWhereOrNull(
              (g) => g.id == group.groupId,
            );
            if (matched != null) {
              groupCode = matched.groupCode ?? '';
              isCreator = (matched.isCreator ?? false).toString();
              isActive = (matched.isActive ?? true).toString();
              if (profileImg.isEmpty && matched.groupProfile != null) {
                profileImg = matched.groupProfile!;
              }
            }
          }

          Get.toNamed(
            Routes.groupChatScreen,
            arguments: {
              "groupId": gId,
              "groupName": groupName,
              "groupProfile": profileImg,
              "groupImage": profileImg,
              "groupCode": groupCode,
              "isCreator": isCreator,
              "isActive": isActive,
            },
          )?.then((_) {
            controller.getGroupChatList(refresh: true);
          });
    }

    final bool hasGroupImage = group.groupProfile != null &&
        group.groupProfile!.isNotEmpty &&
        !_isPlaceholderImage(group.groupProfile);

    return Padding(
      padding: EdgeInsets.only(bottom: 0.h),
      child: InkWell(
        onTap: openGroup,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 14.w,
            vertical: 14.h,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(
              color: Colors.grey.withOpacity(0.08),
            ),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => showGroupQuickProfile(
                  groupId: group.groupId,
                  groupName: groupName,
                  groupProfile: hasGroupImage ? group.groupProfile : null,
                  memberCount: memberCount,
                  onMessage: openGroup,
                ),
                child: ClipOval(
                child: SizedBox(
                  width: 48.w,
                  height: 48.w,
                  child: (group.groupProfile != null &&
                          group.groupProfile!.isNotEmpty &&
                          !_isPlaceholderImage(group.groupProfile))
                      ? CachedNetworkImage(
                          imageUrl: _formatImageUrl(group.groupProfile),
                          width: 48.w,
                          height: 48.w,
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
                              size: 24.sp,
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
                              size: 24.sp,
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
                            size: 24.sp,
                          ),
                        ),
                ),
              ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                        fontFamily: FontFamily.interBold,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      appL10n.common_membersCount(memberCount),
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B4DFF),
                        fontFamily: FontFamily.interMedium,
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.grey.shade600,
                          fontFamily: FontFamily.interRegular,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 10.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (groupDate.isNotEmpty)
                    Text(
                      groupDate,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        color: Colors.grey.shade500,
                        fontFamily: FontFamily.interRegular,
                      ),
                    ),
                  SizedBox(height: 8.h),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (unreadCount > 0)
                        Container(
                          constraints: BoxConstraints(
                            minWidth: 20.w,
                            minHeight: 20.w,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 5.w,
                          ),
                          decoration: const BoxDecoration(
                            color: Color(0xFF6B4DFF),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              unreadCount > 99 ? "99+" : unreadCount.toString(),
                              style: TextStyle(
                                fontSize: 10.sp,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      if (unreadCount > 0) SizedBox(width: 8.w),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14.sp,
                        color: Colors.grey.shade400,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupCardSkeleton extends StatelessWidget {
  const _GroupCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14.w,
        vertical: 14.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: Colors.grey.withOpacity(0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Group Name Placeholder",
                  style: TextStyle(
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.w800,
                    fontFamily: FontFamily.interBold,
                  ),
                ),
                SizedBox(height: 5.h),
                Text(
                  "12 Members",
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w600,
                    fontFamily: FontFamily.interMedium,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  "Last message placeholder",
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontFamily: FontFamily.interRegular,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "Yesterday",
                style: TextStyle(
                  fontSize: 10.5.sp,
                  fontFamily: FontFamily.interRegular,
                ),
              ),
              SizedBox(height: 8.h),
              Container(
                width: 20.w,
                height: 20.w,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
*/

class _SwipeableChatCard extends StatefulWidget {
  final Widget child;
  final bool isPinned;
  final VoidCallback onPin;
  final VoidCallback onDelete;

  const _SwipeableChatCard({
    required this.child,
    required this.isPinned,
    required this.onPin,
    required this.onDelete,
  });

  @override
  State<_SwipeableChatCard> createState() => _SwipeableChatCardState();
}

class _SwipeableChatCardState extends State<_SwipeableChatCard> {
  double _dragExtent = 0.0;
  bool _isDragging = false;

  double get _maxReveal => 112.w;

  void _close() {
    if (_dragExtent != 0.0) {
      setState(() {
        _dragExtent = 0.0;
        _isDragging = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.r),
        child: Stack(
          children: [
            Positioned.fill(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () {
                      _close();
                      widget.onPin();
                    },
                    child: Container(
                      width: _maxReveal / 2,
                      color: const Color(0xFFEEEBFF),
                      alignment: Alignment.center,
                      child: Icon(
                        widget.isPinned
                            ? Icons.push_pin
                            : Icons.push_pin_outlined,
                        size: 20.sp,
                        color: const Color(0xFF5B4CE6),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      _close();
                      widget.onDelete();
                    },
                    child: Container(
                      width: _maxReveal / 2,
                      color: const Color(0xFFFFEBEB),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: 20.sp,
                        color: const Color(0xFFD9383A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onHorizontalDragStart: (_) {
                setState(() => _isDragging = true);
              },
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _dragExtent =
                      (_dragExtent + details.delta.dx).clamp(-_maxReveal, 0.0);
                });
              },
              onHorizontalDragEnd: (details) {
                final vx = details.velocity.pixelsPerSecond.dx;
                setState(() {
                  _isDragging = false;
                  if (vx < -250 || _dragExtent < -_maxReveal * 0.45) {
                    _dragExtent = -_maxReveal;
                  } else {
                    _dragExtent = 0.0;
                  }
                });
              },
              child: AnimatedContainer(
                duration: _isDragging
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(_dragExtent, 0, 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

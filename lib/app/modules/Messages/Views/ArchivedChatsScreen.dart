import 'package:flutter/material.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Model/PrivateChatModel.dart';
import '../../../Core/util/message_preview_builder.dart';
import '../../../Core/util/chat_navigation.dart';
import '../Controller/chat_list_logic.dart';
import '../widgets/chat_list_row_widgets.dart';
import '../../../Core/util/profile_navigation.dart';
import '../Controller/chat_list_controller.dart';
import '../widgets/custom_dropdown_menu.dart';
import '../widgets/custom_dropdown_menu.dart' as CustomDropdownMenu;
import '../../../Core/constant/const_res.dart';
import '../../../Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';

class ArchivedChatsScreen extends StatefulWidget {
  const ArchivedChatsScreen({super.key});

  @override
  State<ArchivedChatsScreen> createState() => _ArchivedChatsScreenState();
}

class _ArchivedChatsScreenState extends State<ArchivedChatsScreen> {
  final ValueNotifier<String?> _openSwipeKey = ValueNotifier<String?>(null);
  bool _tappingSwipeAction = false;
  bool _isSwiping = false;

  void _handleOutsidePointerUp() {
    if (_isSwiping) {
      _isSwiping = false;
      return;
    }
    if (_tappingSwipeAction) {
      _tappingSwipeAction = false;
      return;
    }
    if (_openSwipeKey.value != null) {
      _openSwipeKey.value = null;
    }
  }

  @override
  void dispose() {
    _openSwipeKey.dispose();
    super.dispose();
  }

  static String get _imageBaseUrl => ConstRes.aImageBaseUrl;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ChatListController>();

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerUp: (_) => _handleOutsidePointerUp(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F7FF),
        appBar: _buildAppBar(),
        body: Obx(
          () => _buildBody(controller),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFF8F7FF),
      surfaceTintColor: Colors.transparent,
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
                  appL10n.chatList_archivedChatsTitle,
                  fontsize: 18.sp,
                  fontfamily: FontFamily.interBold,
                  color: Colors.black87,
                ),
                SizedBox(height: 2.h),
                reausabletext(
                  appL10n.chatList_archivedChatsSubtitle,
                  fontsize: 11.sp,
                  fontweight: const FontWeight(500),
                  color: const Color(0xFF6B4DFF),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _circleIcon(
    IconData icon,
    VoidCallback onTap,
  ) {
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
              color: Colors.black.withValues(alpha: 0.04),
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

  Widget _buildBody(ChatListController controller) {
    final archived = controller.displayedArchivedChats;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(),
          SizedBox(height: 4.h),
          if (archived.isEmpty)
            _emptyArchivedChats()
          else
            _archivedChatsList(controller, archived),
          SizedBox(height: 30.h),
        ],
      ),
    );
  }

  Widget _sectionTitle() {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 16.w,
        vertical: 8.h,
      ),
      child: Row(
        children: [
          reausabletext(
            appL10n.chatList_archived,
            fontsize: 13.sp,
            fontfamily: FontFamily.interBold,
            color: Colors.black87,
          ),
          SizedBox(width: 6.w),
          Transform.rotate(
            angle: 0.5,
            child: Icon(
              Icons.archive_rounded,
              size: 16.sp,
              color: const Color(0xFF6B4DFF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _archivedChatsList(
    ChatListController controller,
    List<dynamic> archivedList,
  ) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      itemCount: archivedList.length,
      separatorBuilder: (_, __) => SizedBox(height: 8.h),
      itemBuilder: (context, index) {
        final chat = archivedList[index];
        final imageUrl = _getImageUrl(chat.image);
        final chatKey = ChatListRules.chatKey(chat);
        final bool isUnread =
            (chat.unreadCount ?? 0) > 0 || controller.isChatMarkedUnread(chat);

        return KeyedSubtree(
          key: ValueKey(chatKey),
          child: _ArchivedSwipeableRow(
            chatKey: chatKey,
            openSwipeKey: _openSwipeKey,
            onActionPointerDown: () => _tappingSwipeAction = true,
            onSwipingChanged: (v) => _isSwiping = v,
            isUnread: isUnread,
            onUnarchive: () => controller.unarchiveChat(chat),
            onToggleUnread: () {
              if (isUnread) {
                controller.markChatAsRead(chat);
              } else {
                controller.markChatAsUnread(chat);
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
            child: GestureDetector(
              onTap: () {
                _openChat(chat);
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 14.w,
                  vertical: 12.h,
                ),
                color: Colors.white,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: chat.isGroup == true
                          ? () => showGroupQuickProfile(
                                groupId: chat.groupId ?? chat.id,
                                groupName: chat.name ?? chat.groupName,
                                groupProfile: chat.image,
                                memberCount: chat.memberCount,
                                onMessage: () => _openChat(chat),
                              )
                          : () => showUserQuickProfile(
                                userId: chat.userId,
                                name: chat.name,
                                profileImage: chat.image,
                                chatId: chat.chatId ??
                                    chat.conversationId ??
                                    chat.id,
                              ),
                      child: Container(
                        width: 48.w,
                        height: 48.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: (chat.isGroup == true && imageUrl.isEmpty)
                              ? const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF8B78FF),
                                    Color(0xFF6A5AE0)
                                  ],
                                )
                              : null,
                          color: (chat.isGroup == true && imageUrl.isEmpty)
                              ? null
                              : Colors.grey.shade200,
                          image: imageUrl.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(imageUrl),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: imageUrl.isEmpty
                            ? (chat.isGroup == true
                                ? Center(
                                    child: Icon(
                                      Icons.groups_rounded,
                                      size: 24.sp,
                                      color: Colors.white,
                                    ),
                                  )
                                : DefaultProfileAvatar(
                                    iconSize: 24.sp,
                                    isCircle: false,
                                  ))
                            : null,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          reausabletext(
                            chatListDisplayName(chat.name ?? chat.groupName, phone: chat.phone),
                            fontsize: 14.sp,
                            fontfamily: FontFamily.interBold,
                            color: Colors.black87,
                            maxline: 1,
                          ),
                          SizedBox(height: 4.h),
                          Obx(() {
                            final typingLabel = controller.typingLabelFor(chat);
                            if (typingLabel != null) {
                              return ChatTypingText(label: typingLabel);
                            }
                            return reausabletext(
                              _getMessagePreview(chat),
                              fontsize: 11.sp,
                              color: Colors.grey,
                              maxline: 1,
                            );
                          }),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (chat.time?.isNotEmpty == true)
                          reausabletext(
                            _formatChatTime(chat.time!),
                            fontsize: 9.sp,
                            color: Colors.grey,
                            fontfamily: FontFamily.interMedium,
                          ),
                        SizedBox(height: 5.h),
                        Icon(
                          Icons.archive_rounded,
                          size: 18.sp,
                          color: const Color(0xFF6B4DFF),
                        ),
                        SizedBox(height: 5.h),
                        if (chat.unreadCount != null && chat.unreadCount! > 0)
                          Container(
                            constraints: BoxConstraints(
                              minWidth: 18.w,
                              minHeight: 18.w,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 5.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6B4DFF),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Center(
                              child: reausabletext(
                                "${chat.unreadCount}",
                                fontsize: 9.sp,
                                color: Colors.white,
                                fontfamily: FontFamily.interBold,
                              ),
                            ),
                          )
                        else if (controller.isChatMarkedUnread(chat))
                          Container(
                            width: 10.w,
                            height: 10.w,
                            decoration: const BoxDecoration(
                              color: Color(0xFF6B4DFF),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _getMessagePreview(PrivateChatModel chat) {
    final message = chat.message?.trim() ?? '';
    if (message.isEmpty) return appL10n.chatList_noMessagesYet;

    final userId = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>().currentUserId
        : null;
    return MessagePreviewBuilder.forChat(chat, currentUserId: userId).display;
  }

  String _formatChatTime(String value) {
    try {
      final dateTime = DateTime.parse(value).toLocal();
      final now = DateTime.now();

      final isToday = dateTime.year == now.year &&
          dateTime.month == now.month &&
          dateTime.day == now.day;

      if (isToday) {
        return appTime(dateTime);
      }

      final yesterday = now.subtract(const Duration(days: 1));

      final isYesterday = dateTime.year == yesterday.year &&
          dateTime.month == yesterday.month &&
          dateTime.day == yesterday.day;

      if (isYesterday) {
        return appL10n.common_yesterday;
      }

      return "${dateTime.day.toString().padLeft(2, '0')}/"
          "${dateTime.month.toString().padLeft(2, '0')}/"
          "${dateTime.year}";
    } catch (_) {
      return '';
    }
  }

  Future<void> _openChat(dynamic chat) async {
    // Archived group rows have no userId, so the private path below did
    // nothing on tap. Open them like the main Chats list does.
    if (chat is PrivateChatModel &&
        (chat.isGroup == true || chat.chatType == 'group')) {
      _openArchivedGroup(chat);
      return;
    }
    if (chat.userId == null) {
      return;
    }

    await ChatNavigation.openPrivateChat({
      "userData": MemberData(
        userId: chat.userId,
        name: chat.name,
        profileImage: chat.image,
        groupId: 0,
      ),
    });
  }

  /// Same arguments as the main Chats list (chatlist_screen `openChat`), so
  /// the group chat behaves the same; the chat stays archived.
  Future<void> _openArchivedGroup(PrivateChatModel chat) async {
    final groupId = chat.groupId?.toString() ?? chat.id?.toString() ?? '';
    if (groupId.isEmpty) return;

    final listCtrl = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>()
        : null;
    listCtrl?.markChatAsRead(chat);

    String groupCode = '';
    String isCreator = 'false';
    String isActive = 'true';
    String profileImg = chat.image ?? '';

    if (Get.isRegistered<GroupController>()) {
      final matched = Get.find<GroupController>()
          .groupData
          .firstWhereOrNull((g) => g.id?.toString() == groupId);
      if (matched != null) {
        groupCode = matched.groupCode ?? '';
        isCreator = (matched.isCreator ?? false).toString();
        isActive = (matched.isActive ?? true).toString();
        if (profileImg.isEmpty && matched.groupProfile != null) {
          profileImg = matched.groupProfile!;
        }
      }
    }

    await ChatNavigation.openGroupChat({
      "groupId": int.tryParse(groupId) ?? groupId,
      "groupName":
          chat.name ?? chat.groupName ?? appL10n.chatList_groupChatFallback,
      "groupProfile": profileImg,
      "groupImage": profileImg,
      "groupCode": groupCode,
      "isCreator": isCreator,
      "isActive": isActive,
      if (listCtrl != null && listCtrl.isGroupDeactivated(chat))
        "groupStatus": "deactivated",
    });
  }

  void _showArchivedChatOptions(
    BuildContext context,
    Offset position,
    dynamic chat,
    ChatListController controller,
  ) {
    CustomDropdownMenu.show(
      context: context,
      position: position,
      width: 190,
      items: [
        DropdownMenuItemData(
          icon: Icons.unarchive_outlined,
          title: appL10n.chatList_unarchiveChat,
          onTap: () {
            controller.unarchiveChat(chat);
          },
        ),
      ],
    );
  }

  String _getImageUrl(String? image) {
    if (image == null || image.trim().isEmpty) {
      return '';
    }

    final value = image.trim();

    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }

    return '$_imageBaseUrl/${value.startsWith('/') ? value.substring(1) : value}';
  }

  Widget _emptyArchivedChats() {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(
        horizontal: 16.w,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: 20.w,
        vertical: 42.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 68.w,
            height: 68.w,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFE9E7FF),
            ),
            child: Center(
              child: Icon(
                Icons.archive_outlined,
                size: 34.sp,
                color: const Color(0xFF6B4DFF),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          reausabletext(
            appL10n.chatList_noArchivedChats,
            fontsize: 15.sp,
            fontfamily: FontFamily.interBold,
            color: Colors.black87,
          ),
          SizedBox(height: 6.h),
          Center(
            child: reausabletext(
              appL10n.chatList_noArchivedChatsSubtitle,
              fontsize: 11.sp,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchivedSwipeableRow extends StatefulWidget {
  final Widget child;
  final String chatKey;
  final ValueNotifier<String?> openSwipeKey;
  final VoidCallback onActionPointerDown;
  final ValueChanged<bool> onSwipingChanged;
  final bool isUnread;
  final VoidCallback onUnarchive;
  final VoidCallback onToggleUnread;
  final VoidCallback onDelete;

  const _ArchivedSwipeableRow({
    required this.child,
    required this.chatKey,
    required this.openSwipeKey,
    required this.onActionPointerDown,
    required this.onSwipingChanged,
    required this.isUnread,
    required this.onUnarchive,
    required this.onToggleUnread,
    required this.onDelete,
  });

  @override
  State<_ArchivedSwipeableRow> createState() => _ArchivedSwipeableRowState();
}

class _ArchivedSwipeableRowState extends State<_ArchivedSwipeableRow> {
  double _dragExtent = 0.0;
  bool _isDragging = false;

  double get _actionWidth => 42.w;
  double get _maxReveal => _actionWidth * 3;

  @override
  void initState() {
    super.initState();
    widget.openSwipeKey.addListener(_handleOpenKeyChanged);
  }

  @override
  void didUpdateWidget(covariant _ArchivedSwipeableRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openSwipeKey != widget.openSwipeKey) {
      oldWidget.openSwipeKey.removeListener(_handleOpenKeyChanged);
      widget.openSwipeKey.addListener(_handleOpenKeyChanged);
    }
  }

  @override
  void dispose() {
    widget.openSwipeKey.removeListener(_handleOpenKeyChanged);
    super.dispose();
  }

  void _handleOpenKeyChanged() {
    if (mounted) {
      setState(() {});
    }
    if (widget.openSwipeKey.value != widget.chatKey && _dragExtent != 0.0) {
      _close();
    }
  }

  void _close() {
    if (_dragExtent != 0.0) {
      setState(() {
        _dragExtent = 0.0;
        _isDragging = false;
      });
    }
    if (widget.openSwipeKey.value == widget.chatKey) {
      widget.openSwipeKey.value = null;
    }
  }

  Widget _actionBtn({
    required Color bgColor,
    required Color iconColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Listener(
      onPointerDown: (_) => widget.onActionPointerDown(),
      child: GestureDetector(
        onTap: () {
          _close();
          onTap();
        },
        child: Container(
          width: _actionWidth,
          color: bgColor,
          alignment: Alignment.center,
          child: Icon(icon, size: 18.sp, color: iconColor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool anyOpen = widget.openSwipeKey.value != null;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.r),
        child: Stack(
          children: [
            Positioned.fill(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _actionBtn(
                    bgColor: const Color(0xFFE8F8EE),
                    iconColor: const Color(0xFF239B56),
                    icon: Icons.unarchive_rounded,
                    onTap: widget.onUnarchive,
                  ),
                  _actionBtn(
                    bgColor: const Color(0xFFEAF2FF),
                    iconColor: const Color(0xFF3574D8),
                    icon: widget.isUnread
                        ? Icons.mark_email_read_outlined
                        : Icons.mark_email_unread_outlined,
                    onTap: widget.onToggleUnread,
                  ),
                  _actionBtn(
                    bgColor: const Color(0xFFFFEBEB),
                    iconColor: const Color(0xFFD9383A),
                    icon: Icons.delete_outline_rounded,
                    onTap: widget.onDelete,
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _dragExtent != 0.0 ? _close : null,
              onHorizontalDragStart: (_) {
                widget.onSwipingChanged(true);
                widget.openSwipeKey.value = widget.chatKey;
                setState(() => _isDragging = true);
              },
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _dragExtent =
                      (_dragExtent + details.delta.dx).clamp(-_maxReveal, 0.0);
                });
              },
              onHorizontalDragCancel: () {
                widget.onSwipingChanged(false);
                setState(() => _isDragging = false);
              },
              onHorizontalDragEnd: (details) {
                final vx = details.velocity.pixelsPerSecond.dx;
                final bool shouldOpen =
                    vx < -250 || _dragExtent < -_maxReveal * 0.45;
                setState(() {
                  _isDragging = false;
                  _dragExtent = shouldOpen ? -_maxReveal : 0.0;
                });
                widget.openSwipeKey.value = shouldOpen ? widget.chatKey : null;
              },
              child: AnimatedContainer(
                duration: _isDragging
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(_dragExtent, 0, 0),
                color: Colors.white,
                child: AbsorbPointer(
                  absorbing: anyOpen || _dragExtent != 0.0,
                  child: widget.child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

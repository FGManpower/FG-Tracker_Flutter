import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/Dialog/DialogBox.dart';
import 'package:fgtracker/app/Core/values/Utils.dart' show Utils;
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/utility.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/support_service.dart';
import 'package:fgtracker/app/Data/Services/phone_normalizer.dart';
import 'package:fgtracker/app/Model/ContactMessage.dart';
import 'package:fgtracker/app/Model/LocationMessage.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/Data/Services/disappearing_messages_service.dart';
import 'package:fgtracker/app/modules/Messages/Controller/MessageController.dart';
import 'package:fgtracker/app/modules/Messages/widgets/disappearing_messages_sheet.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/widgets/PinnedMessageBanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../widgets/ChatInputArea.dart';
import '../widgets/ChatList.dart';
import '../widgets/typing_indicator_bubble.dart';
import '../../../Core/util/message_preview_builder.dart';
import 'ContactPickerPage.dart';
import 'LocationPickerPage.dart';
import 'UserProfileScreen.dart';

class ChatScreen extends GetView<MessageController> {
  const ChatScreen({super.key});

  GroupController get groupController => Get.isRegistered<GroupController>()
      ? Get.find<GroupController>()
      : Get.put(GroupController());

  static const Color _purple = Color(0xFF5045B9);
  static const Color _scaffoldBg = Color(0xFFF5F3FB);

  Future<void> _sendMessage() async {
    await controller.sendMessage(textController: controller.textEditingController);
  }

  void _dismissKeyboard(BuildContext context) {
    if (MediaQuery.of(context).viewInsets.bottom > 0) {
      FocusScope.of(context).unfocus();
    }
    if (controller.showEmoji.value) {
      controller.showEmoji.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final userData = controller.memberData;
    final scaffold = Scaffold(
        backgroundColor: _scaffoldBg,
        resizeToAvoidBottomInset: true,
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(64.h),
          child: Obx(() {
            if (controller.isSelectionMode.value) {
              return _buildSelectionAppBar();
            }
            if (controller.isSearching.value) {
              return _buildSearchAppBar();
            }

            final isOnline = controller.isPeerOnline.value;
            final lastSeenText = controller.peerLastSeen.value;

            return _buildNormalAppBar(
              context,
              userData,
              isOnline,
              lastSeenText,
            );
          }),
        ),
        body: SafeArea(
          top: true,
          bottom: false,
          child: Column(
            children: [
              Obx(() {
                final pinned = controller.pinnedMessage.value;
                if (pinned == null || !controller.showPinnedBanner.value) {
                  return const SizedBox.shrink();
                }
                return PinnedMessageBanner(
                  pinnedMessage: pinned,
                  onTap: () => controller.scrollToPinnedMessage(),
                  onClose: () => controller.unpinMessage(),
                  onUnpin: () => controller.unpinMessage(),
                );
              }),
              DisappearingMessagesBanner(
                chatKey: DisappearingMessagesService.privateChatKey(
                  userData.userId,
                ),
                chatTitle: userData.name?.toString(),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is UserScrollNotification &&
                        notification.direction != ScrollDirection.idle) {
                      _dismissKeyboard(context);
                    }
                    return false;
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () => _dismissKeyboard(context),
                        child: ChatList(controller: controller),
                      ),
                        Obx(() {
                          final isVisible = controller.showFloatingDate.value;
                          final date = controller.floatingDate.value;
                          if (date.isEmpty) return const SizedBox.shrink();

                          return IgnorePointer(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: AnimatedSlide(
                                offset:
                                    isVisible ? Offset.zero : const Offset(0, -0.8),
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                child: AnimatedOpacity(
                                  opacity: isVisible ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade300,
                                        borderRadius: BorderRadius.circular(18),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.10),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        date,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        _buildScrollToBottomButton(),
                      ],
                    ),
                  ),
                ),
              // Typing bubble sits at the end of the conversation, right
              // under the last message (the header also says "typing...").
              Obx(() => TypingIndicatorSlot(
                    visible: controller.isPeerTyping.value,
                    background: _scaffoldBg,
                  )),
              Obx(() {
                ContactNameResolver.instance.version.value;
                final reply = controller.replyMessage.value;
                if (reply == null) return const SizedBox.shrink();

                final previewText =
                    MessagePreviewBuilder.forMessage(reply).display;
                final myId =
                    Global.storageServices.get(PrefConst.userId)?.toString();
                final rawPhone = (userData is MemberData
                        ? userData.mobileNo?.toString().trim()
                        : null) ??
                    '';
                final senderLabel = reply.senderId?.toString() == myId
                    ? context.l10n.common_you
                    : ContactNameResolver.instance.resolve(
                        phone: rawPhone,
                        dbName: (reply.senderName?.toString().trim().isNotEmpty == true
                            ? reply.senderName.toString()
                            : (userData.name?.toString() ?? "")),
                      );

                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => _dismissKeyboard(context),
                  child: Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: const Border(
                        left: BorderSide(color: _purple, width: 4),
                      ),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                senderLabel.isNotEmpty
                                    ? senderLabel
                                    : context.l10n.chat_unknown,
                                style: const TextStyle(
                                  color: _purple,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(previewText,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: controller.clearReply,
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              Obx(() {
                if (controller.isBlocked.value) {
                  return _buildBlockedMessage();
                }

                return ChatInputArea(
                  messageText: controller.messageText,
                  imagePath: controller.imagePaths,
                  videoPaths: controller.videoPaths,
                  videoThumbnails: controller.videoThumbnails,
                  videoDurations: controller.videoDurations,
                  documentPath: controller.documentPath,
                  isSending: controller.isSending,
                  textController: controller.textEditingController,
                  messageController: controller,
                  onSend: _sendMessage,
                  uploadingVideoIndexes: controller.uploadingVideoIndexes,
                  videoUploadProgress: controller.videoUploadProgress,
                  onImageSelected: (paths) {
                    controller.imagePaths.addAll(paths);
                  },
                  onVoiceSend: (voicePath) {
                    if (Utility.isNotNullEmptyOrFalse(voicePath)) {
                      controller.uploadAudio(voicePath);
                    }
                  },
                  onVideosSelected: (paths) async {
                    if (paths.isNotEmpty) {
                      await controller.addVideos(paths);
                    }
                  },
                  isUploadingVideo: controller.isUploadingVideo,
                  uploadProgress: controller.uploadProgress,
                  onDocumentSelected: (path) async {
                    if (Utility.isNotNullEmptyOrFalse(path)) {
                      controller.documentPath.value = path;
                    }
                  },
                  onLocationSelected: () async {
                    final location = await Get.to<LocationMessage>(
                      () => const LocationPickerPage(),
                    );

                    if (location != null) {
                      await controller.sendLocation(location: location);
                    }
                  },
                  onContactSelected: () async {
                    final contact = await Get.to<ContactMessage>(
                      () => const ContactPickerPage(),
                    );

                    if (contact != null) {
                      await controller.sendContact(contact: contact);
                    }
                  },
                );
              })
            ],
          ),
        ),
      );

    // canPop keeps the iOS swipe-back gesture; while the emoji panel or
    // in-chat search is open, system back / swipe closes it first.
    // The leave/cleanup runs once after any real pop.
    return Obx(() => PopScope(
          canPop: !controller.showEmoji.value && !controller.isSearching.value,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) {
              controller.onRoutePopped();
            } else if (controller.showEmoji.value) {
              controller.showEmoji.value = false;
            } else if (controller.isSearching.value) {
              controller.stopSearch();
            }
          },
          child: scaffold,
        ));
  }

  Widget _buildScrollToBottomButton() {
    return Obx(() {
      final isVisible = controller.showScrollToBottom.value;
      final unreadCount = controller.unreadBelowCount.value;

      return Positioned(
        bottom: 12.h,
        right: 14.w,
        child: AnimatedScale(
          scale: isVisible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: isVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 150),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: () {
                    controller.scrollToBottom();
                    controller.unreadBelowCount.value = 0;
                    controller.showScrollToBottom.value = false;
                  },
                  child: Container(
                    width: 38.w,
                    height: 38.w,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _purple,
                        size: 24.sp,
                      ),
                    ),
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: -4.h,
                    right: -4.w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 5.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: _purple,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      constraints: BoxConstraints(
                        minWidth: 18.w,
                        minHeight: 18.h,
                      ),
                      child: Center(
                        child: Text(
                          unreadCount > 99 ? "99+" : "$unreadCount",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildSelectionAppBar() {
    final count = controller.selectedMessages.length;
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0.5,
      leading: IconButton(
        icon: const Icon(Icons.close_rounded, color: _purple),
        onPressed: controller.clearSelectionMode,
      ),
      title: Text(
        '$count selected',
        style: TextStyle(
          color: _purple,
          fontSize: 17.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Forward',
          icon: Icon(Icons.forward_rounded, color: _purple, size: 24.sp),
          onPressed: controller.selectedMessages.isEmpty
              ? null
              : () {
                  final list =
                      List.of(controller.selectedMessages);
                  controller.clearSelectionMode();
                  Get.toNamed(
                    Routes.forwardMessageScreen,
                    arguments: {
                      'message': list.first,
                      'messages': list,
                      'sourceType': 'private',
                    },
                  );
                },
        ),
        SizedBox(width: 6.w),
      ],
    );
  }

  Widget _buildSearchAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      scrolledUnderElevation: AppBarStyle.scrolledUnderElevation,
      elevation: 0,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(onTap: () => controller.stopSearch()),
      title: TextField(
        autofocus: true,
        decoration: InputDecoration(
          hintText: appL10n.chat_searchMessagesHint,
          border: InputBorder.none,
          hintStyle: const TextStyle(color: Colors.grey),
        ),
        style: const TextStyle(color: Colors.black, fontSize: 16),
        onChanged: controller.onSearchChanged,
      ),
      actions: [
        Obx(() {
          final total = controller.searchResultIds.length;
          final current = controller.currentSearchIndex.value;
          final display = total == 0 ? "0/0" : "${total - current}/$total";
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Text(display,
                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          );
        }),
        Obx(() => IconButton(
              icon: const Icon(Icons.keyboard_arrow_up, color: Colors.black),
              onPressed: controller.searchResultIds.isEmpty
                  ? null
                  : controller.previousSearchResult,
            )),
        Obx(() => IconButton(
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black),
              onPressed: controller.searchResultIds.isEmpty
                  ? null
                  : controller.nextSearchResult,
            )),
      ],
    );
  }

  Widget _buildNormalAppBar(BuildContext context, dynamic userData,
      bool isOnline, String lastSeenText) {
    return AppBar(
      elevation: 0,
      backgroundColor: _scaffoldBg,
      surfaceTintColor: _scaffoldBg,
      scrolledUnderElevation: AppBarStyle.scrolledUnderElevation,
      automaticallyImplyLeading: false,
      toolbarHeight: 64.h,
      titleSpacing: 0,
      title: Padding(
        padding: EdgeInsets.only(left: 12.w, right: 8.w),
        child: Row(
          children: [
            AppBackButton(
              onTap: () {
                controller.handleBackPressed(
                  context,
                  groupID:
                      int.tryParse(userData.groupId?.toString() ?? "0") ?? 0,
                );
              },
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: GestureDetector(
                // The whole area (photo, name, status and the gaps) opens
                // the profile, not only the text.
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  // Same as group: leave no emoji panel / keyboard behind
                  // the profile page.
                  _dismissKeyboard(context);
                  FocusScope.of(context).unfocus();
                  final cId = int.tryParse(controller.privateChatId.value.toString());
                  Get.to(() => UserProfileScreen(
                    userData: userData,
                    chatId: cId,
                  ));
                },
                child: Row(
                  children: [
                    Container(
                      height: 40.w,
                      width: 40.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey.shade200,
                      ),
                      child: !DefaultProfileAvatar.isPlaceholderImage(
                              userData.profileImage?.toString())
                          ? ClipOval(
                              child: Image.network(
                                (userData.profileImage
                                            .toString()
                                            .trim()
                                            .startsWith('http://') ||
                                        userData.profileImage
                                            .toString()
                                            .trim()
                                            .startsWith('https://'))
                                    ? userData.profileImage.toString().trim()
                                    : "${ConstRes.aImageBaseUrl}${userData.profileImage.toString().trim()}",
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    DefaultProfileAvatar(
                                  size: 40.w,
                                  iconSize: 22.sp,
                                ),
                              ),
                            )
                          : DefaultProfileAvatar(
                              size: 40.w,
                              iconSize: 22.sp,
                            ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Obx(() {
                            ContactNameResolver.instance.version.value;
                            final rawName =
                                userData.name?.toString().trim() ?? '';
                            final rawPhone = (userData is MemberData
                                    ? userData.mobileNo?.toString().trim()
                                    : null) ??
                                '';
                            final isSupport = SupportService.instance.isSupportUser(
                              userId: controller.memberData.userId,
                              mobileNo: rawPhone,
                            );
                            final displayName = ContactNameResolver.instance.resolve(
                              phone: rawPhone,
                              dbName: rawName,
                              fallback: context.l10n.chat_unknown,
                            );
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w700,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                                if (isSupport) ...[
                                  SizedBox(width: 4.w),
                                  Icon(
                                    Icons.verified_rounded,
                                    size: 16.sp,
                                    color: const Color(0xFF4F46E5),
                                  ),
                                ],
                              ],
                            );
                          }),
                          Obx(() {
                            final isTyping = controller.isPeerTyping.value;
                            final currentOnline = controller.isPeerOnline.value;
                            final currentLastSeen = controller.peerLastSeen.value;
                            final isSupport =
                                SupportService.instance.isSupportUser(
                              userId: controller.memberData.userId,
                              mobileNo:
                                  controller.memberData.mobileNo?.toString(),
                            );
                            return Row(
                              children: [
                                if (currentOnline && !isTyping)
                                  Container(
                                    width: 7.w,
                                    height: 7.w,
                                    margin: EdgeInsets.only(right: 5.w),
                                    decoration: const BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    isTyping
                                        ? context.l10n.chat_typing
                                        : (currentOnline
                                            ? context.l10n.common_online
                                            : (isSupport
                                                ? context.l10n.common_offline
                                                : currentLastSeen)),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: (isTyping || currentOnline)
                                          ? Colors.green
                                          : Colors.grey.shade600,
                                      fontSize: 11.sp,
                                      fontWeight: isTyping
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      fontStyle: isTyping
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: 4.w),
            if (!SupportService.instance.isSupportUser(
              userId: controller.memberData.userId,
              mobileNo: controller.memberData.mobileNo?.toString(),
            )) ...[
              _roundIconBtn(
                icon: Icons.call_rounded,
                onTap: () {
                  CallService().startOutGoingCall(context,
                      callerId:
                          Global.storageServices.get(PrefConst.userId).toString(),
                      remoteUserId: controller.memberData.userId.toString(),
                      is_video: false,
                      callerName: controller.memberData.name.toString(),
                      callerProfile: controller.memberData.profileImage);
                },
              ),
              SizedBox(width: 6.w),
              _roundIconBtn(
                icon: Icons.videocam_rounded,
                onTap: () {
                  CallService().startOutGoingCall(context,
                      callerId:
                          Global.storageServices.get(PrefConst.userId).toString(),
                      remoteUserId: controller.memberData.userId.toString(),
                      is_video: true,
                      callerName: controller.memberData.name.toString(),
                      callerProfile: controller.memberData.profileImage);
                },
              ),
            ],
            SizedBox(width: 2.w),
            Theme(
              data: Theme.of(context).copyWith(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
              ),
              child: PopupMenuButton<int>(
                offset: const Offset(0, 50),
                color: const Color(0xFFF9F8FF),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
                icon: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: Icon(
                    Icons.more_vert_rounded,
                    color: _purple,
                    size: 24.sp,
                  ),
                ),
                onSelected: (value) {
                  if (value == 0) {
                    controller.startSearch();
                    return;
                  }

                  if (value == 4) {
                    DisappearingMessagesSheet.show(
                      context,
                      chatKey: DisappearingMessagesService.privateChatKey(
                        userData.userId,
                      ),
                      chatTitle: userData.name?.toString(),
                    );
                    return;
                  }

                  if (value == 1) {
                    CommonDialog.ConfirmationDialog(
                      title: context.l10n.chat_clearChat,
                      content: context.l10n.chat_clearChatConfirm,
                      confirm: context.l10n.chat_clear,
                      onConfirm: () {
                        Get.back();

                        controller.clearPrivateChat();
                      },
                    );
                    return;
                  }

                  final isGroupChat = (userData.groupId ?? 0) != 0;

                  if (!isGroupChat) {
                    return;
                  }

                  if (value == 2) {
                    groupController.groupName.text =
                        controller.arguments?['groupName'] ?? "";

                    DialogBox().showUpdateGroupBottomSheet(
                      context: context,
                      controller: groupController,
                      groupId: userData.groupId.toString(),
                    );
                  } else if (value == 3) {
                    CommonDialog.ConfirmationDialog(
                      title: context.l10n.chat_removeMember,
                      content: context.l10n.chat_removeMemberConfirm,
                      confirm: context.l10n.common_remove,
                      onConfirm: () {
                        groupController.deleteGroupMember(
                          context,
                          groupId: userData.groupId.toString(),
                          groupMemberId:
                              controller.memberData.userId.toString(),
                          onSuccess: (success) {
                            if (success) {
                              Get.offAllNamed(Routes.Home_Screen);
                            }
                          },
                        );
                      },
                    );
                  }
                },
                itemBuilder: (context) {
                  final isGroupChat = (userData.groupId ?? 0) != 0;

                  return [
                    _buildPopupMenuItem(
                      value: 0,
                      icon: Icons.search,
                      iconColor: _purple,
                      title: context.l10n.chat_searchMessages,
                    ),
                    _buildPopupMenuItem(
                      value: 4,
                      icon: Icons.av_timer_rounded,
                      iconColor: _purple,
                      title: 'Disappearing messages',
                    ),
                    _buildPopupMenuItem(
                      value: 1,
                      icon: Icons.delete_outline_rounded,
                      iconColor: Colors.redAccent,
                      title: context.l10n.chat_clearChat,
                      isDestructive: true,
                    ),
                    if (isGroupChat)
                      _buildPopupMenuItem(
                        value: 2,
                        icon: Icons.edit_rounded,
                        iconColor: _purple,
                        title: context.l10n.chat_updateGroup,
                      ),
                    if (isGroupChat)
                      _buildPopupMenuItem(
                        value: 3,
                        icon: Icons.person_remove_rounded,
                        iconColor: Colors.redAccent,
                        title: context.l10n.chat_deleteMember,
                        isDestructive: true,
                      ),
                  ];
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<int> _buildPopupMenuItem({
    required int value,
    required IconData icon,
    required Color iconColor,
    required String title,
    bool isDestructive = false,
  }) {
    return PopupMenuItem<int>(
      value: value,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      height: 46.h,
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20.sp),
          SizedBox(width: 14.w),
          // Plain Text (wraps): the popup menu measures intrinsic widths,
          // which AutoFitText's LayoutBuilder does not support.
          Flexible(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: isDestructive ? Colors.redAccent : const Color(0xFF1B1B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundIconBtn({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36.w,
        width: 36.w,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(icon, color: _purple, size: 18.sp),
      ),
    );
  }

  Widget _buildBlockedMessage() {
    final blockedByMe = controller.blockedByMe.value;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 20.w,
        vertical: 14.h,
      ),
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.block_rounded,
            color: Colors.red,
            size: 22.sp,
          ),
          SizedBox(height: 6.h),
          Text(
            blockedByMe
                ? appL10n.chat_youBlockedContact
                : appL10n.chat_contactBlockedYou,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.red,
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (blockedByMe) ...[
            SizedBox(height: 8.h),
            GestureDetector(
              onTap: () async {
                final userId = controller.memberData.userId;

                if (userId == null) return;

                final confirmed = await Get.dialog<bool>(
                  AlertDialog(
                    title: Text(appL10n.chat_unblockContact),
                    content: Text(
                      appL10n.chat_unblockContactConfirm,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Get.back(result: false);
                        },
                        child: Text(appL10n.common_cancel),
                      ),
                      TextButton(
                        onPressed: () {
                          Get.back(result: true);
                        },
                        child: Text(
                          appL10n.chat_unblock,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );

                if (confirmed != true) return;

                final message = await controller.unblockUser(
                  int.parse(userId.toString()),
                );

                if (message != null) {
                  Utils().fluttertoast(message);
                }
              },
              child: Text(
                appL10n.chat_unblock,
                style: TextStyle(
                  color: _purple,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

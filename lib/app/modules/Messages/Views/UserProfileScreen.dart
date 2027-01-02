import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Core/util/last_seen_formatter.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/Tracking.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/profile_navigation.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/Data/Services/support_service.dart';
import 'package:fgtracker/app/Data/Services/phone_normalizer.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Model/profile_details_model.dart';
import 'package:fgtracker/app/Data/Services/chat_translation_service.dart';
import 'package:fgtracker/app/Data/Services/disappearing_messages_service.dart';
import 'package:fgtracker/app/modules/Messages/Controller/MessageController.dart';
import 'package:fgtracker/app/modules/Messages/Views/Group/media_links_docs_screen.dart';
import 'package:fgtracker/app/modules/Messages/widgets/chat_language_picker.dart';
import 'package:fgtracker/app/modules/Messages/widgets/disappearing_messages_sheet.dart';
import 'package:fgtracker/app/Core/util/chat_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../Data/Services/Socket/Socket_Message_Services.dart';
import '../Controller/user_profile_details_controller.dart';
import '../Controller/chat_list_controller.dart';
import 'package:fgtracker/app/Model/GetMessage.dart' hide BlockStatus;

class UserProfileScreen extends StatefulWidget {
  final MemberData? userData;
  final int? chatId;

  const UserProfileScreen({super.key, this.userData, this.chatId});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late final String _controllerTag =
      'user_profile_${widget.userData?.userId ?? widget.chatId ?? identityHashCode(this)}';
  late final UserProfileDetailsController _apiController =
      Get.put(UserProfileDetailsController(), tag: _controllerTag);

  @override
  void dispose() {
    if (Get.isRegistered<UserProfileDetailsController>(tag: _controllerTag)) {
      Get.delete<UserProfileDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  MessageController? get _chatController =>
      Get.isRegistered<MessageController>()
          ? Get.find<MessageController>()
          : null;

  bool get _isUserBlocked {
    if (_chatController != null) {
      return _chatController!.isBlocked.value || _apiController.isBlocked.value;
    }
    return _apiController.isBlocked.value;
  }

  static const Color _purple = Color(0xFF1E1466);
  static const Color _lightPurple = Color(0xFF5045B9);
  static const Color _bg = Color(0xFFF4F3F8);

  String get _myId => Global.storageServices.get(PrefConst.userId).toString();

  @override
  void initState() {
    super.initState();
    int cId = widget.chatId ??
        int.tryParse(widget.userData?.chatId?.toString() ?? '') ??
        int.tryParse(_chatController?.privateChatId.value.toString() ?? '') ??
        0;

    if (_chatController != null) {
      _apiController.isBlocked.value = _chatController!.isBlocked.value;
    } else {
      final uid = widget.userData?.userId ?? widget.userData?.id;
      if (uid != null && Get.isRegistered<ChatListController>()) {
        try {
          final c = Get.find<ChatListController>();
          for (final list in [c.privateChats, c.archivedChats]) {
            final chat = list.firstWhereOrNull(
              (ch) =>
                  ch.isGroup != true && ch.userId?.toString() == uid.toString(),
            );
            if (chat != null &&
                (chat.isBlocked == true || chat.blockedByMe == true)) {
              _apiController.isBlocked.value = true;
              break;
            }
          }
        } catch (_) {}
      }
    }

    final uidStr = (widget.userData?.userId ?? widget.userData?.id)?.toString();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (cId != 0) {
        _apiController.fetchProfileDetails(cId).then((_) {
          if (_chatController != null &&
              _apiController.profileData.value?.blockStatus != null) {
            final bs = _apiController.profileData.value!.blockStatus!;
            if (bs.isBlocked == true || bs.blockedByMe == true) {
              _chatController!.isBlocked.value = true;
            }
          }
        });
      } else if (uidStr != null && uidStr.isNotEmpty && uidStr != 'null') {
        _apiController.fetchProfileDetailsByPeer(uidStr);
      } else {
        _apiController.isLoading.value = false;
      }
    });
  }

  ProfileDetailsData? get _profileData {
    final dynamic val = _apiController.profileData.value;
    ProfileDetailsData? apiData;
    if (val is ProfileDetailsData) {
      apiData = val;
    } else if (val is ProfileDetailsModel) {
      apiData = val.data;
    }

    if (apiData != null && apiData.user != null) {
      if (widget.userData != null) {
        final u = widget.userData!;
        if ((apiData.user!.name == null || apiData.user!.name!.isEmpty) &&
            u.name != null) {
          apiData.user!.name = u.name;
        }
        if ((apiData.user!.profileImage == null ||
                apiData.user!.profileImage!.isEmpty) &&
            u.profileImage != null) {
          apiData.user!.profileImage = u.profileImage.toString();
        }
        if ((apiData.user!.mobileNo == null ||
                apiData.user!.mobileNo!.isEmpty) &&
            u.mobileNo != null) {
          apiData.user!.mobileNo = u.mobileNo.toString();
          apiData.user!.phone ??= u.mobileNo.toString();
        }
        if (apiData.user!.location == null && u.location != null) {
          apiData.user!.location =
              LocationData(area: u.location.toString(), city: '');
        }
        if (apiData.user!.locationSharing == null &&
            u.locationSharing != null) {
          apiData.user!.locationSharing = u.locationSharing;
        }
      }
      return apiData;
    }

    if (widget.userData != null) {
      return _buildFallbackFromUserData(widget.userData!);
    }

    return apiData;
  }

  ProfileDetailsData _buildFallbackFromUserData(MemberData u) {
    final name = (u.name != null &&
            u.name.toString().trim().isNotEmpty &&
            u.name.toString().toLowerCase() != 'null')
        ? u.name.toString().trim()
        : appL10n.chatList_memberFallback;
    final phone = u.mobileNo?.toString() ?? '';
    final locStr = u.location?.toString() ?? '';
    final isOnline = u.isOnline == true ||
        Tracking().isOnline(
          rawIsOnline: u.isOnline,
          lastSeen: u.lastSeen,
          thresholdMinutes: 5,
        );
    final lastSeenStr = u.lastSeen?.toString();

    String displayLastSeen = appL10n.common_offline;
    if (isOnline) {
      displayLastSeen = appL10n.common_online;
    } else if (lastSeenStr != null && lastSeenStr.isNotEmpty) {
      final parsed = Tracking.parseDateTime(lastSeenStr);
      if (parsed != null) {
        displayLastSeen = Tracking().getTimeAgo(parsed);
      } else {
        displayLastSeen =
            lastSeenStr.toLowerCase() == 'offline' ? appL10n.common_offline : lastSeenStr;
      }
    }

    return ProfileDetailsData(
      chatId: widget.chatId ?? u.chatId,
      chatType: "private",
      user: UserDetails(
        userId: u.userId ?? u.id,
        name: name,
        mobileNo: phone,
        phone: phone,
        profileImage: u.profileImage?.toString(),
        isOnline: isOnline,
        lastSeen: displayLastSeen,
        rawLastSeen: lastSeenStr,
        locationSharing: u.locationSharing,
        location:
            locStr.isNotEmpty ? LocationData(area: locStr, city: "") : null,
      ),
      mediaSummary: MediaSummary(totalMedia: 0),
      media: MediaDetails(
        photos: [],
        videos: [],
        audio: [],
        documents: [],
        links: [],
      ),
      blockStatus: BlockStatus(
        isBlocked: false,
        blockedByMe: false,
        canMessage: true,
      ),
    );
  }

  ProfileDetailsData _getDummyData() {
    return ProfileDetailsData(
      user: UserDetails(
        userId: 0,
        name: "Loading User Name Full",
        profileImage: "",
        isOnline: true,
        lastSeen: "Loading status...",
        mobileNo: "+91 00000 00000",
        location: LocationData(
          area: "Loading Area",
          city: "Loading City",
        ),
      ),
      media: MediaDetails(
        photos: [
          MediaItem(id: 1, type: "photo"),
          MediaItem(id: 2, type: "photo"),
        ],
        videos: [MediaItem(id: 3, type: "video")],
        audio: [MediaItem(id: 4, type: "audio")],
      ),
      mediaSummary: MediaSummary(totalMedia: 4),
      blockStatus: BlockStatus(
        isBlocked: false,
        blockedByMe: false,
        canMessage: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: AppBarStyle.surfaceTintColor,
        leadingWidth: AppBarStyle.leadingWidth,
        leading: AppBarStyle.leading(onTap: () => Get.back()),
      ),
      body: SafeArea(
        child: Obx(() {
          final bool isLoading = _apiController.isLoading.value && widget.userData == null;
          final ProfileDetailsData? data =
              isLoading ? _getDummyData() : _profileData;

          if (!isLoading && (data == null || data.user == null)) {
            return Center(
              child: Text(
                context.l10n.chatList_profileNotFound,
                style: TextStyle(fontSize: 16.sp, color: _purple),
              ),
            );
          }

          return Skeletonizer(
            enabled: isLoading,
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              children: [
                _buildProfileHeader(data!.user!),
                SizedBox(height: 24.h),
                _buildQuickActions(data.user!),
                SizedBox(height: 16.h),
                _buildMediaCard(data.media, data.mediaSummary),
                SizedBox(height: 12.h),
                _buildAboutCard(data.user!),
                SizedBox(height: 8.h),
                _buildChatLanguageCard(data.user!),
                SizedBox(height: 8.h),
                _buildDisappearingMessagesCard(data.user!),
                SizedBox(height: 8.h),
                _buildCommonGroupsCard(data.commonGroups),
                SizedBox(height: 8.h),
                _buildClearChatCard(),
                SizedBox(height: 8.h),
                _buildBlockCard(data.user!, data.blockStatus, isLoading),
                SizedBox(height: 24.h),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ignore: unused_element
  Widget _roundBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: _purple, size: 20.sp),
      ),
    );
  }

  Widget _buildProfileHeader(UserDetails user) {
    final img = user.profileImage ?? "";
    final name = ContactNameResolver.instance.resolve(
      phone: user.mobileNo ?? user.phone ?? widget.userData?.mobileNo,
      dbName: user.name ?? widget.userData?.name,
      fallback: appL10n.chatList_memberFallback,
    );
    final isOnline = user.isOnline ?? false;
    final statusText = (isOnline
            ? null
            : formatLastSeen(context,
                Tracking.parseDateTime(user.rawLastSeen ?? user.lastSeen))) ??
        user.lastSeen ??
        appL10n.common_offline;

    final fullImageUrl = profileImageUrl(img);

    return Column(
      children: [
        GestureDetector(
          onTap: fullImageUrl.isEmpty
              ? null
              : () => showFullScreenPhoto(name: name, imageUrl: fullImageUrl),
          child: Container(
          height: 100.w,
          width: 100.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _lightPurple, width: 2),
            color: Colors.grey.shade200,
          ),
          child: !DefaultProfileAvatar.isPlaceholderImage(img)
              ? ClipOval(
                  child: Image.network(
                    (img.startsWith('http://') || img.startsWith('https://'))
                        ? img
                        : "${ConstRes.aImageBaseUrl}$img",
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => DefaultProfileAvatar(
                      size: 92.w,
                      iconSize: 45.sp,
                    ),
                  ),
                )
              : DefaultProfileAvatar(
                  size: 92.w,
                  iconSize: 45.sp,
                ),
        ),
        ),
        SizedBox(height: 12.h),
        Text(
          name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w800,
            color: _purple,
          ),
        ),
        // SizedBox(height: 4.h),
        // Text(
        //   "FG Tracker Member",
        //   style: TextStyle(
        //     fontSize: 13.sp,
        //     color: _lightPurple.withOpacity(0.8),
        //     fontWeight: FontWeight.w500,
        //   ),
        // ),
        SizedBox(height: 8.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: isOnline ? const Color(0xFFE8F6ED) : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 8.w,
                width: 8.w,
                decoration: BoxDecoration(
                  color:
                      isOnline ? const Color(0xFF2BB673) : Colors.grey.shade500,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: isOnline ? _lightPurple : Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openChat(UserDetails user) {
    if (_chatController != null &&
        _chatController!.memberData.userId?.toString() == user.userId?.toString()) {
      Get.back();
    } else {
      MemberData md = MemberData(
        userId: user.userId,
        name: user.name,
        profileImage: user.profileImage,
      );
      ChatNavigation.openPrivateChat({
        "userData": md,
        "chatId": widget.chatId,
        "groupName": user.name ?? appL10n.chatList_title,
        "isCreator": false,
        "type": "chatScreen",
        "chatType": "private",
        "groupId": 0,
        "source": "user_profile_screen",
      });
    }
  }

  void _startCall(UserDetails user, {required bool isVideo}) {
    if (_chatController != null) {
      CallService().startOutGoingCall(context,
          callerId: _myId,
          remoteUserId: (user.userId ?? "").toString(),
          is_video: isVideo,
          callerName: user.name,
          callerProfile: user.profileImage);
      return;
    }

    // Same entry as every other call: live-call check + permissions
    // (BUG-CALL-21, BUG-CALL-30).
    CallService().startOutGoingCall(context,
        callerId: _myId,
        remoteUserId: (user.userId ?? "").toString(),
        is_video: isVideo,
        callerName: user.name ?? appL10n.chatList_memberFallback,
        callerProfile: user.profileImage);
  }

  Widget _buildQuickActions(UserDetails user) {
    final isSupport = SupportService.instance.isSupportUser(
      userId: user.userId ?? widget.userData?.userId,
      mobileNo: user.mobileNo ?? user.phone ?? widget.userData?.mobileNo,
    );
    return Row(
      children: [
        _quickAction(
          icon: Icons.chat_bubble_rounded,
          label: appL10n.chatList_profileMessage,
          onTap: () => _openChat(user),
        ),
        if (!isSupport) ...[
          SizedBox(width: 10.w),
          _quickAction(
            icon: Icons.call,
            label: appL10n.chatList_profileCall,
            onTap: () => _startCall(user, isVideo: false),
          ),
          SizedBox(width: 10.w),
          _quickAction(
            icon: Icons.videocam_rounded,
            label: appL10n.chatList_profileVideoCall,
            onTap: () => _startCall(user, isVideo: true),
          ),
        ],
      ],
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: _lightPurple, size: 24.sp),
              SizedBox(height: 6.h),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: _purple,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatUrl(String? url) {
    if (url == null || url.isEmpty) return "";
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    return "${ConstRes.aImageBaseUrl}$url";
  }

  Widget _buildMediaCard(MediaDetails? media, MediaSummary? summary) {
    List<MessageData> convertedMessages = [];

    if (media != null) {
      for (var p in media.photos ?? []) {
        final pUrl = _formatUrl(p.url ?? p.displayUrl);
        if (pUrl.isNotEmpty) {
          convertedMessages.add(MessageData(
            messageType: 'image',
            content: pUrl,
          ));
        }
      }

      for (var v in media.videos ?? []) {
        final vUrl = _formatUrl(v.url);
        final dUrl = _formatUrl(v.displayUrl);
        if (vUrl.isNotEmpty) {
          convertedMessages.add(MessageData(
            messageType: 'video',
            content: dUrl.isNotEmpty ? '$vUrl||$dUrl' : vUrl,
          ));
        }
      }

      for (var a in media.audio ?? []) {
        final aUrl = _formatUrl(a.url);
        if (aUrl.isNotEmpty) {
          convertedMessages.add(MessageData(
            messageType: 'audio',
            content: aUrl,
          ));
        }
      }

      for (var d in media.documents ?? []) {
        final dUrl = _formatUrl(d.url);
        if (dUrl.isNotEmpty) {
          convertedMessages.add(MessageData(
            messageType: 'document',
            content: dUrl,
          ));
        }
      }

      for (var l in media.links ?? []) {
        final linkUrl = l.url ?? l.link ?? "";
        if (linkUrl.isNotEmpty) {
          convertedMessages.add(MessageData(
            messageType: 'link',
            content: linkUrl,
          ));
        }
      }
    }

    List<MediaItem> previewMedia = [];
    if (media != null) {
      previewMedia.addAll(media.photos ?? []);
      previewMedia.addAll(media.videos ?? []);
      previewMedia.addAll(media.audio ?? []);
    }

    final displayMedia = previewMedia.take(4).toList();
    final total = summary?.totalMedia ?? 0;

    return _whiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              Get.to(
                () => MediaLinksDocsScreen(mediaMessages: convertedMessages),
              );
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    appL10n.chatList_mediaLinksDocs,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w800,
                      color: _purple,
                    ),
                  ),
                ),
                Text(
                  appL10n.common_viewAll,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: _lightPurple,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: _lightPurple,
                  size: 20.sp,
                ),
              ],
            ),
          ),
          if (displayMedia.isNotEmpty) ...[
            SizedBox(height: 14.h),
            SizedBox(
              height: 75.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: displayMedia.length > 4 ? 4 : displayMedia.length,
                separatorBuilder: (_, __) => SizedBox(width: 10.w),
                itemBuilder: (_, i) {
                  if (i == 3 && total > 4) {
                    return GestureDetector(
                      onTap: () => Get.to(
                        () => MediaLinksDocsScreen(
                          mediaMessages: convertedMessages,
                        ),
                      ),
                      child: Container(
                        width: 75.h,
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Center(
                          child: Text(
                            "+${total - 4}",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  final m = displayMedia[i];
                  final rawThumb =
                      (m.displayUrl != null && m.displayUrl!.isNotEmpty)
                          ? m.displayUrl!
                          : (m.url ?? "");
                  final thumb = _formatUrl(rawThumb);

                  return GestureDetector(
                    onTap: () => Get.to(
                      () => MediaLinksDocsScreen(
                        mediaMessages: convertedMessages,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12.r),
                      child: Container(
                        width: 75.h,
                        color: const Color(0xFFF3F1FB),
                        child: thumb.isNotEmpty
                            ? Image.network(
                                thumb,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    _mediaPlaceholder(m.type ?? ""),
                              )
                            : _mediaPlaceholder(m.type ?? ""),
                      ),
                    ),
                  );
                },
              ),
            ),
          ] else ...[
            SizedBox(height: 10.h),
            Text(
              appL10n.chatList_noMediaYet,
              style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade500),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mediaPlaceholder(String type) {
    IconData icon = Icons.insert_drive_file_rounded;
    if (type == "image" || type == "photo") {
      icon = Icons.image_rounded;
    } else if (type == "video") {
      icon = Icons.videocam_rounded;
    } else if (type == "audio") {
      icon = Icons.audiotrack_rounded;
    } else if (type == "document") {
      icon = Icons.description_rounded;
    } else if (type == "link") {
      icon = Icons.link_rounded;
    }

    return Center(child: Icon(icon, color: _lightPurple, size: 28.sp));
  }

  Widget _buildAboutCard(UserDetails user) {
    final String rawPhone = user.mobileNo ?? user.phone ?? "";
    final String phone = rawPhone.trim().isNotEmpty
        ? PhoneNormalizer.formatDisplay(rawPhone)
        : "";
    String locationStr = "";
    if (user.location != null) {
      if (user.location!.area != null) {
        locationStr += "${user.location!.area}, ";
      }
      if (user.location!.city != null) {
        locationStr += user.location!.city!;
      }
    }

    return _whiteCard(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appL10n.chatList_contactAndInfo,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              color: _purple,
            ),
          ),
          if (phone.isNotEmpty) ...[
            SizedBox(height: 14.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.phone_rounded,
                  color: _lightPurple,
                  size: 19.sp,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    phone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: _purple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (phone.isNotEmpty && locationStr.trim().isNotEmpty) ...[
            SizedBox(height: 14.h),
            Divider(
              height: 1,
              thickness: 0.8,
              color: Colors.grey.shade200,
            ),
          ],
          if (user.locationSharing == false) ...[
            SizedBox(height: 14.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_off_outlined,
                  color: _lightPurple,
                  size: 20.sp,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    appL10n.chatList_locationHidden,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ] else if (locationStr.trim().isNotEmpty) ...[
            SizedBox(height: 14.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: _lightPurple,
                  size: 20.sp,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    locationStr.trim().replaceAll(RegExp(r',$'), ''),
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ] else if (phone.isEmpty && user.locationSharing != false) ...[
            SizedBox(height: 14.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: _lightPurple,
                  size: 19.sp,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    'No contact info available',
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          // SizedBox(height: 14.h),
          // Divider(
          //   height: 1,
          //   thickness: 0.8,
          //   color: Colors.grey.shade200,
          // ),
          // SizedBox(height: 12.h),
          // Row(
          //   crossAxisAlignment: CrossAxisAlignment.start,
          //   children: [
          //     Icon(
          //       Icons.info_outline_rounded,
          //       color: _lightPurple,
          //       size: 18.sp,
          //     ),
          //     // SizedBox(width: 10.w),
          //     // Expanded(
          //     //   child: Text(
          //     //     "Available for team communication.",
          //     //     style: TextStyle(
          //     //       fontSize: 13.sp,
          //     //       color: _purple.withOpacity(0.8),
          //     //       fontWeight: FontWeight.w500,
          //     //       height: 1.4,
          //     //     ),
          //     //   ),
          //     // ),
          //   ],
          // ),
        ],
      ),
    );
  }

  // Widget _buildEncryptionCard() {
  //   return _buildSingleTileCard(
  //     icon: Icons.lock_rounded,
  //     iconBgColor: const Color(0xFFF3F1FB),
  //     iconColor: _lightPurple,
  //     title: "Encryption",
  //     subtitle: "Messages and calls are end-to-end encrypted.",
  //     onTap: () => Utils().fluttertoast("Coming soon"),
  //   );
  // }

  Widget _buildChatLanguageCard(UserDetails user) {
    final chatKey = DisappearingMessagesService.privateChatKey(
      user.userId ?? widget.userData?.userId,
    );
    ChatTranslationService.instance.loadSelectedLanguage();

    return Obx(() {
      final code = ChatTranslationService.instance.languageForChat(chatKey);
      final opt = ChatTranslationService.languageOptionFor(code);
      final subtitle = code == 'en'
          ? '${opt.englishName} (Default → Hindi)'
          : '${opt.englishName} · ${opt.nativeName}';
      return _buildSingleTileCard(
        icon: Icons.translate_rounded,
        iconBgColor: const Color(0xFFF3F1FB),
        iconColor: _lightPurple,
        title: 'Chat Translation Language',
        subtitle: subtitle,
        onTap: () => ChatTranslationLanguageSheet.show(
          context,
          chatKey: chatKey,
        ),
      );
    });
  }

  Widget _buildDisappearingMessagesCard(UserDetails user) {
    final chatKey = DisappearingMessagesService.privateChatKey(
      user.userId ?? widget.userData?.userId,
    );
    DisappearingMessagesService.instance.ensureLoaded();

    return Obx(() {
      final secs = DisappearingMessagesService.instance.durationFor(chatKey);
      final label = DisappearingMessagesService.labelFor(secs);
      return _buildSingleTileCard(
        icon: Icons.av_timer_rounded,
        iconBgColor: const Color(0xFFF3F1FB),
        iconColor: _lightPurple,
        title: 'Disappearing messages',
        subtitle: label,
        onTap: () => DisappearingMessagesSheet.show(
          context,
          chatKey: chatKey,
          chatTitle: user.name ?? widget.userData?.name?.toString(),
        ),
      );
    });
  }

  Widget _buildCommonGroupsCard(CommonGroupsData? commonGroups) {
    final groups = commonGroups?.groups ?? const <CommonGroupItem>[];
    final count = commonGroups?.count ?? groups.length;
    final headerText = count == 0
        ? 'No groups in common'
        : '$count ${count == 1 ? 'group' : 'groups'} in common';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, groups.isEmpty ? 14.h : 8.h),
            child: Row(
              children: [
                Container(
                  width: 34.w,
                  height: 34.w,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F1FB),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.groups_rounded,
                    color: _lightPurple,
                    size: 18.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    headerText,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (groups.isNotEmpty)
            ...groups.asMap().entries.map((entry) {
              final idx = entry.key;
              final g = entry.value;
              final imgPath = (g.groupProfile ?? '').trim();
              final hasImg = imgPath.isNotEmpty &&
                  !imgPath.endsWith('default-profile.png');
              final fullUrl = imgPath.startsWith('http')
                  ? imgPath
                  : '${ConstRes.aImageBaseUrl}$imgPath';

              return Column(
                children: [
                  Divider(height: 1, indent: 62.w, color: Colors.grey.shade100),
                  InkWell(
                    borderRadius: idx == groups.length - 1
                        ? BorderRadius.vertical(bottom: Radius.circular(16.r))
                        : BorderRadius.zero,
                    onTap: () {
                      final gid = g.groupId;
                      if (gid == null || gid <= 0) return;
                      ChatNavigation.openGroupChat({
                        'groupId': gid,
                        'groupName': g.groupName ?? '',
                        'groupProfile': g.groupProfile ?? '',
                        'memberCount': g.totalMembers ?? 0,
                      });
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20.r,
                            backgroundColor: const Color(0xFFF3F1FB),
                            backgroundImage:
                                hasImg ? NetworkImage(fullUrl) : null,
                            child: hasImg
                                ? null
                                : Icon(
                                    Icons.group_rounded,
                                    color: _lightPurple,
                                    size: 20.sp,
                                  ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.groupName ?? 'Group',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E1A2E),
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  '${g.totalMembers ?? 0} members',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.grey.shade400,
                            size: 20.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _buildClearChatCard() {
    return _buildSingleTileCard(
      icon: Icons.delete_outline_rounded,
      iconBgColor: const Color(0xFFFFF0F0),
      iconColor: Colors.redAccent,
      title: appL10n.chatList_clearChat,
      titleColor: Colors.redAccent,
      arrowColor: Colors.redAccent,
      onTap: () {
        CommonDialog.ConfirmationDialog(
          title: appL10n.chatList_clearChat,
          content: appL10n.chatList_clearChatConfirm,
          confirm: appL10n.chatList_clear,
          onConfirm: () {
            Get.back();
            // An empty id ("" before the socket joined) used to pass the
            // null check and clear nothing; fall back to the profile's id.
            final fromChat = _chatController?.privateChatId.value ?? "";
            final chatId = fromChat.isNotEmpty
                ? fromChat
                : (widget.chatId ?? widget.userData?.chatId)?.toString();

            if (chatId == null || chatId.isEmpty || chatId == "null") {
              Utils().fluttertoast(appL10n.chatList_clearChatFailed);
              return;
            }

            if (_chatController != null &&
                _chatController!.privateChatId.value == chatId) {
              // Lets the open chat accept the server's clear event.
              _chatController!.clearPrivateChat();
            } else {
              SocketMessageService.instance.clearPrivateChat(chatId: chatId);
            }

            _chatController?.messageData.clear();
            _chatController?.pinnedMessage.value = null;
            _chatController?.showPinnedBanner.value = false;
            _chatController?.updateMessageStream();
            // Media / Links / Docs used to keep the cleared files.
            _apiController.clearMediaLocally();
            final cId = int.tryParse(chatId);
            if (cId != null) {
              Future.delayed(const Duration(milliseconds: 1500), () {
                if (mounted) {
                  _apiController.fetchProfileDetails(cId, silent: true);
                }
              });
            }
            Utils().fluttertoast(appL10n.chatList_chatCleared);
          },
        );
      },
    );
  }

  Widget _buildBlockCard(
      UserDetails user, BlockStatus? blockStatus, bool isLoading) {
    if (isLoading) {
      return _buildSingleTileCard(
        icon: Icons.block_rounded,
        iconBgColor: const Color(0xFFFFF0F0),
        iconColor: Colors.redAccent,
        title: "Block User Name",
        titleColor: Colors.redAccent,
        arrowColor: Colors.redAccent,
        onTap: () {},
      );
    }

    final int? targetUserId =
        user.userId ?? widget.userData?.userId ?? widget.userData?.id;
    if (targetUserId != null && targetUserId.toString() == _myId) {
      return const SizedBox.shrink();
    }

    if (SupportService.instance.isSupportUser(
      userId: user.userId ?? widget.userData?.userId,
      mobileNo: user.mobileNo ?? user.phone ?? widget.userData?.mobileNo,
    )) {
      return const SizedBox.shrink();
    }

    return Obx(() {
      final blocked = _isUserBlocked;
      final displayName = user.name ??
          widget.userData?.name ??
          appL10n.chatList_userFallback;

      return _buildSingleTileCard(
        icon: blocked ? Icons.lock_open_rounded : Icons.block_rounded,
        iconBgColor:
            blocked ? const Color(0xFFF3F1FB) : const Color(0xFFFFF0F0),
        iconColor: blocked ? _lightPurple : Colors.redAccent,
        title: blocked
            ? appL10n.chatList_unblockName(displayName)
            : appL10n.chatList_blockName(displayName),
        titleColor: blocked ? _lightPurple : Colors.redAccent,
        arrowColor: blocked ? _lightPurple : Colors.redAccent,
        onTap: blocked
            ? () {
                CommonDialog.ConfirmationDialog(
                  title: appL10n.chatList_unblockUser,
                  content: appL10n.chatList_unblockUserConfirm,
                  confirm: appL10n.chatList_unblock,
                  onConfirm: () {
                    Get.back();
                    _handleUnblockUser(targetUserId);
                  },
                );
              }
            : () {
                CommonDialog.ConfirmationDialog(
                  title: appL10n.chatList_blockUser,
                  content: appL10n.chatList_blockUserConfirm,
                  confirm: appL10n.chatList_block,
                  onConfirm: () {
                    Get.back();
                    _handleBlockUser(targetUserId);
                  },
                );
              },
      );
    });
  }

  Future<void> _handleBlockUser(int? userId) async {
    if (userId == null) {
      Utils().fluttertoast(appL10n.chatList_userNotFound);
      return;
    }

    String? message;
    final controller = _chatController;
    if (controller != null) {
      message = await controller.blockUser(userId);
      _apiController.isBlocked.value = true;
    } else {
      message = await _apiController.blockUser(userId);
    }

    if (message != null) {
      _apiController.isBlocked.value = true;
      if (_chatController != null) {
        _chatController!.isBlocked.value = true;
      }
      if (Get.isRegistered<ChatListController>()) {
        try {
          final c = Get.find<ChatListController>();
          for (final list in [c.privateChats, c.archivedChats]) {
            for (var item in list) {
              if (item.isGroup != true &&
                  item.userId?.toString() == userId.toString()) {
                item.isBlocked = true;
                item.blockedByMe = true;
              }
            }
            list.refresh();
          }
        } catch (_) {}
      }
      Utils().fluttertoast(message);
    } else {
      Utils().fluttertoast(appL10n.chatList_blockFailed);
    }
  }

  Future<void> _handleUnblockUser(int? userId) async {
    if (userId == null) {
      Utils().fluttertoast(appL10n.chatList_userNotFound);
      return;
    }

    String? message;
    final controller = _chatController;
    if (controller != null) {
      message = await controller.unblockUser(userId);
      _apiController.isBlocked.value = false;
    } else {
      message = await _apiController.unblockUser(userId);
    }

    if (message != null) {
      _apiController.isBlocked.value = false;
      if (_chatController != null) {
        _chatController!.isBlocked.value = false;
      }
      if (Get.isRegistered<ChatListController>()) {
        try {
          final c = Get.find<ChatListController>();
          for (final list in [c.privateChats, c.archivedChats]) {
            for (var item in list) {
              if (item.isGroup != true &&
                  item.userId?.toString() == userId.toString()) {
                item.isBlocked = false;
                item.blockedByMe = false;
              }
            }
            list.refresh();
          }
        } catch (_) {}
      }
      Utils().fluttertoast(message);
    } else {
      Utils().fluttertoast(appL10n.chatList_unblockFailed);
    }
  }

  Widget _buildSingleTileCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    String? subtitle,
    Color? titleColor,
    Color? arrowColor,
    VoidCallback? onTap,
  }) {
    return _whiteCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          child: Row(
            children: [
              Container(
                height: 36.w,
                width: 36.w,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 18.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                        color: titleColor ?? _purple,
                      ),
                    ),
                    if (subtitle != null) ...[
                      SizedBox(height: 1.h),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: arrowColor ?? _lightPurple,
                size: 20.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _whiteCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding:
          padding ?? EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }
}

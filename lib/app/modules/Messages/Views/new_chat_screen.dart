import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';
import 'package:fgtracker/app/modules/Messages/Controller/newChat_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:developer';
import '../../../Model/MemberDataRes.dart';
import '../../../routes/app_pages.dart';
import 'UserProfileScreen.dart';
import '../../../Core/constant/pref_res.dart';
import '../../../Core/util/profile_navigation.dart';
import '../../../Core/values/Utils.dart';
import '../../../Core/values/global.dart';
import '../../../Data/Services/call_service.dart';
import '../../call/Controller/call_link_handler.dart';
import '../../call/Controller/contact_controller.dart';
import '../../call/Views/call_contacts_page.dart';
import '../../call/widget/call_widget.dart';
import '../../call/widget/group_call_parity_sheets.dart';
import '../widgets/chat_history_widgets.dart' show ChatRefreshFailedBar;
import '../widgets/new_group_from_contacts_sheet.dart';

class NewChatScreen extends StatefulWidget {
  final bool fromQuickAction;

  const NewChatScreen({super.key, this.fromQuickAction = false});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  final RxBool _isSearchCollapsed = false.obs;
  final RxBool _showSearchInAppBar = false.obs;

  final RxBool _permissionChecked = false.obs;
  final RxBool _permissionGranted = false.obs;
  bool _waitingForSettings = false;

  final RxBool _firstLoadDone = false.obs;
  bool _sawLoading = false;
  Worker? _loadingWorker;
  Timer? _fallbackTimer;

  late final NewChatController controller;

  static final Map<String, String> _initialsCache = {};

  bool get _isBusy =>
      controller.contactLoading.value || controller.isResolving.value;

  bool get _isGated => !_permissionGranted.value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    controller = Get.put(NewChatController(autoLoad: false));

    // Fast initial frame: if session contacts or permission are already known,
    // immediately mark permission and first load ready to eliminate opening lag!
    final bool hasCached = (NewChatController.cachedMatched != null &&
            NewChatController.cachedMatched!.isNotEmpty) ||
        controller.matchedUsers.isNotEmpty;
    final bool contactPermKnown =
        ContactController.instance.isContactPermissionGranted.value;

    if (contactPermKnown || hasCached) {
      _permissionChecked.value = true;
      _permissionGranted.value = true;
      _firstLoadDone.value = true;
    }

    _setupFirstLoadTracking();

    _scrollController.addListener(() {
      if (_scrollController.offset > 40 && !_isSearchCollapsed.value) {
        _isSearchCollapsed.value = true;
      } else if (_scrollController.offset <= 40 && _isSearchCollapsed.value) {
        _isSearchCollapsed.value = false;
        _showSearchInAppBar.value = false;
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initPermission();
    });
  }

  void _setupFirstLoadTracking() {
    if (controller.matchedUsers.isNotEmpty ||
        controller.otherUsers.isNotEmpty ||
        (NewChatController.cachedMatched != null &&
            NewChatController.cachedMatched!.isNotEmpty)) {
      _firstLoadDone.value = true;
    }

    if (_isBusy) _sawLoading = true;

    _loadingWorker = everAll(
      [controller.contactLoading, controller.isResolving],
      (_) {
        if (_isBusy) {
          _sawLoading = true;
        } else if (_sawLoading) {
          _firstLoadDone.value = true;
        }
      },
    );

    _fallbackTimer = Timer(const Duration(seconds: 6), () {
      if (!_firstLoadDone.value && !_isBusy && !_isGated) {
        _firstLoadDone.value = true;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;

    if (_waitingForSettings || !_permissionGranted.value) {
      _waitingForSettings = false;
      _recheckPermission();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _loadingWorker?.dispose();
    _fallbackTimer?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initPermission() async {
    try {
      PermissionStatus status = await Permission.contacts.status.timeout(
        const Duration(seconds: 2),
        onTimeout: () => PermissionStatus.denied,
      );
      if (status.isGranted || status.isLimited) {
        _applyGranted();
        return;
      }

      if (!status.isPermanentlyDenied && !status.isRestricted) {
        status = await Permission.contacts.request().timeout(
              const Duration(seconds: 30),
              onTimeout: () => PermissionStatus.denied,
            );
        if (status.isGranted || status.isLimited) {
          _applyGranted();
          return;
        }
      }
    } catch (e) {
      log("PERMISSION INIT ERROR => $e");
    }
    _permissionChecked.value = true;
  }

  void _applyGranted() {
    final bool wasGranted = _permissionGranted.value;
    _permissionGranted.value = true;
    _permissionChecked.value = true;
    ContactController.instance.isContactPermissionGranted.value = true;
    if (!wasGranted || controller.matchedUsers.isEmpty) {
      controller.getRegisteredContacts().whenComplete(() {
        if (mounted) _firstLoadDone.value = true;
      });
    }
  }

  Future<void> _onAllowAccessTap() async {
    PermissionStatus status = await Permission.contacts.status.timeout(
      const Duration(seconds: 2),
      onTimeout: () => PermissionStatus.denied,
    );
    if (status.isGranted || status.isLimited) {
      _applyGranted();
      return;
    }
    if (status.isDenied &&
        !status.isPermanentlyDenied &&
        !status.isRestricted) {
      status = await Permission.contacts.request().timeout(
            const Duration(seconds: 30),
            onTimeout: () => PermissionStatus.denied,
          );
      if (status.isGranted || status.isLimited) {
        _applyGranted();
        return;
      }
    }
    _waitingForSettings = true;
    await openAppSettings();
  }

  Future<void> _recheckPermission() async {
    final PermissionStatus status = await Permission.contacts.status;
    if (status.isGranted || status.isLimited) {
      _applyGranted();
    }
  }

  Future<void> _onRefresh() async {
    await controller.getRegisteredContacts(forceRefresh: true);
  }

  String _getInitials(String name) {
    return _initialsCache.putIfAbsent(name, () {
      final trimmed = name.trim();
      if (trimmed.isEmpty) return "?";
      final parts = trimmed.split(RegExp(r'\s+'));
      String first(String s) => String.fromCharCodes(s.runes.take(1));
      if (parts.length > 1) {
        return (first(parts[0]) + first(parts[1])).toUpperCase();
      }
      return first(parts[0]).toUpperCase();
    });
  }

  Color _getAvatarColor(String name) {
    final colors = [
      const Color(0xFF6B4DFF),
      const Color(0xFF1ECB9F),
      const Color(0xFFFF9F43),
      const Color(0xFF00A2FF),
      const Color(0xFFFF5252),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            Obx(() {
              if (_isGated) return const SizedBox.shrink();

              final hasData = controller.matchedUsers.isNotEmpty ||
                  controller.otherUsers.isNotEmpty;

              if (!hasData && controller.searchQuery.value.isEmpty) {
                return const SizedBox.shrink();
              }

              return AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: (_isSearchCollapsed.value && !_showSearchInAppBar.value)
                    ? const SizedBox(width: double.infinity)
                    : _buildSearchBar(),
              );
            }),
            // Saved contacts stay when the refresh fails (doc 07).
            Obx(() => controller.refreshFailed.value
                ? Padding(
                    padding: EdgeInsets.symmetric(vertical: 6.h),
                    child: ChatRefreshFailedBar(
                      visible: true,
                      onRetry: () =>
                          controller.getRegisteredContacts(forceRefresh: true),
                    ),
                  )
                : const SizedBox.shrink()),
            Expanded(
              child: Obx(() {
                if (_isGated) {
                  if (!_permissionChecked.value) return _buildSkeletonList();
                  return _buildPermissionView();
                }

                if (controller.responseError.value.isNotEmpty) {
                  return LostinternetConnection(
                    retry: () => controller.getRegisteredContacts(),
                    messgae: controller.responseError.value,
                  );
                }

                final direct = controller.filteredMatchedUsers;
                final invite = controller.filteredOtherUsers;
                final bool hasList = direct.isNotEmpty || invite.isNotEmpty;

                if (!hasList && (_isBusy || !_firstLoadDone.value)) {
                  return _buildSkeletonList();
                }

                if (!hasList) {
                  return _buildEmptyView();
                }

                return RefreshIndicator(
                  color: const Color(0xFF6C5DD3),
                  onRefresh: _onRefresh,
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    cacheExtent: 500,
                    slivers: [
                      SliverToBoxAdapter(child: SizedBox(height: 12.h)),
                      if (!widget.fromQuickAction)
                        SliverToBoxAdapter(child: _buildQuickActionsBar()),
                      if (direct.isNotEmpty) ...[
                        if (!widget.fromQuickAction)
                          SliverToBoxAdapter(
                            child: _buildSectionTitle(
                                context.l10n.chatList_newChatSectionContacts),
                          ),
                        _buildContactsSliver(direct, isInvite: false),
                        SliverToBoxAdapter(child: SizedBox(height: 16.h)),
                      ],
                      if (invite.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: _buildSectionTitle(
                              context.l10n.chatList_newChatSectionInvite),
                        ),
                        _buildContactsSliver(invite, isInvite: true),
                      ],
                      SliverToBoxAdapter(child: SizedBox(height: 40.h)),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsBar() {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? cs.surfaceContainerHighest : Colors.white;
    const accent = Color(0xFF5045B9);

    Widget actionTile({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14.r),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 4.w),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: accent.withValues(alpha: isDark ? 0.25 : 0.12),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18.sp, color: accent),
                ),
                SizedBox(height: 6.h),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontFamily: FontFamily.interSemiBold,
                    color: cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          actionTile(
            icon: Icons.group_add_rounded,
            label: 'New Group',
            onTap: () => showNewGroupFromContactsSheet(context),
          ),
          SizedBox(width: 8.w),
          actionTile(
            icon: Icons.call_rounded,
            label: 'New Call',
            onTap: () => Get.to(() => const CallContactsPage()),
          ),
          SizedBox(width: 8.w),
          actionTile(
            icon: Icons.event_available_rounded,
            label: 'Schedule',
            onTap: () => showScheduleCallSheet(context),
          ),
          SizedBox(width: 8.w),
          actionTile(
            icon: Icons.link_rounded,
            label: 'Call Link',
            onTap: () => CallLinkHandler.createAndPresentSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return RefreshIndicator(
      color: const Color(0xFF6C5DD3),
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: 120.h),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DataEmpty_AssetsIcon(assetspath: Assets.images.notFount.path),
              SizedBox(height: 12.h),
              reausabletext(
                controller.searchQuery.value.isEmpty
                    ? context.l10n.chatList_noTrackerContacts
                    : context.l10n.chatList_noResultsForQuery(controller.searchQuery.value),
                fontsize: 13.sp,
                color: Colors.grey,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionView() {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84.w,
              height: 84.w,
              decoration: const BoxDecoration(
                color: Color(0xFFEDE9FE),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.contacts_rounded,
                size: 40.sp,
                color: const Color(0xFF6C5DD3),
              ),
            ),
            SizedBox(height: 20.h),
            reausabletext(
              context.l10n.chatList_allowContactsTitle,
              fontsize: 17.sp,
              fontfamily: FontFamily.interBold,
              color: Colors.black87,
              align: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            reausabletext(
              context.l10n.chatList_allowContactsBody,
              fontsize: 12.sp,
              color: Colors.grey.shade600,
              align: TextAlign.center,
            ),
            SizedBox(height: 20.h),
            _buildPermissionSteps(),
            SizedBox(height: 22.h),
            GestureDetector(
              onTap: _onAllowAccessTap,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5DD3),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Center(
                  child: reausabletext(
                    context.l10n.chatList_allowAccess,
                    fontsize: 14.sp,
                    fontfamily: FontFamily.interSemiBold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionSteps() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          reausabletext(
            context.l10n.chatList_howToAllow,
            fontsize: 12.sp,
            fontfamily: FontFamily.interBold,
            color: Colors.black87,
          ),
          SizedBox(height: 10.h),
          _stepRow(1, context.l10n.chatList_howToAllowStep1),
          _stepRow(2, context.l10n.chatList_howToAllowStep2),
          _stepRow(3, context.l10n.chatList_howToAllowStep3),
          _stepRow(4, context.l10n.chatList_howToAllowStep4,
              isLast: true),
        ],
      ),
    );
  }

  Widget _stepRow(int number, String text, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 22.w,
            height: 22.w,
            decoration: const BoxDecoration(
              color: Color(0xFFEDE9FE),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: reausabletext(
                "$number",
                fontsize: 11.sp,
                fontfamily: FontFamily.interBold,
                color: const Color(0xFF6C5DD3),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: reausabletext(
              text,
              fontsize: 12.sp,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactsSliver(List<UserListData> items,
      {required bool isInvite}) {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      sliver: DecoratedSliver(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        sliver: SliverPadding(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          sliver: SliverList.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => Divider(
              height: 1,
              indent: 16.w,
              endIndent: 16.w,
              color: Colors.grey.withValues(alpha: 0.12),
            ),
            itemBuilder: (context, index) {
              return _buildContactRow(items[index], isInvite: isInvite);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContactRow(UserListData user, {required bool isInvite}) {
    final String? avatar = user.profileImage;
    final bool hasAvatar = avatar != null && avatar.isNotEmpty;
    final String imageUrl = hasAvatar ? (ConstRes.aImageBaseUrl + avatar) : '';
    final String displayName = ContactNameResolver.instance.resolve(
      phone: user.mobileNo,
      dbName: user.name,
      fallback: context.l10n.chatList_unknownUser,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      child: Row(
        children: [
          // ⚡ RepaintBoundary — avatar alag paint hoga, scroll smooth
          // Avatar tap → WhatsApp style photo popup
          GestureDetector(
            onTap: () => _showPhotoPopup(user, isInvite: isInvite),
            child: RepaintBoundary(
            child: CircleAvatar(
              radius: 25.r,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: hasAvatar
                  ? CachedNetworkImageProvider(imageUrl)
                  : null,
              child: !hasAvatar
                  ? DefaultProfileAvatar(
                      size: 50.r,
                      iconSize: 25.sp,
                    )
                  : null,
            ),
          ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            // Name tap → contact profile screen (app users only)
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: isInvite ? null : () => _openUserProfile(user),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                reausabletext(
                  displayName,
                  fontsize: 14.sp,
                  fontfamily: FontFamily.interSemiBold,
                ),
                SizedBox(height: 2.h),
                reausabletext(
                  user.mobileNo ?? '',
                  fontsize: 11.sp,
                  fontweight: FontWeight(500),
                  color: Colors.grey.shade600,
                ),
              ],
            ),
            ),
          ),
          if (isInvite)
            GestureDetector(
              onTap: () => _handleOnAction(user, isInvite: true),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F0FF),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: reausabletext(
                  context.l10n.chatList_invite,
                  fontsize: 12.sp,
                  color: const Color(0xFF6B4DFF),
                  fontfamily: FontFamily.interSemiBold,
                ),
              ),
            )
          else
            GestureDetector(
              onTap: () => _handleOnAction(user, isInvite: false),
              child: Container(
                padding: EdgeInsets.all(10.w),
                decoration: const BoxDecoration(
                  color: Color(0xFFF3F0FF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chat_bubble_outline,
                  size: 18.sp,
                  color: const Color(0xFF6B4DFF),
                ),
              ),
            ),
        ],
      ),
    );
  }

  MemberData _toMemberData(UserListData user) {
    final int? chatId =
        user.privateChatId ?? user.chatId ?? user.conversationId;
    return MemberData(
      userId: user.userId,
      name: user.name,
      profileImage: user.profileImage,
      chatId: chatId,
      groupId: 0,
    );
  }

  void _openUserProfile(UserListData user) {
    final MemberData memberData = _toMemberData(user);
    Get.to(() => UserProfileScreen(
          userData: memberData,
          chatId: memberData.chatId,
        ));
  }

  /// WhatsApp style: name on top, big photo, actions at the bottom
  void _showPhotoPopup(UserListData user, {required bool isInvite}) {
    final String? avatar = user.profileImage;
    final bool hasAvatar = avatar != null && avatar.isNotEmpty;
    final String imageUrl = hasAvatar ? (ConstRes.aImageBaseUrl + avatar) : '';
    final String displayName = ContactNameResolver.instance.resolve(
      phone: user.mobileNo,
      dbName: user.name,
      fallback: context.l10n.chatList_unknownUser,
    );
    // Responsive square photo: 72% of screen width, max 320
    final double screenW = MediaQuery.of(context).size.width;
    final double size = (screenW * 0.72).clamp(220.0, 320.0);

    Get.dialog(
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      Center(
        child: Container(
          width: size,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  children: [
                    GestureDetector(
                      // Tap photo → full screen (WhatsApp style)
                      onTap: hasAvatar
                          ? () {
                              Get.back();
                              showFullScreenPhoto(
                                  name: displayName, imageUrl: imageUrl);
                            }
                          : null,
                      child: SizedBox(
                      width: size,
                      height: size,
                      child: hasAvatar
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) =>
                                  progress == null
                                      ? child
                                      : Container(
                                          color: Colors.grey.shade200,
                                          alignment: Alignment.center,
                                          child: const CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Color(0xFF6B4DFF),
                                          ),
                                        ),
                              errorBuilder: (context, error, stackTrace) =>
                                  _popupInitials(displayName),
                            )
                          : _popupInitials(displayName),
                    ),
                    ),
                    // Name strip on top of the photo
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 18.h),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.55),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontFamily: FontFamily.interSemiBold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color(0xFFEFEBFD), width: 1),
                    ),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: isInvite
                        ? [
                            _popupAction(Icons.person_add_alt_1_rounded, () {
                              Get.back();
                              _handleOnAction(user, isInvite: true);
                            }),
                          ]
                        : [
                            _popupAction(Icons.chat_bubble_outline, () {
                              Get.back();
                              _handleOnAction(user, isInvite: false);
                            }),
                            _popupAction(Icons.call_outlined, () {
                              Get.back();
                              _startCall(user, isVideo: false);
                            }),
                            _popupAction(Icons.videocam_outlined, () {
                              Get.back();
                              _startCall(user, isVideo: true);
                            }),
                            _popupAction(Icons.info_outline_rounded, () {
                              Get.back();
                              _openUserProfile(user);
                            }),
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

  // Same call flow as contact profile (validation + CallService)
  void _startCall(UserListData user, {required bool isVideo}) {
    final String remoteId = user.userId?.toString() ?? '';
    if (!CallValidation.validateCall(
      destinationPhone: user.mobileNo ?? '',
      destinationUserId: remoteId,
    )) {
      return;
    }
    if (remoteId.isEmpty) {
      Utils().fluttertoast(appL10n.chatList_unableToCallContact);
      return;
    }
    CallService().startOutGoingCall(
      context,
      callerId: Global.storageServices.get(PrefConst.userId).toString(),
      remoteUserId: remoteId,
      is_video: isVideo,
      callerName: user.name ?? appL10n.chatList_userFallback,
      callerProfile: user.profileImage,
    );
  }

  Widget _popupInitials(String displayName) {
    return DefaultProfileAvatar(
      iconSize: 90.sp,
      isCircle: false,
    );
  }

  Widget _popupAction(IconData icon, VoidCallback onTap) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: 22.sp, color: const Color(0xFF6B4DFF)),
    );
  }

  String _buildInviteMessage(UserListData user) {
    const String playStoreLink =
        "https://play.google.com/store/apps/details?id=com.fg.fgtracker&hl=en";
    const String appStoreLink = "https://apps.apple.com/app/id6470000000";

    return appL10n.chatList_inviteMessage(
        user.name ?? '', playStoreLink, appStoreLink);
  }

  String _normalizedNumber(String? raw) {
    final String digits = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 10) return '91$digits';
    if (digits.length == 11 && digits.startsWith('0')) {
      return '91${digits.substring(1)}';
    }
    return digits;
  }

  Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      log("INVITE launch failed: $uri => $e");
      return false;
    }
  }

  Future<void> _inviteViaWhatsApp(UserListData user) async {
    final String number = _normalizedNumber(user.mobileNo);
    final String encoded = Uri.encodeComponent(_buildInviteMessage(user));
    log("INVITE WHATSAPP NUMBER => $number");

    if (number.isNotEmpty) {
      if (await _tryLaunch(
          Uri.parse('whatsapp://send?phone=$number&text=$encoded'))) {
        return;
      }
      if (await _tryLaunch(Uri.parse('https://wa.me/$number?text=$encoded'))) {
        return;
      }
    }
    Get.snackbar(appL10n.common_error, appL10n.chatList_whatsappOpenFailed);
  }

  Future<void> _inviteViaTelegram(UserListData user) async {
    final String number = _normalizedNumber(user.mobileNo);
    log("INVITE TELEGRAM NUMBER => $number");

    if (number.isNotEmpty) {
      if (await _tryLaunch(Uri.parse('tg://resolve?phone=$number'))) {
        return;
      }
      if (await _tryLaunch(Uri.parse('https://t.me/+$number'))) {
        return;
      }
    }
    Get.snackbar(appL10n.common_error, appL10n.chatList_telegramOpenFailed);
  }

  Future<void> _inviteViaSms(UserListData user) async {
    final String number = _normalizedNumber(user.mobileNo);
    final String encoded = Uri.encodeComponent(_buildInviteMessage(user));
    log("INVITE SMS NUMBER => $number");

    if (number.isNotEmpty &&
        await _tryLaunch(Uri.parse('sms:+$number?body=$encoded'))) {
      return;
    }
    Get.snackbar(appL10n.common_error, appL10n.chatList_smsOpenFailed);
  }

  Future<void> _inviteViaShareSheet(UserListData user) async {
    try {
      await Share.share(_buildInviteMessage(user));
    } catch (e) {
      Get.snackbar(appL10n.common_error, appL10n.chatList_shareMenuFailed(e.toString()));
    }
  }

  void _showInviteOptions(UserListData user) {
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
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
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              reausabletext(
                context.l10n.chatList_inviteName(user.name ?? ''),
                fontsize: 16.sp,
                fontfamily: FontFamily.interBold,
                color: Colors.black87,
              ),
              SizedBox(height: 4.h),
              reausabletext(
                context.l10n.chatList_inviteChooseHow,
                fontsize: 11.sp,
                color: Colors.grey.shade600,
              ),
              SizedBox(height: 10.h),
              _inviteOption(
                icon: Icons.chat_rounded,
                color: const Color(0xFF25D366),
                title: "WhatsApp",
                onTap: () {
                  Get.back();
                  _inviteViaWhatsApp(user);
                },
              ),
              _inviteOption(
                icon: Icons.send_rounded,
                color: const Color(0xFF229ED9),
                title: "Telegram",
                onTap: () {
                  Get.back();
                  _inviteViaTelegram(user);
                },
              ),
              _inviteOption(
                icon: Icons.sms_rounded,
                color: const Color(0xFF6C5DD3),
                title: context.l10n.chatList_inviteViaMessage,
                onTap: () {
                  Get.back();
                  _inviteViaSms(user);
                },
              ),
              _inviteOption(
                icon: Icons.share_rounded,
                color: const Color(0xFF5A2BE0),
                title: context.l10n.chatList_inviteMoreApps,
                onTap: () {
                  Get.back();
                  _inviteViaShareSheet(user);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inviteOption({
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Row(
          children: [
            Container(
              width: 42.w,
              height: 42.w,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22.sp),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: reausabletext(
                title,
                fontsize: 14.sp,
                fontfamily: FontFamily.interSemiBold,
                color: Colors.black87,
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 22.sp, color: Colors.grey.shade500),
          ],
        ),
      ),
    );
  }

  void _handleOnAction(UserListData user, {required bool isInvite}) async {
    if (isInvite) {
      _showInviteOptions(user);
    } else {
      final int? chatId =
          user.privateChatId ?? user.chatId ?? user.conversationId;

      final memberData = MemberData(
        userId: user.userId,
        name: user.name,
        profileImage: user.profileImage,
        chatId: chatId,
        groupId: 0,
      );
      log("NEW CHAT USER ID => ${user.userId}");
      log("NEW CHAT chatId => ${user.chatId}");
      log("NEW CHAT privateChatId => ${user.privateChatId}");
      log("NEW CHAT conversationId => ${user.conversationId}");
      log("NEW CHAT FINAL chatId => $chatId");
      Get.toNamed(
        Routes.chatScreen,
        arguments: {
          "type": "chatScreen",
          "chatType": "private",
          "userData": memberData,
          "chatId": chatId?.toString(),
        },
      );
    }
  }

  PreferredSizeWidget _buildAppBar() {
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
                  widget.fromQuickAction ? context.l10n.chatList_allContacts : context.l10n.chatList_newChat,
                  fontsize: 18.sp,
                  fontfamily: FontFamily.interBold,
                  color: Colors.black87,
                ),
                reausabletext(
                  context.l10n.chatList_startConversation,
                  fontsize: 11.sp,
                  fontweight: FontWeight(450),
                  color: Colors.grey.shade600,
                ),
              ],
            ),
          ),
          Obx(() {
            if (!_isSearchCollapsed.value || _isGated) {
              return const SizedBox.shrink();
            }
            return GestureDetector(
              onTap: () {
                _showSearchInAppBar.value = true;
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                );
              },
              child: Container(
                margin: EdgeInsets.only(right: 4.w),
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.search,
                  size: 20.sp,
                  color: const Color(0xFF6B4DFF),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.only(left: 18.w, right: 19.w, top: 10.h),
      child: Container(
        height: 46.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search, size: 25.sp, color: Colors.grey),
            SizedBox(width: 12.w),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (val) => controller.filterContacts(val),
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: FontFamily.interMedium,
                  color: Colors.black87,
                ),
                decoration: InputDecoration(
                  hintText: context.l10n.chatList_searchByNameOrNumber,
                  hintStyle: TextStyle(
                    fontSize: 11.sp,
                    color: Colors.grey.shade600,
                    fontFamily: FontFamily.interRegular,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            Obx(() {
              if (controller.searchQuery.value.isEmpty) {
                return const SizedBox.shrink();
              }
              return GestureDetector(
                onTap: () {
                  _searchController.clear();
                  controller.filterContacts('');
                  FocusScope.of(context).unfocus();
                },
                child: Icon(Icons.close, size: 18.sp, color: Colors.grey),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: reausabletext(
        title,
        fontsize: 13.sp,
        fontfamily: FontFamily.interBold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildSkeletonList() {
    return Skeletonizer(
      enabled: true,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        itemCount: 6,
        itemBuilder: (context, index) {
          return Padding(
            padding: EdgeInsets.only(bottom: 14.h),
            child: Row(
              children: [
                CircleAvatar(
                    radius: 25.r, backgroundColor: Colors.grey.shade200),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(width: 120.w, height: 14.h, color: Colors.grey),
                      SizedBox(height: 6.h),
                      Container(width: 80.w, height: 11.h, color: Colors.grey),
                    ],
                  ),
                ),
                Container(
                  width: 60.w,
                  height: 28.h,
                  decoration: BoxDecoration(
                    color: Colors.grey,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

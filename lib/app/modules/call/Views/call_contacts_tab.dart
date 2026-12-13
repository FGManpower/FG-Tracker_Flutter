import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/global_widget/invite_helper.dart';
import 'package:fgtracker/app/modules/call/Controller/call_controller.dart';
import 'package:fgtracker/app/modules/call/Controller/call_link_handler.dart';
import 'package:fgtracker/app/modules/call/Controller/call_privacy_helper.dart';
import 'package:fgtracker/app/modules/call/Controller/contact_controller.dart';
import 'package:fgtracker/app/modules/call/widget/SkeletonContactCard.dart';
import 'package:fgtracker/app/modules/call/widget/call_widget.dart';
import 'package:fgtracker/app/modules/mediaStream/Views/contact_profile_screen.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:fgtracker/l10n/l10n.dart';

import '../../../Core/constant/pref_res.dart';

class CallContactsTab extends StatefulWidget {
  const CallContactsTab({super.key});

  @override
  State<CallContactsTab> createState() => _CallContactsTabState();
}

class _CallContactsTabState extends State<CallContactsTab>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin<CallContactsTab> {
  static const String _androidPackage = 'com.fg.fgtracker';

  @override
  bool get wantKeepAlive => true;

  final CallController controller = CallController.instance;
  final ContactController contactController = ContactController.instance;
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    contactController.onTabOpened();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      contactController.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    scrollController.dispose();
    super.dispose();
  }

  // ───────────────────────── Permission ─────────────────────────

  Future<void> _onAllowAccessTap() async {
    final bool granted = await contactController.requestContactPermission();
    if (granted) return;
    await _openPermissionSettings();
  }

  Future<void> _openPermissionSettings() async {
    if (Platform.isAndroid) {
      try {
        const AndroidIntent intent = AndroidIntent(
          action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
          data: 'package:$_androidPackage',
        );
        await intent.launch();
        return;
      } catch (_) {
        // fallback neeche
      }
    }
    await openAppSettings();
  }

  Widget _buildPermissionView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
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
              context.l10n.call_contactsAccessTitle,
              fontsize: 17.sp,
              fontfamily: FontFamily.interBold,
              color: Colors.black87,
              align: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            reausabletext(
              context.l10n.call_contactsAccessMessage,
              fontsize: 12.sp,
              color: Colors.grey.shade600,
              align: TextAlign.center,
            ),
            SizedBox(height: 24.h),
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
                    context.l10n.call_allowAccess,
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

  // ───────────────────────── Helpers ─────────────────────────

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return "?";
    final parts = trimmed.split(RegExp(r'\s+'));
    String first(String s) => String.fromCharCodes(s.runes.take(1));
    if (parts.length > 1) {
      return (first(parts[0]) + first(parts[1])).toUpperCase();
    }
    return first(parts[0]).toUpperCase();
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

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Obx(() {
      // 1. Permission check hone tak skeleton
      if (!contactController.permissionChecked.value) {
        return _buildContactsListUi(isLoading: true);
      }

      // 2. Permission nahi hai -> Allow UI
      if (!contactController.isContactPermissionGranted.value) {
        return _buildPermissionView();
      }

      final List<UserListData> registered = contactController.filteredUsers;
      final List<UserListData> invites = contactController.filteredInviteUsers;
      final bool hasList = registered.isNotEmpty || invites.isNotEmpty;
      final bool isBusy = contactController.contactLoading.value ||
          contactController.isResolving.value;

      if (contactController.responseError.value.isNotEmpty &&
          contactController.allUserProfileData.isEmpty &&
          contactController.inviteUsers.isEmpty) {
        return LostinternetConnection(
          retry: () => contactController.refreshContacts(),
          messgae: contactController.responseError.value,
        );
      }

      // 3. Pehla load poora hone se pehle ya background me resolve ho raha ho to ALWAYS skeleton shimmer (no empty flash)
      if (!hasList && (isBusy || !contactController.isFirstLoadDone.value)) {
        return _buildContactsListUi(isLoading: true);
      }

      // 4. Load complete hone ke baad bhi agar sach me empty hai tabhi empty screen
      if (!hasList) {
        return _buildEmptyUi();
      }

      return _buildContactsListUi(
        contactData: registered,
        inviteData: invites,
        isLoading: false,
      );
    });
  }

  Widget _buildEmptyUi() {
    final bool isDialOpen = controller.isDialPadOpen.value;
    final bool isSearching = controller.searchQuery.value.isNotEmpty ||
        controller.dialNumber.value.isNotEmpty;

    return RefreshIndicator(
      color: const Color(0xFF4818F0),
      onRefresh: () => contactController.refreshContacts(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: isDialOpen ? 390.h : 90.h),
        children: [
          SizedBox(height: isDialOpen ? 15.h : 60.h),
          Center(
            child: Image.asset(
              Assets.images.notFount.path,
              width: isDialOpen ? 140.w : 240.w,
              height: isDialOpen ? 140.w : 240.w,
              fit: BoxFit.contain,
            ),
          ),
          SizedBox(height: 12.h),
          Center(
            child: Text(
              isSearching
                  ? context.l10n.call_noContactsMatch
                  : context.l10n.call_noRegisteredContacts,
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: FontFamily.interMedium,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactsListUi({
    List<UserListData> contactData = const [],
    List<UserListData> inviteData = const [],
    bool isLoading = false,
  }) {
    final bool loading = isLoading;
    final int registeredCount = loading ? 8 : contactData.length;
    final bool isDialOpen = controller.isDialPadOpen.value;
    final bool showRegisteredHeader = loading || contactData.isNotEmpty;

    return RefreshIndicator(
      color: const Color(0xFF4818F0),
      onRefresh: () => contactController.refreshContacts(),
      child: Skeletonizer(
        enabled: loading,
        child: CustomScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          cacheExtent: 500,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16.w,
                8.h,
                16.w,
                isDialOpen ? 390.h : 90.h,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  if (!loading)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 12.h),
                        child: _buildCreateCallLinkTile(context),
                      ),
                    ),
                  if (showRegisteredHeader)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding:
                            EdgeInsets.only(left: 4.w, bottom: 12.h, top: 4.h),
                        child: Text(
                          context.l10n.call_allContacts,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontFamily: FontFamily.interBold,
                            color: const Color(0xFF1E1B4B),
                          ),
                        ),
                      ),
                    ),

                  SliverList.builder(
                    itemCount: registeredCount,
                    itemBuilder: (context, index) {
                      if (loading) return const SkeletonContactCard();
                      final UserListData user = contactData[index];
                      return RepaintBoundary(
                        child: ContactCard(
                          user: user,
                          onTapCard: () {
                            if (controller.isDialPadOpen.value) {
                              _startCall(user, false);
                              return;
                            }
                            Get.to(
                              () => ContactProfileScreen(
                                contactData: MemberData(
                                  userId: user.userId,
                                  name: user.name,
                                  mobileNo: user.mobileNo,
                                  profileImage: user.profileImage,
                                  isOnline: user.isOnline ?? false,
                                  chatId: user.chatId ??
                                      user.privateChatId ??
                                      user.conversationId,
                                ),
                              ),
                            );
                          },
                          onTapAudio: () => _startCall(user, false),
                          onTapVideo: () => _startCall(user, true),
                        ),
                      );
                    },
                  ),

                  // Invite section (jo contacts app par nahi hain)
                  if (!loading && inviteData.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(
                            left: 4.w, bottom: 12.h, top: 16.h),
                        child: Text(
                          context.l10n.call_inviteToApp,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontFamily: FontFamily.interBold,
                            color: const Color(0xFF1E1B4B),
                          ),
                        ),
                      ),
                    ),
                    SliverList.builder(
                      itemCount: inviteData.length,
                      itemBuilder: (context, index) =>
                          _buildInviteRow(inviteData[index]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInviteRow(UserListData user) {
    final String displayName = (user.name?.trim().isNotEmpty == true)
        ? user.name!.trim()
        : (user.mobileNo ?? context.l10n.call_unknownUser);

    return RepaintBoundary(
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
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
        child: Row(
          children: [
            RepaintBoundary(
              child: DefaultProfileAvatar(
                size: 50.r,
                iconSize: 25.sp,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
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
            GestureDetector(
              onTap: () => InviteHelper.showInviteOptions(user),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F0FF),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: reausabletext(
                  context.l10n.call_invite,
                  fontsize: 12.sp,
                  color: const Color(0xFF6B4DFF),
                  fontfamily: FontFamily.interSemiBold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateCallLinkTile(BuildContext context) {
    return GestureDetector(
      key: const ValueKey<String>('create_call_link_tile'),
      onTap: () => CallLinkHandler.createAndPresentSheet(context),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F0FF),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          children: [
            Container(
              width: 42.w,
              height: 42.w,
              decoration: const BoxDecoration(
                color: Color(0xFF4818F0),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.link_rounded, color: Colors.white),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  reausabletext(
                    context.l10n.call_createCallLinkTitle,
                    fontsize: 14.sp,
                    fontfamily: FontFamily.interSemiBold,
                    color: const Color(0xFF1E1B4B),
                  ),
                  SizedBox(height: 2.h),
                  reausabletext(
                    context.l10n.call_createCallLinkSubtitle,
                    fontsize: 11.sp,
                    color: const Color(0xFF64748B),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF6B4DFF),
            ),
            SizedBox(width: 6.w),
            IconButton(
              key: const ValueKey<String>('call_privacy_shield_btn'),
              tooltip: context.l10n.call_privacyTitle,
              icon: const Icon(
                Icons.shield_outlined,
                color: Color(0xFF4818F0),
              ),
              onPressed: () => CallPrivacyHelper.showPrivacySheet(context),
            ),
          ],
        ),
      ),
    );
  }

  void _startCall(UserListData user, bool isVideo) {
    if (!CallValidation.validateCall(
      destinationPhone: user.mobileNo,
      destinationUserId: user.userId?.toString(),
    )) {
      return;
    }
    CallService().startOutGoingCall(
      context,
      callerId: Global.storageServices.get(PrefConst.userId).toString(),
      remoteUserId: user.userId.toString(),
      is_video: isVideo,
      callerName: user.name ?? context.l10n.call_user,
      callerProfile: user.profileImage,
    );
  }
}

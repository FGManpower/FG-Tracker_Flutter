import 'package:fgtracker/app/global_widget/crown_icon.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/constant/BottomSheet/bottom_actions_bar.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/colorPool.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Data/Repositories/TrackRepo.dart';
import 'package:fgtracker/app/Data/Repositories/walkie_plan_repo.dart';
import 'package:fgtracker/app/Data/Services/walkie_talkie_trial_service.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Model/group_member_model.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Controller/walkie_talkie_trial_controller.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_plan_details.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/WalkieTalkieScreen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/Model/walkie_channel_model.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Controller/walkie_channel_controller.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import '../../Messages/widgets/chat_history_widgets.dart' show ChatRefreshFailedBar;
class AssignedMemberItem {
  final String id;
  final String name;
  final String role;
  final String imageUrl;
  final bool isSubscribedByAdmin;
  final bool canRemoveTeam;
  final bool canAssignTeamSeat;
  final bool canReplaceTeamSeat;
  final String? reason;
  final String? existingAccessType;
  final bool hasExistingAccess;
  final bool isSelfPurchased;
  final bool isPurchasedByOtherAdmin;
  final String? planName;
  final String? expiresAt;

  AssignedMemberItem({
    required this.id,
    required this.name,
    required this.role,
    required this.imageUrl,
    this.isSubscribedByAdmin = false,
    this.canRemoveTeam = true,
    this.canAssignTeamSeat = true,
    this.canReplaceTeamSeat = true,
    this.reason,
    this.existingAccessType,
    this.hasExistingAccess = false,
    this.isSelfPurchased = false,
    this.isPurchasedByOtherAdmin = false,
    this.planName,
    this.expiresAt,
  });
}

class WalkieGroupSelectScreen extends StatefulWidget {
  const WalkieGroupSelectScreen({super.key});

  @override
  State<WalkieGroupSelectScreen> createState() =>
      _WalkieGroupSelectScreenState();
}

class _WalkieGroupSelectScreenState extends State<WalkieGroupSelectScreen> {
  final GroupController controller = Get.put(GroupController());
  final WalkieChannelController walkieChannelController =
      Get.put(WalkieChannelController());
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final RxString _searchQuery = ''.obs;
  final RxMap<String, bool> activeToggles = <String, bool>{}.obs;
  final RxBool isMembersLoading = false.obs;
  final RxString membersError = ''.obs;
  final RxInt maxAllowedSeats = 5.obs;
  final RxBool canAssignMembers = true.obs;
  final RxBool isIndividualPlan = false.obs;
  final RxBool hasNoPlan = false.obs;
  final RxString planTitleName = "".obs;

  // Current-plan card on top of the channel list
  final RxBool planStatusLoaded = false.obs;
  final RxString planExpiresAt = ''.obs;
  final RxString planBillingInterval = ''.obs;

  // Backend-driven Team Subscription State
  final RxBool hasTeamPlan = false.obs;
  final RxBool canManageMembers = false.obs;
  final RxBool teamHasStarted = false.obs;
  final RxString teamStartsAt = ''.obs;
  final RxString teamExpiresAt = ''.obs;
  final RxInt teamPurchasedSeats = 0.obs;
  final RxInt teamAssignedSeats = 0.obs;
  final RxInt teamAvailableSeats = 0.obs;

  // Pagination state for members
  final RxInt _currentMemberPage = 1.obs;
  final RxBool _hasNextMemberPage = false.obs;
  final RxBool _isLoadingMoreMembers = false.obs;

  // Active Subscription ID & in-progress updates
  final RxnInt activeSubscriptionId = RxnInt();
  final RxBool isSubmittingMembers = false.obs;

  // Assigned and available members (loaded dynamically from API)
  final RxList<AssignedMemberItem> assignedMembers = <AssignedMemberItem>[].obs;
  final RxList<AssignedMemberItem> availableMembers =
      <AssignedMemberItem>[].obs;
  final List<int> _initialAssignedMemberIds = <int>[];

  String get _currentGroupId {
    if (walkieChannelController.channels.isNotEmpty) {
      return walkieChannelController.channels.first.groupId.toString();
    }
    if (controller.groupData.isNotEmpty &&
        controller.groupData.first.id != null) {
      return controller.groupData.first.id.toString();
    }
    return "";
  }

  List<WalkieChannelItem> get _filteredChannels {
    final String query = _searchQuery.value.trim().toLowerCase();
    final List<WalkieChannelItem> baseList =
        walkieChannelController.channels.isNotEmpty
            ? walkieChannelController.channels
            : controller.groupData.map((group) {
                return WalkieChannelItem(
                  groupId: group.id ?? 0,
                  groupName: group.groupName ?? appL10n.walkie_noNameGroup,
                  groupDesc: group.groupDesc ?? "",
                  groupCode: group.groupCode ?? "",
                  groupProfile: group.groupProfile,
                  groupImage: group.groupProfile,
                  memberCount: group.memberCount ?? 0,
                  notificationsEnabled: true,
                  isSelectedChannel: false,
                  isOnline: true,
                );
              }).toList();

    if (query.isEmpty) return baseList;
    return baseList.where((channel) {
      final String name = channel.groupName.toLowerCase();
      final String code = (channel.groupCode ?? '').toLowerCase();
      return name.contains(query) || code.contains(query);
    }).toList();
  }

  Future<void> fetchMembersFromApi({bool loadMore = false}) async {
    if (loadMore) {
      if (_isLoadingMoreMembers.value || !_hasNextMemberPage.value) return;
      _isLoadingMoreMembers.value = true;
    } else {
      isMembersLoading.value = true;
      _currentMemberPage.value = 1;
    }

    try {
      final int pageToFetch = loadMore ? _currentMemberPage.value + 1 : 1;
      final List<AssignedMemberItem> loaded = [];

      // 1. Primary: All Group Members API (filter=subscription)
      try {
        AppLog.d(
            "🚀 [Walkie] Fetching subscription group members (filter=subscription, page=$pageToFetch)...");
        final GroupMemberModel subRes = await TrackRepo.getGroupMember(
          page: pageToFetch.toString(),
          filter: 'subscription',
          limit: 20,
          groupId: _currentGroupId.isNotEmpty ? _currentGroupId : null,
        );

        if (subRes.status == true && subRes.data != null) {
          // Update pagination metadata from API
          if (subRes.pagination != null) {
            _hasNextMemberPage.value = subRes.pagination?.hasNextPage ?? false;
            _currentMemberPage.value =
                subRes.pagination?.currentPage ?? pageToFetch;
          } else {
            _hasNextMemberPage.value = false;
          }

          final List<GroupMemberData> subscribedList =
              subRes.data?.subscriptionData?.subscribed ?? [];
          final List<GroupMemberData> expiredList =
              subRes.data?.subscriptionData?.expired ?? [];

          if (!loadMore) {
            final subData = subRes.data?.subscriptionData;
            final mgmt = subData?.management;
            final teamPlan = subData?.teamPlan;

            final user = subRes.user;
            final userSub = subRes.user?.subscription;

            // 1. Backend Authoritative Team Management State (for team owners)
            final bool bHasTeam = mgmt?.hasTeamPlan ??
                (teamPlan != null && teamPlan.subscriptionId != null) ||
                (userSub?.teamPlan != null || userSub?.isTeamPlanActive == true);

            final bool bCanManage = mgmt?.canManageMembers ??
                teamPlan?.canManageMembers ??
                bHasTeam;

            final bool bCanAssign = mgmt?.canAssignMember ??
                teamPlan?.canAssignMember ??
                (bHasTeam && (teamPlan?.availableSeats ?? 1) > 0);

            hasTeamPlan.value = bHasTeam;
            canManageMembers.value = bCanManage;
            canAssignMembers.value = bCanAssign;

            // 2. Assigned Team Member (User assigned to another admin's team plan)
            final bool isAssignedTeamMember = user?.accessType?.toLowerCase() == 'team' ||
                user?.accessType?.toLowerCase() == 'team_seat' ||
                user?.accessType?.toLowerCase() == 'team_member' ||
                (userSub?.teamSeats != null && userSub!.teamSeats!.isNotEmpty) ||
                (user?.isSubscribed == true && !bHasTeam && user?.accessType?.toLowerCase() != 'individual');

            // 3. Individual / No Plan flags
            final bool isIndiv = !bHasTeam &&
                !isAssignedTeamMember &&
                (user?.accessType?.toLowerCase() == 'individual' ||
                    userSub?.isIndividualOnly == true ||
                    userSub?.individual != null);

            final bool hasAnyActivePlan = bHasTeam ||
                isIndiv ||
                isAssignedTeamMember ||
                (user?.isSubscribed == true && (user?.subscriptionStatus?.toLowerCase() == 'active' || user?.subscriptionStatus == null));
            final bool isNoSub = !hasAnyActivePlan;

            isIndividualPlan.value = isIndiv;
            hasNoPlan.value = isNoSub;

            // 4. Team Plan Dates & Seats
            if (teamPlan != null) {
              planTitleName.value = teamPlan.planName?.isNotEmpty == true
                  ? teamPlan.planName!
                  : appL10n.walkie_teamPlan;
              activeSubscriptionId.value = teamPlan.subscriptionId;
              teamHasStarted.value = teamPlan.hasStarted ??
                  (teamPlan.startsAt != null && teamPlan.startsAt!.isNotEmpty);
              teamStartsAt.value = teamPlan.startsAt ?? '';
              teamExpiresAt.value = teamPlan.expiresAt ?? '';
              teamPurchasedSeats.value = teamPlan.purchasedSeats ?? 1;
              teamAssignedSeats.value =
                  teamPlan.assignedSeats ?? subscribedList.length;
              teamAvailableSeats.value = teamPlan.availableSeats ??
                  (teamPurchasedSeats.value - teamAssignedSeats.value)
                      .clamp(0, teamPurchasedSeats.value);
              maxAllowedSeats.value = teamPurchasedSeats.value > 0
                  ? teamPurchasedSeats.value
                  : 1;
            } else if (isAssignedTeamMember) {
              planTitleName.value = appL10n.walkie_teamSeatMember;
              activeSubscriptionId.value = userSub?.subscriptionId ??
                  (userSub?.teamSeats?.isNotEmpty == true
                      ? userSub!.teamSeats!.first.subscriptionId
                      : null);
              maxAllowedSeats.value = 1;
              teamHasStarted.value = true;
              teamPurchasedSeats.value = 1;
              teamAssignedSeats.value = 1;
              teamAvailableSeats.value = 0;
            } else if (isIndiv) {
              planTitleName.value = appL10n.walkie_individualPlan;
              activeSubscriptionId.value = userSub?.subscriptionId ??
                  userSub?.individual?.subscriptionId;
              maxAllowedSeats.value = 1;
              teamHasStarted.value = true;
              teamPurchasedSeats.value = 1;
              teamAssignedSeats.value = 1;
              teamAvailableSeats.value = 0;
            } else {
              planTitleName.value = appL10n.walkie_noActivePlan;
              activeSubscriptionId.value = null;
              maxAllowedSeats.value = 0;
              teamHasStarted.value = false;
              teamPurchasedSeats.value = 0;
              teamAssignedSeats.value = 0;
              teamAvailableSeats.value = 0;
            }

            // 5. Current-plan card details (expiry + billing period)
            final TeamSeatItem? seat = userSub?.teamSeats?.isNotEmpty == true
                ? userSub!.teamSeats!.first
                : null;
            if (teamPlan != null) {
              planExpiresAt.value = teamPlan.expiresAt ?? '';
              planBillingInterval.value = teamPlan.billingInterval ?? '';
            } else if (isAssignedTeamMember) {
              planExpiresAt.value = seat?.expiresAt ?? userSub?.expiresAt ?? '';
              planBillingInterval.value = userSub?.billingInterval ?? '';
            } else if (isIndiv) {
              planExpiresAt.value =
                  userSub?.individual?.expiresAt ?? userSub?.expiresAt ?? '';
              planBillingInterval.value = userSub?.individual?.billingInterval ??
                  userSub?.billingInterval ??
                  '';
              final String? indivName = userSub?.individual?.planName;
              if (indivName != null && indivName.isNotEmpty) {
                planTitleName.value = indivName;
              }
            } else {
              planExpiresAt.value = '';
              planBillingInterval.value = '';
            }
            planStatusLoaded.value = true;

            AppLog.d(
                "🎯 [Walkie] HasTeam: ${hasTeamPlan.value} | AssignedMember: $isAssignedTeamMember | CanManage: ${canManageMembers.value} | Started: ${teamHasStarted.value} | Seats: ${teamAssignedSeats.value}/${teamPurchasedSeats.value} (Avail: ${teamAvailableSeats.value})");
          }

          final List<AssignedMemberItem> loadedSubscribed = [];
          final List<AssignedMemberItem> loadedExpired = [];

          // Process Subscribed members (Active assignments owned by logged-in user)
          for (var m in subscribedList) {
            final String uid = m.userId?.toString() ?? "";
            if (uid.isEmpty) continue;
            if (loadMore &&
                (assignedMembers.any((e) => e.id == uid) ||
                    loadedSubscribed.any((e) => e.id == uid))) {
              continue;
            }

            String img = m.resolvedImageUrl;
            if (img.isEmpty) {
              img = m.profileImage?.toString() ?? "";
              if (img.isNotEmpty &&
                  !img.startsWith("http") &&
                  img.toLowerCase() != "null") {
                img = "${ConstRes.aImageBaseUrl}$img";
              } else if (img.toLowerCase() == "null") {
                img = "";
              }
            }

            final String role = (m.role != null && m.role!.trim().isNotEmpty)
                ? m.role!.trim()
                : ((m.department != null && m.department!.trim().isNotEmpty)
                    ? m.department!.trim()
                    : (m.displayDepartment.isNotEmpty
                        ? m.displayDepartment
                        : appL10n.walkie_member));

            final item = AssignedMemberItem(
              id: uid,
              name: m.displayName.isNotEmpty ? m.displayName : appL10n.walkie_member,
              role: role,
              imageUrl: img,
              isSubscribedByAdmin: true,
              canRemoveTeam:
                  m.management?.canRemove ?? m.canRemoveTeam ?? true,
              canAssignTeamSeat: false,
              canReplaceTeamSeat: m.management?.canReplace ?? true,
              reason: m.management?.reason,
              existingAccessType: m.access?.accessType ?? "team",
              hasExistingAccess: true,
              isSelfPurchased: false,
              isPurchasedByOtherAdmin: false,
              planName: m.teamAssignment?.planName ?? appL10n.walkie_teamPlan,
              expiresAt: m.teamAssignment?.expiresAt,
            );

            loaded.add(item);
            loadedSubscribed.add(item);
          }

          // Process Expired/Available members (Other group members)
          for (var m in expiredList) {
            final String uid = m.userId?.toString() ?? "";
            if (uid.isEmpty) continue;
            if (loadMore &&
                (availableMembers.any((e) => e.id == uid) ||
                    loadedExpired.any((e) => e.id == uid))) {
              continue;
            }

            String img = m.resolvedImageUrl;
            if (img.isEmpty) {
              img = m.profileImage?.toString() ?? "";
              if (img.isNotEmpty &&
                  !img.startsWith("http") &&
                  img.toLowerCase() != "null") {
                img = "${ConstRes.aImageBaseUrl}$img";
              } else if (img.toLowerCase() == "null") {
                img = "";
              }
            }

            final String role = (m.role != null && m.role!.trim().isNotEmpty)
                ? m.role!.trim()
                : ((m.department != null && m.department!.trim().isNotEmpty)
                    ? m.department!.trim()
                    : (m.displayDepartment.isNotEmpty
                        ? m.displayDepartment
                        : appL10n.walkie_member));

            final String? accType = m.access?.accessType?.toLowerCase() ??
                m.existingAccess?.accessType?.toLowerCase();
            final bool hasAcc = m.access?.hasActiveAccess ??
                m.existingAccess?.hasAccess ??
                false;

            final bool selfPurchased =
                m.individualSubscription?.isSelfPurchased == true ||
                    m.existingAccess?.individual?.isSelfPurchased == true ||
                    (hasAcc && accType == "individual");

            final bool otherAdmin =
                m.management?.reason == "assigned_by_another_team_owner" ||
                    (hasAcc &&
                        accType == "team" &&
                        m.management?.isManagedByCurrentUser != true);

            final bool canAssign = m.management?.canAssign ??
                (!hasAcc && (m.canAssignTeamSeat ?? true));

            final item = AssignedMemberItem(
              id: uid,
              name: m.displayName.isNotEmpty ? m.displayName : appL10n.walkie_member,
              role: role,
              imageUrl: img,
              isSubscribedByAdmin: false,
              canRemoveTeam: false,
              canAssignTeamSeat: canAssign,
              canReplaceTeamSeat: false,
              reason: m.management?.reason,
              existingAccessType: accType,
              hasExistingAccess: hasAcc,
              isSelfPurchased: selfPurchased,
              isPurchasedByOtherAdmin: otherAdmin,
              planName: m.individualSubscription?.planName ??
                  m.teamAssignment?.planName,
              expiresAt: m.individualSubscription?.expiresAt ??
                  m.teamAssignment?.expiresAt,
            );

            loaded.add(item);
            loadedExpired.add(item);
          }

          if (loadMore) {
            if (loadedSubscribed.isNotEmpty) {
              assignedMembers.addAll(loadedSubscribed);
            }
            if (loadedExpired.isNotEmpty) {
              availableMembers.addAll(loadedExpired);
            }
          } else {
            _initialAssignedMemberIds.clear();
            _initialAssignedMemberIds.addAll(
              loadedSubscribed
                  .map((m) => int.tryParse(m.id))
                  .whereType<int>(),
            );
            assignedMembers.assignAll(loadedSubscribed);
            availableMembers.assignAll(loadedExpired);
          }

          AppLog.d(
              "✅ [Walkie] ${loadMore ? 'Page $pageToFetch' : 'Initial'} Loaded ${loaded.length} members (Subscribed: ${loadedSubscribed.length}, Available: ${loadedExpired.length})");
        }
      } catch (e) {
        AppLog.d("❌ Error fetching filter=subscription members: $e");
      }

      // 2. Secondary fallback: GroupRepo.getMemberData if available (only on initial load)
      if (!loadMore && loaded.isEmpty && controller.groupData.isNotEmpty) {
        for (var grp in controller.groupData) {
          final gId = grp.id?.toString() ?? "";
          if (gId.isEmpty) continue;
          try {
            final MemberDataRes grpRes = await GroupRepo.getMemberData(gId);
            if (grpRes.status == true &&
                grpRes.memberData != null &&
                grpRes.memberData!.isNotEmpty) {
              for (var m in grpRes.memberData!) {
                final String uid =
                    m.userId?.toString() ?? m.id?.toString() ?? "";
                if (uid.isNotEmpty && loaded.any((e) => e.id == uid)) continue;

                String img = m.profileImage?.toString() ?? "";
                if (img.isNotEmpty &&
                    !img.startsWith("http") &&
                    img.toLowerCase() != "null") {
                  img = "${ConstRes.aImageBaseUrl}$img";
                } else if (img.toLowerCase() == "null") {
                  img = "";
                }

                final String role =
                    (m.department != null && m.department!.trim().isNotEmpty)
                        ? m.department!.trim()
                        : ((m.team != null && m.team!.trim().isNotEmpty)
                            ? m.team!.trim()
                            : appL10n.walkie_member);

                loaded.add(
                  AssignedMemberItem(
                    id: uid.isNotEmpty ? uid : UniqueKey().toString(),
                    name: (m.name != null && m.name!.trim().isNotEmpty)
                        ? m.name!.trim()
                        : appL10n.walkie_member,
                    role: role,
                    imageUrl: img,
                  ),
                );
              }
            }
          } catch (e) {
            AppLog.d("Error fetching group members for $gId: $e");
          }
          if (loaded.length >= 10) break;
        }
      }

      // 3. Fallback: try TrackRepo.getGroupMember without filter (filter='all') (only on initial load)
      if (!loadMore && loaded.isEmpty) {
        try {
          final GroupMemberModel allRes = await TrackRepo.getGroupMember(
            page: '1',
            filter: 'all',
            limit: 50,
          );
          final allList = allRes.data?.allMemberList ?? [];
          for (var m in allList) {
            final String uid = m.userId?.toString() ?? "";
            if (uid.isNotEmpty && loaded.any((e) => e.id == uid)) continue;

            String img = m.resolvedImageUrl;
            if (img.isEmpty) {
              img = m.profileImage?.toString() ?? "";
              if (img.isNotEmpty &&
                  !img.startsWith("http") &&
                  img.toLowerCase() != "null") {
                img = "${ConstRes.aImageBaseUrl}$img";
              } else if (img.toLowerCase() == "null") {
                img = "";
              }
            }

            final String role = (m.role != null && m.role!.trim().isNotEmpty)
                ? m.role!.trim()
                : ((m.department != null && m.department!.trim().isNotEmpty)
                    ? m.department!.trim()
                    : appL10n.walkie_member);

            final item = AssignedMemberItem(
              id: uid.isNotEmpty ? uid : UniqueKey().toString(),
              name: m.displayName.isNotEmpty ? m.displayName : appL10n.walkie_member,
              role: role,
              imageUrl: img,
            );
            loaded.add(item);
            availableMembers.add(item);
          }
        } catch (e) {
          AppLog.d("Fallback filter=all error: $e");
        }
      }

      if (!loadMore && loaded.isNotEmpty) {
        if (assignedMembers.isEmpty && availableMembers.isEmpty) {
          if (loaded.length <= 5) {
            assignedMembers.assignAll(loaded);
            availableMembers.clear();
          } else {
            assignedMembers.assignAll(loaded.sublist(0, 5));
            availableMembers.assignAll(loaded.sublist(5));
          }
        }
      } else if (!loadMore) {
        membersError.value = "";
      }
    } catch (e) {
      AppLog.d("Error in fetchMembersFromApi: $e");
      final errStr = e.toString().toLowerCase();
      if (errStr.contains("socketexception") ||
          errStr.contains("network is unreachable") ||
          errStr.contains("failed host lookup")) {
        membersError.value = appL10n.walkiePlan_noInternetCheckNetwork;
      } else {
        membersError.value = "";
      }
    } finally {
      isMembersLoading.value = false;
      _isLoadingMoreMembers.value = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait([
        controller.getGroupData(),
        walkieChannelController.fetchChannels(showLoading: false),
      ]);
      fetchMembersFromApi();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: _buildAppBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSearchBar(),
                  ),
                  SizedBox(width: 10.w),
                  _buildAssignedButton(),
                ],
              ),
            ),
            _buildPlanStatusBanner(),
            SizedBox(height: 4.h),
            Expanded(
              child: Obx(() {
                if (walkieChannelController.errorMessage.value.isNotEmpty &&
                    walkieChannelController.channels.isEmpty &&
                    controller.responseError.value.isNotEmpty) {
                  return LostinternetConnection(
                    retry: () {
                      walkieChannelController.fetchChannels();
                      controller.getGroupData();
                    },
                    messgae: walkieChannelController.errorMessage.value.isNotEmpty
                        ? walkieChannelController.errorMessage.value
                        : controller.responseError.value.toString(),
                  );
                }
                if ((walkieChannelController.isLoading.value &&
                        walkieChannelController.channels.isEmpty) ||
                    (controller.groupDataLoading.value &&
                        controller.groupData.isEmpty &&
                        walkieChannelController.channels.isEmpty)) {
                  return _buildGroupList(isLoading: true);
                }
                final List<WalkieChannelItem> channels = _filteredChannels;
                if (channels.isEmpty) {
                  return (walkieChannelController.channels.isEmpty &&
                          controller.groupData.isEmpty)
                      ? DataEmpty_AssetsIcon(
                          assetspath: Assets.images.notFount.path)
                      : Center(
                          child: reausabletext(
                            context.l10n.walkie_noGroupsFound,
                            fontsize: 14.sp,
                            color: Colors.grey,
                          ),
                        );
                }
                final list = _buildGroupList(data: channels, isLoading: false);
                if (!walkieChannelController.refreshFailed.value) return list;
                // Cached channels stay when the refresh fails (doc 07).
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 6.h),
                      child: ChatRefreshFailedBar(
                        visible: true,
                        onRetry: () => walkieChannelController.fetchChannels(
                            showLoading: false),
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
      backgroundColor: const Color(0xFFF8F7FF),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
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
                  context.l10n.walkie_title,
                  fontsize: 18.sp,
                  fontfamily: FontFamily.interBold,
                  color: Colors.black87,
                ),
                reausabletext(
                  context.l10n.walkie_selectGroupToConnect,
                  fontsize: 11.sp,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        _circleIcon(
          icon: Icons.search,
          color: const Color(0xFF6B4DFF),
          onTap: () {
            _searchFocusNode.requestFocus();
          },
        ),
        SizedBox(width: 8.w),
        _circleIcon(
          icon: Icons.add,
          color: const Color(0xFF6B4DFF),
          onTap: () {
            try {
              controller.groupName.clear();
              controller.groupDesc.clear();
            } catch (e) {
              AppLog.d("Clear error: $e");
            }
            showCreateGroupSheet();
          },
        ),
        SizedBox(width: 16.w),
      ],
    );
  }

  Widget _circleIcon({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
        child: Icon(icon, size: 20.sp, color: color),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 46.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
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
          Icon(Icons.search, size: 20.sp, color: const Color(0xFF6B4DFF)),
          SizedBox(width: 10.w),
          Expanded(
            child: Obx(() {
              return TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                onChanged: (value) => _searchQuery.value = value,
                decoration: InputDecoration(
                  hintText: context.l10n.walkie_searchGroups,
                  hintStyle: TextStyle(
                    fontSize: 13.5.sp,
                    color: Colors.grey,
                    fontFamily: FontFamily.interRegular,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  suffixIcon: _searchQuery.value.isEmpty
                      ? null
                      : GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            _searchQuery.value = '';
                          },
                          child: Icon(
                            Icons.close,
                            size: 18.sp,
                            color: Colors.grey,
                          ),
                        ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedButton() {
    return GestureDetector(
      onTap: () {
        fetchMembersFromApi();
        _showEditAssignedMembersBottomSheet(context);
      },
      child: Container(
        height: 46.h,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE9FE),
          borderRadius: BorderRadius.circular(24.r),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6B4DFF).withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.people_alt_rounded,
              size: 16.sp,
              color: const Color(0xFF6B4DFF),
            ),
            SizedBox(width: 6.w),
            Obx(
              () => reausabletext(
                context.l10n.walkie_assignedCount(assignedMembers.length),
                fontsize: 12.sp,
                fontfamily: FontFamily.interSemiBold,
                color: const Color(0xFF6B4DFF),
              ),
            ),
            SizedBox(width: 4.w),
            Icon(
              Icons.chevron_right_rounded,
              size: 18.sp,
              color: const Color(0xFF6B4DFF),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupList({
    List<WalkieChannelItem>? data,
    bool isLoading = false,
  }) {
    final List<WalkieChannelItem>? items = isLoading ? null : data;
    final int itemCount = items?.length ?? 6;
    return Skeletonizer(
      enabled: items == null,
      child: RefreshIndicator(
        color: const Color(0xFF6B4DFF),
        onRefresh: () async {
          await Future.wait([
            walkieChannelController.fetchChannels(showLoading: false),
            controller.getGroupData(),
          ]);
        },
        child: ListView.separated(
          padding:
              EdgeInsets.only(left: 16.w, right: 16.w, top: 4.h, bottom: 12.h),
          itemCount: itemCount,
          separatorBuilder: (_, __) => SizedBox(height: 12.h),
          itemBuilder: (context, index) {
            final List<WalkieChannelItem>? list = items;
            if (list == null) return const _GroupCardSkeleton();
            return _apiGroupCard(list[index], index);
          },
        ),
      ),
    );
  }

  /// true = may open, false = no plan (upgrade prompt), null = the server
  /// could not be asked (offline / error). Fails CLOSED: an error used to
  /// return true and opened the paid feature without a plan (doc 07, fix 1).
  Future<bool?> _canAccessWalkie() async {
    if (!hasNoPlan.value) return true;
    try {
      final overview = await WalkieTalkieTrialService().getOverview();
      if (overview.access?.canUseWalkie == true ||
          overview.access?.hasTeamAccess == true ||
          overview.access?.accessType == 'team' ||
          overview.subscriptions?.team.currentSubscription?.isAssignedMember == true) {
        hasNoPlan.value = false;
        return true;
      }
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString(PrefConst.userId) ?? '';
      final trialRemaining = prefs.getInt('walkie_trial_remaining_seconds_$userId');
      if (trialRemaining == null || trialRemaining > 0) {
        return true;
      }
      return false;
    } catch (_) {
      return null;
    }
  }

  bool _isPlaceholderImage(String url) {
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

  String _resolveGroupProfile(WalkieChannelItem channel) {
    String profile = (channel.groupProfile ?? channel.groupImage ?? '').trim();
    if (_isPlaceholderImage(profile)) {
      try {
        final match = controller.groupData
            .firstWhereOrNull((g) => g.id == channel.groupId);
        if (match != null &&
            match.groupProfile != null &&
            !_isPlaceholderImage(match.groupProfile!)) {
          profile = match.groupProfile!.trim();
        } else {
          profile = '';
        }
      } catch (_) {
        profile = '';
      }
    }
    return _isPlaceholderImage(profile) ? '' : profile;
  }

  Widget _buildGroupAvatar(
      WalkieChannelItem channel, Map<String, Color> colors) {
    final String rawProfile = _resolveGroupProfile(channel);

    final bool hasValidImage = rawProfile.isNotEmpty && !_isPlaceholderImage(rawProfile);

    final String groupImageUrl = !hasValidImage
        ? ''
        : (rawProfile.startsWith('http://') ||
                rawProfile.startsWith('https://'))
            ? rawProfile
            : '${ConstRes.aImageBaseUrl.replaceFirst(RegExp(r'/+$'), '')}/${rawProfile.replaceFirst(RegExp(r'^/+'), '')}';

    Widget fallbackIcon() {
      return Container(
        width: 48.w,
        height: 48.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors['bg'] ?? const Color(0xFFE8DEFF),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.groups_rounded,
          color: colors['icon'] ?? const Color(0xFF6B4DFF),
          size: 26.sp,
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 48.w,
          height: 48.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors['bg'] ?? const Color(0xFFE8DEFF),
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: SizedBox(
              width: 48.w,
              height: 48.w,
              child: hasValidImage
                  ? Image.network(
                      groupImageUrl,
                      width: 48.w,
                      height: 48.w,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return fallbackIcon();
                      },
                      errorBuilder: (context, error, stackTrace) {
                        AppLog.d(
                            "⚠️ [WalkieGroupAvatar] Failed loading image '$groupImageUrl': $error");
                        return fallbackIcon();
                      },
                    )
                  : fallbackIcon(),
            ),
          ),
        ),
        if (!channel.notificationsEnabled)
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              padding: EdgeInsets.all(2.5.w),
              decoration: BoxDecoration(
                color: const Color(0xFF53566E),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Icon(
                Icons.notifications_off_rounded,
                size: 9.sp,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  Widget _apiGroupCard(WalkieChannelItem channel, int index) {
    final colors = colorPool[index % colorPool.length];
    final String groupId = channel.groupId.toString();
    final bool isOnline = channel.isOnline;
    final String rawProfile = _resolveGroupProfile(channel);

    return Obx(() {
      final currentChannel = walkieChannelController.channels.firstWhereOrNull(
            (c) => c.groupId == channel.groupId,
          ) ??
          channel;

      final bool isSelected = currentChannel.isSelectedChannel ||
          (walkieChannelController.activeChannelId.value == currentChannel.groupId);
      final bool isSwitching = walkieChannelController.isSwitchingChannel.value;
      final bool isToggling =
          walkieChannelController.isTogglingPreference[currentChannel.groupId] ?? false;

      return InkWell(
        onTap: () async {
          final canAccess = await _canAccessWalkie();
          if (canAccess == null) {
            // Access could not be checked: never open, never upsell.
            Utils().fluttertoast(appL10n.chat_loadFailedSubtitle);
            return;
          }
          if (!canAccess) {
            if (mounted) {
              _showUpgradePrompt(context: context, isNoPlan: true);
            }
            return;
          }

          // Select this channel as the active speaking channel
          final success =
              await walkieChannelController.selectActiveSpeakingChannel(channel);
          if (!success) {
            if (mounted && walkieChannelController.isSubscriptionExpired.value) {
              _showUpgradePrompt(context: context, isNoPlan: true);
            }
            return;
          }

          if (!mounted) return;
          Get.to(
            () => const GroupWalkieScreen(),
            arguments: {
              'groupId': groupId,
              'groupName': channel.groupName,
              'groupDesc': channel.groupDesc ?? "",
              'groupCode': channel.groupCode ?? "",
              'groupProfile': rawProfile,
              'isSubscribed': !hasNoPlan.value,
            },
          );
        },
        borderRadius: BorderRadius.circular(16.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: isSelected
                ? Border.all(
                    color: const Color(0xFF6B4DFF).withValues(alpha: 0.35),
                    width: 1.4,
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? const Color(0xFF6B4DFF).withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar with mute badge
              _buildGroupAvatar(currentChannel, colors),
              SizedBox(width: 12.w),
              // Channel Info & Speaking status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    reausabletext(
                      currentChannel.groupName,
                      fontsize: 15.sp,
                      fontfamily: FontFamily.interSemiBold,
                      color: const Color(0xFF1E1B4B),
                    ),
                    SizedBox(height: 6.h),
                    if (currentChannel.isChannelSpeaking)
                      Row(
                        children: [
                          Icon(
                            Icons.graphic_eq_rounded,
                            size: 14.sp,
                            color: const Color(0xFF00C853),
                          ),
                          SizedBox(width: 4.w),
                          Expanded(
                            child: reausabletext(
                              currentChannel.activeSpeakerName != null &&
                                      currentChannel.activeSpeakerName!.isNotEmpty
                                  ? context.l10n.walkie_nameSpeaking(currentChannel.activeSpeakerName!)
                                  : context.l10n.walkie_channelSpeaking,
                              fontsize: 12.sp,
                              fontfamily: FontFamily.interMedium,
                              textoverflow: TextOverflow.ellipsis,
                              maxline: 1,
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Icon(
                            Icons.people_alt_rounded,
                            size: 13.sp,
                            color: const Color(0xFF8C90A0),
                          ),
                          SizedBox(width: 4.w),
                          reausabletext(
                            context.l10n.common_membersCount(currentChannel.memberCount),
                            fontsize: 12.sp,
                            color: const Color(0xFF8C90A0),
                          ),
                          SizedBox(width: 6.w),
                          Container(
                            width: 3.5.w,
                            height: 3.5.w,
                            decoration: const BoxDecoration(
                              color: Color(0xFF8C90A0),
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          reausabletext(
                            isOnline ? context.l10n.common_online : context.l10n.common_offline,
                            fontsize: 12.sp,
                            fontfamily: FontFamily.interMedium,
                            color: isOnline
                                ? const Color(0xFF00C853)
                                : const Color(0xFF9E9E9E),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              // Notification Toggle Switch (Independent control)
              SizedBox(
                height: 32.h,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CupertinoSwitch(
                    value: currentChannel.notificationsEnabled,
                    activeTrackColor: const Color(0xFF6B4DFF),
                    onChanged: isToggling
                        ? null
                        : (_) {
                            walkieChannelController
                                .toggleNotificationPreference(currentChannel);
                          },
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              // Walkie-Talkie Icon Button (Selected Channel Indicator & Connect)
              GestureDetector(
                onTap: isSwitching
                    ? null
                    : () async {
                        final canAccess = await _canAccessWalkie();
                        if (canAccess == null) {
                          // Could not be checked: never open, never upsell.
                          Utils().fluttertoast(appL10n.chat_loadFailedSubtitle);
                          return;
                        }
                        if (!canAccess) {
                          if (mounted) {
                            _showUpgradePrompt(
                                context: context, isNoPlan: true);
                          }
                          return;
                        }

                        final success = await walkieChannelController
                            .selectActiveSpeakingChannel(currentChannel);
                        if (!success) {
                          if (mounted &&
                              walkieChannelController
                                  .isSubscriptionExpired.value) {
                            _showUpgradePrompt(
                                context: context, isNoPlan: true);
                          }
                          return;
                        }

                        if (!mounted) return;
                        Get.to(
                          () => const GroupWalkieScreen(),
                          arguments: {
                            'groupId': groupId,
                            'groupName': currentChannel.groupName,
                            'groupDesc': currentChannel.groupDesc ?? "",
                            'groupCode': currentChannel.groupCode ?? "",
                            'groupProfile': rawProfile,
                            'isSubscribed': !hasNoPlan.value,
                          },
                        );
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF6B4DFF)
                        : const Color(0xFFFAFAFF),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF6B4DFF)
                          : const Color(0xFFECEBFA),
                      width: 1.2,
                    ),
                    borderRadius: BorderRadius.circular(12.r),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF6B4DFF)
                                  .withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Image.asset(
                      Assets.icons.walkieTalkie.path,
                      width: 20.w,
                      height: 20.w,
                      color:
                          isSelected ? Colors.white : const Color(0xFF6B4DFF),
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.radio_rounded,
                        size: 20.sp,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF6B4DFF),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildPlanStatusBanner() {
    return Obx(() {
      if (hasNoPlan.value) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5B4DFF), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5B4DFF).withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: GoldenCrownBadge(size: 20.sp),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      reausabletext(
                        context.l10n.walkie_planRequiredToTalk,
                        fontsize: 13.5.sp,
                        fontfamily: FontFamily.interBold,
                        color: Colors.white,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        context.l10n.walkie_subscribeToStartTalk,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.white.withValues(alpha: 0.9),
                          fontFamily: FontFamily.interRegular,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _openChoosePlan,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 12.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: reausabletext(
                      context.l10n.walkie_getPlan,
                      fontsize: 11.5.sp,
                      fontfamily: FontFamily.interSemiBold,
                      color: const Color(0xFF5B4DFF),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      // Subscribed → current plan card (hidden until the plan has loaded)
      if (!planStatusLoaded.value) return const SizedBox.shrink();
      return _buildCurrentPlanCard();
    });
  }

  /// Unsubscribed user → Walkie-Talkie "Choose a Plan" screen,
  /// then refresh so a new purchase shows the Current Plan card.
  Future<void> _openChoosePlan() async {
    await Get.to(() => const WalkieTalkiePlanScreen(initialTabIndex: 0));
    if (mounted) fetchMembersFromApi();
  }

  /// Subscribed user → Walkie-Talkie screen showing only plan / subscription
  /// status, then refreshes the plan here in case it changed (renewal).
  Future<void> _openPlanDetails() async {
    await Get.toNamed(
      Routes.walkieTalkieTrialDetails,
      arguments: {'planDetailsOnly': true},
    );
    if (mounted) fetchMembersFromApi();
  }

  String _formatPlanDate(String raw) {
    final DateTime? d = DateTime.tryParse(raw);
    if (d == null) return '';
    return appDateFormat('dd MMM yyyy').format(d.toLocal());
  }

  Widget _buildCurrentPlanCard() {
    final String title = planTitleName.value.isNotEmpty
        ? planTitleName.value
        : (isIndividualPlan.value
            ? context.l10n.walkie_individualPlan
            : context.l10n.walkie_teamPlan);
    final String interval = planBillingInterval.value.isNotEmpty
        ? planBillingInterval.value[0].toUpperCase() +
            planBillingInterval.value.substring(1)
        : '';
    final String expiry = _formatPlanDate(planExpiresAt.value);
    final String details = [
      if (interval.isNotEmpty) interval,
      if (expiry.isNotEmpty) context.l10n.walkie_validTill(expiry),
      if (isIndividualPlan.value) context.l10n.common_membersCount(1),
      if (hasTeamPlan.value && teamPurchasedSeats.value > 0)
        context.l10n.walkie_seatsFraction(
            teamAssignedSeats.value, teamPurchasedSeats.value),
    ].join(" • ");

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: const Color(0xFFE9E5FF)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5B4DFF).withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: const BoxDecoration(
                color: Color(0xFF5B4DFF),
                shape: BoxShape.circle,
              ),
              child: GoldenCrownBadge(size: 20.sp),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            fontFamily: FontFamily.interBold,
                            color: const Color(0xFF1E1B4B),
                          ),
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8FDF2),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          context.l10n.walkie_activeBadge,
                          style: TextStyle(
                            fontSize: 9.5.sp,
                            fontFamily: FontFamily.interSemiBold,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (details.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontFamily: FontFamily.interRegular,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: _openPlanDetails,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: const Color(0xFF5B4DFF),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: reausabletext(
                  context.l10n.walkie_viewPlan,
                  fontsize: 11.5.sp,
                  fontfamily: FontFamily.interSemiBold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUpgradePrompt({
    required BuildContext context,
    required bool isNoPlan,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                      SizedBox(height: 20.h),
                      Container(
                        width: 64.w,
                        height: 64.w,
                        decoration: BoxDecoration(
                          color: isNoPlan
                              ? const Color(0xFFEEF2FF)
                              : const Color(0xFFFFF7ED),
                          shape: BoxShape.circle,
                        ),
                        child: isNoPlan
                            ? Center(child: GoldenCrownBadge(size: 32.sp))
                            : Icon(
                                Icons.groups_rounded,
                                color: const Color(0xFFEA580C),
                                size: 32.sp,
                              ),
                      ),
                      SizedBox(height: 16.h),
                      reausabletext(
                        isNoPlan
                            ? context.l10n.walkie_planRequiredTitle
                            : context.l10n.walkie_teamPlanRequired,
                        fontsize: 18.sp,
                        fontfamily: FontFamily.interBold,
                        color: const Color(0xFF1E1B4B),
                        align: TextAlign.center,
                      ),
                      SizedBox(height: 8.h),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                        child: Text(
                          isNoPlan
                              ? context.l10n.walkie_noSubscriptionMessage
                              : context.l10n.walkie_individualLimitMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: const Color(0xFF6B7280),
                            fontFamily: FontFamily.interRegular,
                            height: 1.4,
                          ),
                        ),
                      ),
                      SizedBox(height: 22.h),
                      SizedBox(
                        width: double.infinity,
                        height: 50.h,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5B4DFF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () {
                            Get.back();
                            Get.to(() => WalkieTalkiePlanScreen(
                                  initialTabIndex: isNoPlan ? 0 : 1,
                                ));
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isNoPlan
                                    ? Icons.shopping_bag_outlined
                                    : Icons.upgrade_rounded,
                                color: Colors.white,
                                size: 20.sp,
                              ),
                              SizedBox(width: 8.w),
                              reausabletext(
                                isNoPlan
                                    ? context.l10n.walkie_chooseAPlan
                                    : context.l10n.walkie_upgradeToTeamPlan,
                                fontsize: 15.sp,
                                fontfamily: FontFamily.interSemiBold,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      TextButton(
                        onPressed: () => Get.back(),
                        child: reausabletext(
                          context.l10n.walkie_maybeLater,
                          fontsize: 13.sp,
                          color: const Color(0xFF9CA3AF),
                          fontfamily: FontFamily.interMedium,
                        ),
                      ),
                      SizedBox(height: 6.h),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showEditAssignedMembersBottomSheet(BuildContext context) {
    final TextEditingController sheetSearchController = TextEditingController();
    final ScrollController sheetScrollController = ScrollController();
    final RxString sheetQuery = ''.obs;

    sheetScrollController.addListener(() {
      if (sheetScrollController.hasClients &&
          sheetScrollController.position.pixels >=
              sheetScrollController.position.maxScrollExtent - 200) {
        if (_hasNextMemberPage.value &&
            !_isLoadingMoreMembers.value &&
            !isMembersLoading.value) {
          fetchMembersFromApi(loadMore: true);
        }
      }
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        final double viewInsetsBottom = mediaQuery.viewInsets.bottom;
        final double maxHeight = ((mediaQuery.size.height - viewInsetsBottom) * 0.88)
            .clamp(240.0, mediaQuery.size.height * 0.88);

        return AnimatedPadding(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                constraints: BoxConstraints(maxHeight: maxHeight),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
                ),
                child: Column(
            children: [
              Center(
                child: Container(
                  margin: EdgeInsets.only(top: 12.h, bottom: 12.h),
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFB4B7CC),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          reausabletext(
                            context.l10n.walkie_editAssignedMembers,
                            fontsize: 18.sp,
                            fontfamily: FontFamily.interBold,
                            color: const Color(0xFF1E1B4B),
                          ),
                          SizedBox(height: 4.h),
                          Obx(
                            () => reausabletext(
                              hasNoPlan.value
                                  ? context.l10n.walkie_noPlanSubscribeAssign
                                  : (isIndividualPlan.value
                                      ? context.l10n.walkie_individualSelfOnlyUpgrade
                                      : (maxAllowedSeats.value > 0
                                          ? context.l10n.walkie_canAssignUpTo(maxAllowedSeats.value)
                                          : context.l10n.walkie_assignMembersToCommunicate)),
                              fontsize: 12.sp,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Obx(
                      () {
                        if (hasNoPlan.value) {
                          return GestureDetector(
                            onTap: () {
                              _showUpgradePrompt(
                                  context: context, isNoPlan: true);
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 10.w, vertical: 5.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F2),
                                borderRadius: BorderRadius.circular(20.r),
                                border:
                                    Border.all(color: const Color(0xFFFECDD3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock_outline_rounded,
                                      size: 13.sp,
                                      color: const Color(0xFFE11D48)),
                                  SizedBox(width: 4.w),
                                  reausabletext(
                                    context.l10n.walkie_getPlan,
                                    fontsize: 11.sp,
                                    fontfamily: FontFamily.interSemiBold,
                                    color: const Color(0xFFE11D48),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        if (isIndividualPlan.value) {
                          return GestureDetector(
                            onTap: () {
                              _showUpgradePrompt(
                                  context: context, isNoPlan: false);
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 10.w, vertical: 5.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F0FF),
                                borderRadius: BorderRadius.circular(20.r),
                                border:
                                    Border.all(color: const Color(0xFFDDD6FE)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GoldenCrownBadge(size: 13.sp),
                                  SizedBox(width: 4.w),
                                  reausabletext(
                                    context.l10n.walkie_individualSelectedCount(assignedMembers.length),
                                    fontsize: 11.sp,
                                    fontfamily: FontFamily.interSemiBold,
                                    color: const Color(0xFF5B4DFF),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            reausabletext(
                              "${assignedMembers.length}/${maxAllowedSeats.value > 0 ? maxAllowedSeats.value : 5}",
                              fontsize: 18.sp,
                              fontfamily: FontFamily.interBold,
                              color: const Color(0xFF5B4DFF),
                            ),
                            reausabletext(
                              context.l10n.walkie_selected,
                              fontsize: 11.sp,
                              color: const Color(0xFF6B7280),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),

              // Basic Plan Details Banner
              Padding(
                padding: EdgeInsets.only(left: 20.w, right: 20.w, top: 12.h),
                child: Obx(() {
                  final bool noPlan = hasNoPlan.value;
                  final bool isIndiv = isIndividualPlan.value;
                  final bool hasTeam = hasTeamPlan.value;
                  final bool started = teamHasStarted.value;

                  String title = planTitleName.value.isNotEmpty
                      ? planTitleName.value
                      : (hasTeam
                          ? context.l10n.walkie_teamPlan
                          : (isIndiv
                              ? context.l10n.walkie_individualPlan
                              : context.l10n.walkie_noActivePlan));
                  if (!hasTeam && isIndiv) {
                    title = context.l10n.walkie_teamPlanRequired;
                  }

                  final int totalSeats = maxAllowedSeats.value > 0
                      ? maxAllowedSeats.value
                      : (isIndiv ? 1 : 0);
                  final int assignedCount = assignedMembers.length;
                  final int remainingSeats =
                      (totalSeats - assignedCount).clamp(0, totalSeats);

                  String subtitle = "";
                  if (noPlan) {
                    subtitle =
                        context.l10n.walkie_purchaseTeamPlanToAssign;
                  } else if (isIndiv) {
                    subtitle =
                        context.l10n.walkie_individualActiveUpgrade;
                  } else if (hasTeam && !started) {
                    subtitle =
                        "${context.l10n.walkie_seatsSummary(totalSeats, assignedCount, remainingSeats)}\n${context.l10n.walkie_planStartsOnFirstAssign}";
                  } else {
                    subtitle =
                        context.l10n.walkie_seatsSummary(totalSeats, assignedCount, remainingSeats);
                  }

                  return Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: (noPlan || (!hasTeam && isIndiv))
                            ? [
                                const Color(0xFFFFF1F2),
                                const Color(0xFFFFE4E6)
                              ]
                            : [
                                const Color(0xFFF5F3FF),
                                const Color(0xFFEDE9FE)
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: (noPlan || (!hasTeam && isIndiv))
                            ? const Color(0xFFFECDD3)
                            : const Color(0xFFDDD6FE),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36.w,
                          height: 36.w,
                          decoration: BoxDecoration(
                            color: (noPlan || (!hasTeam && isIndiv))
                                ? const Color(0xFFE11D48)
                                : const Color(0xFF5B4DFF),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: (noPlan || (!hasTeam && isIndiv))
                              ? Icon(
                                  Icons.lock_outline_rounded,
                                  color: Colors.white,
                                  size: 18.sp,
                                )
                              : Center(child: GoldenCrownBadge(size: 18.sp)),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        fontFamily: FontFamily.interBold,
                                        color: const Color(0xFF1E1B4B),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (hasTeam && started)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 6.w, vertical: 2.h),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFDF5),
                                        borderRadius:
                                            BorderRadius.circular(10.r),
                                        border: Border.all(
                                            color: const Color(0xFFA7F3D0),
                                            width: 0.6),
                                      ),
                                      child: Text(
                                        context.l10n.walkie_activeBadge,
                                        style: TextStyle(
                                          fontSize: 9.sp,
                                          fontFamily: FontFamily.interBold,
                                          color: const Color(0xFF047857),
                                        ),
                                      ),
                                    )
                                  else if (hasTeam && !started)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 6.w, vertical: 2.h),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF0FDF4),
                                        borderRadius:
                                            BorderRadius.circular(10.r),
                                        border: Border.all(
                                            color: const Color(0xFFBBF7D0),
                                            width: 0.6),
                                      ),
                                      child: Text(
                                        context.l10n.walkie_ready,
                                        style: TextStyle(
                                          fontSize: 9.sp,
                                          fontFamily: FontFamily.interBold,
                                          color: const Color(0xFF15803D),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontFamily: FontFamily.interRegular,
                                  color: const Color(0xFF6B7280),
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),

              Padding(
                padding: EdgeInsets.only(left: 20.w, right: 20.w, top: 10.h),
                child: Container(
                  height: 44.h,
                  padding: EdgeInsets.symmetric(horizontal: 12.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search,
                        size: 20.sp,
                        color: const Color(0xFF6B4DFF),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: TextField(
                          controller: sheetSearchController,
                          onChanged: (val) => sheetQuery.value = val,
                          decoration: InputDecoration(
                            hintText: context.l10n.walkie_searchMembers,
                            hintStyle: TextStyle(
                              fontSize: 13.sp,
                              color: const Color(0xFF9E9E9E),
                              fontFamily: FontFamily.interRegular,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      Obx(() => sheetQuery.value.isNotEmpty
                          ? GestureDetector(
                              onTap: () {
                                sheetSearchController.clear();
                                sheetQuery.value = '';
                              },
                              child: Icon(
                                Icons.close,
                                size: 18.sp,
                                color: Colors.grey,
                              ),
                            )
                          : const SizedBox.shrink()),
                    ],
                  ),
                ),
              ),
              // Clean UI: No error/warning banners shown here
              const SizedBox.shrink(),
              Expanded(
                child: Obx(() {
                  if (isMembersLoading.value &&
                      assignedMembers.isEmpty &&
                      availableMembers.isEmpty) {
                    return _buildMembersSkeleton();
                  }

                  final q = sheetQuery.value.trim().toLowerCase();
                  final assignedList = assignedMembers.where((m) {
                    if (q.isEmpty) return true;
                    return m.name.toLowerCase().contains(q) ||
                        m.role.toLowerCase().contains(q);
                  }).toList();

                  final availableList = availableMembers.where((m) {
                    if (q.isEmpty) return true;
                    return m.name.toLowerCase().contains(q) ||
                        m.role.toLowerCase().contains(q);
                  }).toList();

                  if (assignedList.isEmpty && availableList.isEmpty) {
                    final bool isOffline = membersError.value.isNotEmpty &&
                        (membersError.value ==
                                context.l10n.walkiePlan_noInternetCheckNetwork ||
                            membersError.value
                                .toLowerCase()
                                .contains("internet") ||
                            membersError.value
                                .toLowerCase()
                                .contains("network"));

                    return Padding(
                      padding: EdgeInsets.symmetric(
                          vertical: 36.h, horizontal: 20.w),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.all(16.r),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF0EFFF),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isOffline
                                    ? Icons.wifi_off_rounded
                                    : (sheetQuery.value.isNotEmpty
                                        ? Icons.search_off_rounded
                                        : Icons.people_outline_rounded),
                                color: const Color(0xFF6B4DFF),
                                size: 32.sp,
                              ),
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              isOffline
                                  ? context.l10n.common_noInternet
                                  : (sheetQuery.value.isNotEmpty
                                      ? context.l10n.walkie_noMembersMatch
                                      : context.l10n.walkie_noMembersFoundTitle),
                              style: TextStyle(
                                color: const Color(0xFF1E1B4B),
                                fontSize: 15.sp,
                                fontFamily: FontFamily.interBold,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              isOffline
                                  ? context.l10n.walkie_checkNetworkTryAgain
                                  : (sheetQuery.value.isNotEmpty
                                      ? context.l10n.walkie_noMembersMatchQuery(sheetQuery.value)
                                      : context.l10n.walkie_noMembersToAssign),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: const Color(0xFF6B7280),
                                fontSize: 12.sp,
                                fontFamily: FontFamily.interRegular,
                              ),
                            ),
                            SizedBox(height: 16.h),
                            GestureDetector(
                              onTap: () => fetchMembersFromApi(),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 18.w, vertical: 8.h),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF5B4DFF),
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.refresh_rounded,
                                      color: Colors.white,
                                      size: 16.sp,
                                    ),
                                    SizedBox(width: 6.w),
                                    Text(
                                      context.l10n.common_retry,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.sp,
                                        fontFamily: FontFamily.interSemiBold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView(
                    controller: sheetScrollController,
                    padding:
                        EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: AutoFitText(
                              context.l10n.walkie_currentlyAssigned(assignedMembers.length),
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontSize: 14.sp,
                                color: const Color(0xFF1E1B4B),
                              ),
                            ),
                          ),
                          if (assignedMembers.isNotEmpty &&
                              !isIndividualPlan.value &&
                              canAssignMembers.value)
                            Flexible(
                              child: GestureDetector(
                                onTap: () {
                                  availableMembers.addAll(assignedMembers);
                                  assignedMembers.clear();
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.delete_outline_rounded,
                                      size: 16.sp,
                                      color: const Color(0xFF5B4DFF),
                                    ),
                                    SizedBox(width: 4.w),
                                    Flexible(
                                      child: AutoFitText(
                                        context.l10n.walkie_removeAll,
                                        style: TextStyle(
                                          fontFamily: FontFamily.interSemiBold,
                                          fontSize: 12.sp,
                                          color: const Color(0xFF5B4DFF),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      if (assignedList.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.h),
                          child: Text(
                            context.l10n.walkie_noMembersAssigned,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      else
                        ...assignedList.map((m) => _buildAssignedMemberTile(m)),
                      SizedBox(height: 16.h),
                      reausabletext(
                        context.l10n.walkie_availableMembers,
                        fontsize: 14.sp,
                        fontfamily: FontFamily.interBold,
                        color: const Color(0xFF1E1B4B),
                      ),
                      SizedBox(height: 8.h),
                      if (availableList.isEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.h),
                          child: Text(
                            context.l10n.walkie_noAvailableMembers,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      else
                        ...availableList
                            .map((m) => _buildAvailableMemberTile(m)),
                      Obx(() {
                        if (_isLoadingMoreMembers.value) {
                          return Padding(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            child: const Center(
                              child: CupertinoActivityIndicator(),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                  );
                }),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.only(
                      left: 20.w, right: 20.w, bottom: 16.h, top: 8.h),
                  child: Obx(() {
                    if (hasNoPlan.value) {
                      return SizedBox(
                        width: double.infinity,
                        height: 50.h,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5B4DFF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () {
                            Get.back();
                            Get.to(() => const WalkieTalkiePlanScreen(
                                  initialTabIndex: 0,
                                ));
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GoldenCrownBadge(size: 20.sp),
                              SizedBox(width: 8.w),
                              reausabletext(
                                context.l10n.walkie_chooseAPlan,
                                fontsize: 15.sp,
                                fontfamily: FontFamily.interSemiBold,
                                color: Colors.white,
                              ),
                              SizedBox(width: 6.w),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 18.sp,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (isIndividualPlan.value) {
                      return SizedBox(
                        width: double.infinity,
                        height: 50.h,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEA580C),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () {
                            Get.back();
                            Get.to(() => const WalkieTalkiePlanScreen(
                                  initialTabIndex: 1,
                                ));
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.groups_rounded,
                                size: 20.sp,
                                color: Colors.white,
                              ),
                              SizedBox(width: 8.w),
                              reausabletext(
                                context.l10n.walkie_upgradeTeamAssign,
                                fontsize: 14.5.sp,
                                fontfamily: FontFamily.interSemiBold,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return SizedBox(
                      width: double.infinity,
                      height: 50.h,
                      child: Obx(() {
                        final bool isSubmitting = isSubmittingMembers.value;
                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5B4DFF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            elevation: 0,
                          ),
                          onPressed: isSubmitting
                              ? null
                              : () => _submitAssignedMembers(),
                          child: isSubmitting
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CupertinoActivityIndicator(
                                      color: Colors.white,
                                      radius: 9.r,
                                    ),
                                    SizedBox(width: 8.w),
                                    Flexible(
                                      child: AutoFitText(
                                        context.l10n.walkie_updatingMembers,
                                        style: TextStyle(
                                          fontFamily: FontFamily.interSemiBold,
                                          fontSize: 15.sp,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: AutoFitText(
                                        context.l10n.walkie_updateMembers(assignedMembers.length, maxAllowedSeats.value),
                                        style: TextStyle(
                                          fontFamily: FontFamily.interSemiBold,
                                          fontSize: 15.sp,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18.sp,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                        );
                      }),
                    );
                  }),
                ),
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

  Widget _buildMembersSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
        children: [
          reausabletext(
            context.l10n.walkie_currentlyAssigned(2),
            fontsize: 14.sp,
            fontfamily: FontFamily.interBold,
            color: const Color(0xFF1E1B4B),
          ),
          SizedBox(height: 8.h),
          ...List.generate(
            2,
            (index) => _buildAssignedMemberTile(
              AssignedMemberItem(
                id: "sk_as_$index",
                name: "Loading Member Name",
                role: "Loading Role Title",
                imageUrl: "",
              ),
            ),
          ),
          SizedBox(height: 16.h),
          reausabletext(
            context.l10n.walkie_availableMembers,
            fontsize: 14.sp,
            fontfamily: FontFamily.interBold,
            color: const Color(0xFF1E1B4B),
          ),
          SizedBox(height: 8.h),
          ...List.generate(
            8,
            (index) => _buildAvailableMemberTile(
              AssignedMemberItem(
                id: "sk_av_$index",
                name: "Loading Member Name",
                role: "Loading Role Title",
                imageUrl: "",
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberAvatar(AssignedMemberItem member) {
    final bool hasValidUrl = member.imageUrl.isNotEmpty &&
        member.imageUrl.startsWith("http") &&
        member.imageUrl.toLowerCase() != "null";

    return ClipRRect(
      borderRadius: BorderRadius.circular(20.r),
      child: hasValidUrl
          ? CachedNetworkImage(
              imageUrl: member.imageUrl,
              width: 40.w,
              height: 40.w,
              fit: BoxFit.cover,
              placeholder: (context, url) => _avatarFallback(member.name),
              errorWidget: (context, url, error) =>
                  _avatarFallback(member.name),
            )
          : _avatarFallback(member.name),
    );
  }

  Widget _avatarFallback(String name) {
    return DefaultProfileAvatar(
      size: 40.w,
      iconSize: 22.sp,
      isCircle: false,
    );
  }

  Widget _buildAssignedMemberTile(AssignedMemberItem member) {
    return Obx(() {
      final bool isNoSub = hasNoPlan.value;
      final bool isIndiv = isIndividualPlan.value;
      final bool canRemove = member.canRemoveTeam && !isIndiv && !isNoSub;

      return Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          children: [
            _buildMemberAvatar(member),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  reausabletext(
                    member.name,
                    fontsize: 14.sp,
                    fontfamily: FontFamily.interSemiBold,
                    color: const Color(0xFF1E1B4B),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    member.isSubscribedByAdmin
                        ? context.l10n.walkie_assignedByYou
                        : (member.planName?.isNotEmpty == true
                            ? member.planName!
                            : context.l10n.walkie_activeMember),
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: const Color(0xFF6B7280),
                      fontFamily: FontFamily.interRegular,
                    ),
                  ),
                ],
              ),
            ),
            if (isIndiv || member.isSelfPurchased)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12.r),
                  border:
                      Border.all(color: const Color(0xFFBFDBFE), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_rounded,
                        size: 13.sp, color: const Color(0xFF1D4ED8)),
                    SizedBox(width: 4.w),
                    Text(
                      context.l10n.walkie_selfAccess,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        color: const Color(0xFF1D4ED8),
                        fontFamily: FontFamily.interSemiBold,
                      ),
                    ),
                  ],
                ),
              )
            else if (member.isPurchasedByOtherAdmin || !member.canRemoveTeam)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12.r),
                  border:
                      Border.all(color: const Color(0xFFFDE68A), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shield_outlined,
                        size: 13.sp, color: const Color(0xFFB45309)),
                    SizedBox(width: 4.w),
                    Text(
                      context.l10n.walkie_otherTeam,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        color: const Color(0xFFB45309),
                        fontFamily: FontFamily.interSemiBold,
                      ),
                    ),
                  ],
                ),
              )
            else
              GestureDetector(
                onTap: () {
                  if (isNoSub) {
                    _showUpgradePrompt(context: context, isNoPlan: true);
                  } else if (!canRemove) {
                    Utils().fluttertoast(
                        context.l10n.walkie_cannotRemoveOtherAdminSeat);
                  } else {
                    assignedMembers.remove(member);
                    availableMembers.insert(0, member);
                  }
                },
                child: Container(
                  width: 28.w,
                  height: 28.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFECEE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.remove_rounded,
                    size: 16.sp,
                    color: const Color(0xFFEF4444),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildAvailableMemberTile(AssignedMemberItem member) {
    return Obx(() {
      final bool isNoSub = hasNoPlan.value;
      final bool isIndiv = isIndividualPlan.value;
      final bool isTeamLimitReached = !isIndiv &&
          !isNoSub &&
          (assignedMembers.length >= maxAllowedSeats.value);

      return Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Row(
          children: [
            _buildMemberAvatar(member),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  reausabletext(
                    member.name,
                    fontsize: 14.sp,
                    fontfamily: FontFamily.interSemiBold,
                    color: const Color(0xFF1E1B4B),
                  ),
                  if (member.isSelfPurchased ||
                      member.existingAccessType == 'individual')
                    Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: Text(
                        context.l10n.walkie_individualSubscribedSelf,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: const Color(0xFF1D4ED8),
                          fontFamily: FontFamily.interRegular,
                        ),
                      ),
                    )
                  else if (member.isPurchasedByOtherAdmin ||
                      member.reason == 'assigned_by_another_team_owner')
                    Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: Text(
                        context.l10n.walkie_teamAssignedElsewhere,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: const Color(0xFFB45309),
                          fontFamily: FontFamily.interRegular,
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: Text(
                        member.hasExistingAccess
                            ? context.l10n.walkie_activeAccess
                            : context.l10n.walkie_noActivePlan,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: const Color(0xFF6B7280),
                          fontFamily: FontFamily.interRegular,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (member.isSelfPurchased ||
                member.existingAccessType == 'individual')
              // User has already purchased plan by herself -> No Add option visible
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12.r),
                  border:
                      Border.all(color: const Color(0xFFBFDBFE), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_rounded,
                        size: 12.sp, color: const Color(0xFF1D4ED8)),
                    SizedBox(width: 3.w),
                    Text(
                      context.l10n.walkie_selfPlan,
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: const Color(0xFF1D4ED8),
                        fontFamily: FontFamily.interSemiBold,
                      ),
                    ),
                  ],
                ),
              )
            else if (member.isPurchasedByOtherAdmin ||
                member.reason == 'assigned_by_another_team_owner')
              // Plan purchased by someone else -> Current user cannot Add/Remove
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12.r),
                  border:
                      Border.all(color: const Color(0xFFFDE68A), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shield_outlined,
                        size: 12.sp, color: const Color(0xFFB45309)),
                    SizedBox(width: 3.w),
                    Text(
                      context.l10n.walkie_otherTeam,
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: const Color(0xFFB45309),
                        fontFamily: FontFamily.interSemiBold,
                      ),
                    ),
                  ],
                ),
              )
            else if (isIndiv || !hasTeamPlan.value || !canManageMembers.value)
              // Admin has Individual Plan / No Team Plan -> Show Team Plan lock prompt
              GestureDetector(
                onTap: () {
                  _showUpgradePrompt(
                      context: context, isNoPlan: !isIndiv && isNoSub);
                },
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: isIndiv
                        ? const Color(0xFFFFF7ED)
                        : const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isIndiv
                          ? const Color(0xFFFFEDD5)
                          : const Color(0xFFFECDD3),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 12.sp,
                          color: isIndiv
                              ? const Color(0xFFEA580C)
                              : const Color(0xFFE11D48)),
                      SizedBox(width: 3.w),
                      Text(
                        isIndiv ? context.l10n.walkie_teamPlan : context.l10n.walkie_getPlan,
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: isIndiv
                              ? const Color(0xFFEA580C)
                              : const Color(0xFFE11D48),
                          fontFamily: FontFamily.interSemiBold,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (!member.canAssignTeamSeat)
              // Member is not assignable according to backend
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12.r),
                  border:
                      Border.all(color: const Color(0xFFE5E7EB), width: 0.8),
                ),
                child: Text(
                  context.l10n.walkie_unavailable,
                  style: TextStyle(
                    fontSize: 10.sp,
                    color: const Color(0xFF9CA3AF),
                    fontFamily: FontFamily.interMedium,
                  ),
                ),
              )
            else
              // Eligible member -> Add (+) button
              GestureDetector(
                onTap: () {
                  if (isTeamLimitReached) {
                    _showUpgradePrompt(context: context, isNoPlan: false);
                  } else {
                    availableMembers.remove(member);
                    assignedMembers.add(member);
                  }
                },
                child: Container(
                  width: 28.w,
                  height: 28.w,
                  decoration: BoxDecoration(
                    color: isTeamLimitReached
                        ? const Color(0xFFF3F4F6)
                        : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isTeamLimitReached
                          ? const Color(0xFFD1D5DB)
                          : const Color(0xFF6B4DFF),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 18.sp,
                    color: isTeamLimitReached
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF6B4DFF),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Future<void> _submitAssignedMembers() async {
    final int? subId = activeSubscriptionId.value;
    if (subId == null) {
      Utils().fluttertoast(appL10n.walkie_noTeamSubscription);
      return;
    }

    if (!hasTeamPlan.value || !canManageMembers.value) {
      Utils().fluttertoast(appL10n.walkie_teamPlanRequiredToAssign);
      return;
    }

    if (assignedMembers.isEmpty) {
      Utils().fluttertoast(appL10n.walkie_selectAtLeastOne);
      return;
    }

    final List<int> targetUserIds = assignedMembers
        .map((m) => int.tryParse(m.id))
        .whereType<int>()
        .toList();

    final List<int> replaceUserIds = _initialAssignedMemberIds
        .where((id) => !targetUserIds.contains(id))
        .toList();

    if (targetUserIds.isEmpty) {
      Utils().fluttertoast(appL10n.walkie_noValidMembers);
      return;
    }

    try {
      isSubmittingMembers.value = true;
      final res = await WalkiePlanRepo.updateMemberSubscription(
        subscriptionId: subId,
        targetUserIds: targetUserIds,
        replaceUserIds: replaceUserIds.isNotEmpty ? replaceUserIds : null,
      );

      if (res.status == true) {
        final msg = res.message;
        Utils().fluttertoast((msg != null && msg.isNotEmpty)
            ? msg
            : appL10n.walkie_membersUpdated);
        Get.back();
        await fetchMembersFromApi();
        if (Get.isRegistered<WalkieTalkieTrialController>()) {
          Get.find<WalkieTalkieTrialController>().fetchOverview(refresh: true);
        }
      } else {
        final msg = res.message;
        Utils().fluttertoast((msg != null && msg.isNotEmpty)
            ? msg
            : appL10n.walkie_membersUpdateFailed);
        await fetchMembersFromApi();
      }
    } catch (e) {
      AppLog.d("❌ [Walkie] Error submitting member subscriptions: $e");
      final String errStr = e.toString();
      if (errStr.contains("409") || errStr.toLowerCase().contains("seat")) {
        Utils().fluttertoast(appL10n.walkie_noSeatsRefreshing);
      } else {
        Utils().fluttertoast(appL10n.walkie_errorWithDetails(errStr));
      }
      await fetchMembersFromApi();
    } finally {
      isSubmittingMembers.value = false;
    }
  }
}

class _GroupCardSkeleton extends StatelessWidget {
  const _GroupCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 16.h),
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
      child: Row(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Group name placeholder",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interSemiBold,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  "Members placeholder",
                  style: TextStyle(fontSize: 11.sp),
                ),
              ],
            ),
          ),
          Container(width: 40.w, height: 24.h, color: Colors.grey.shade200),
          SizedBox(width: 8.w),
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.shade200,
            ),
          ),
        ],
      ),
    );
  }
}

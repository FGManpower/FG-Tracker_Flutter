import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/Data/Services/connected_members_helper.dart';
import 'package:fgtracker/app/Model/group_call_participant.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

class GroupParticipantsSheetController extends GetxController {
  GroupParticipantsSheetController(this.callController);

  final GroupCallingController callController;

  final RxBool isLoading = false.obs;
  final RxList<GroupCallParticipant> inCallList = <GroupCallParticipant>[].obs;
  final RxList<GroupCallParticipant> notInCallList =
      <GroupCallParticipant>[].obs;
  final RxSet<String> ringingParticipantUserIds = <String>{}.obs;
  final RxList<ConnectedMemberCandidate> _connectedFallbacks =
      <ConnectedMemberCandidate>[].obs;

  Worker? _socketWorker;

  static final Set<String> _apiLoadedGroupIds = <String>{};

  bool get _shouldLoadConnectedMembers {
    final gid = callController.groupId.trim();
    final cid = (callController.callId ?? '').trim();
    return callController.isDirectGroupCall ||
        callController.isEscalated ||
        gid.isEmpty ||
        gid.startsWith('direct_') ||
        (cid.isNotEmpty && gid == cid) ||
        callController.memberData.isEmpty;
  }

  @override
  void onInit() {
    super.onInit();

    _socketWorker = ever(callController.participantsUiTick, (_) {
      filterParticipants();
    });

    bootstrapMembers();
  }

  @override
  void onClose() {
    _socketWorker?.dispose();
    _socketWorker = null;
    super.onClose();
  }

  Future<void> bootstrapMembers() async {
    final groupId = callController.groupId.trim();
    final cid = (callController.callId ?? '').trim();
    final bool hasRealGroup = groupId.isNotEmpty &&
        !callController.isDirectGroupCall &&
        !callController.isEscalated &&
        !groupId.startsWith('direct_') &&
        !(cid.isNotEmpty && groupId == cid);

    if (hasRealGroup &&
        callController.memberData.isEmpty &&
        !_apiLoadedGroupIds.contains(groupId)) {
      isLoading.value = true;
      try {
        final res = await GroupRepo.getMemberData(groupId);
        if (res.status == true) {
          callController.memberData.assignAll(res.memberData ?? []);
          _apiLoadedGroupIds.add(groupId);
        }
      } catch (_) {
      } finally {
        isLoading.value = false;
      }
    }

    if (_shouldLoadConnectedMembers) {
      final cached = ConnectedMembersHelper.getCachedCandidates();
      if (cached.isNotEmpty) {
        _connectedFallbacks.assignAll(cached);
        filterParticipants();
      }
      isLoading.value = _connectedFallbacks.isEmpty;
      try {
        final result = await ConnectedMembersHelper.fetchConnectedMembers(
          requestContactPermission: false,
        );
        if (result.candidates.isNotEmpty) {
          _connectedFallbacks.assignAll(result.candidates);
        }
      } catch (_) {
      } finally {
        isLoading.value = false;
      }
    }

    filterParticipants();
  }

  void filterParticipants() {
    final myUserId = Global.storageServices.get(PrefConst.userId)?.toString();

    final activeIds = <String>{
      ...callController.activeParticipants.map((e) => e.userId),
      ...callController.sheetInCallParticipants.map((e) => e.userId),
    };
    if (myUserId != null && myUserId.isNotEmpty) {
      activeIds.add(myUserId);
    }

    final apiMembers = callController.memberData.toList();
    final newInCall = <GroupCallParticipant>[];
    final newNotInCall = <GroupCallParticipant>[];
    final seen = <String>{};

    for (final member in apiMembers) {
      final uid = (member.userId ?? member.id)?.toString() ?? '';
      if (uid.isEmpty || !seen.add(uid)) continue;

      final isInCall = activeIds.contains(uid);

      if (isInCall) {
        final live = callController.activeParticipants
                .firstWhereOrNull((e) => e.userId == uid) ??
            callController.sheetInCallParticipants
                .firstWhereOrNull((e) => e.userId == uid);

        newInCall.add(
          live ??
              GroupCallParticipant(
                userId: uid,
                name: member.name ?? appL10n.call_user,
                profileImage: member.profileImage,
                isLocal: uid == myUserId,
                videoOn: false,
                connected: true,
              ),
        );
      } else {
        newNotInCall.add(
          GroupCallParticipant(
            userId: uid,
            name: member.name ?? appL10n.call_user,
            profileImage: member.profileImage,
            isLocal: false,
            videoOn: false,
            connected: false,
          ),
        );
      }
    }

    for (final candidate in _connectedFallbacks) {
      final uid = candidate.userId.trim();
      if (uid.isEmpty || !seen.add(uid)) continue;
      if (activeIds.contains(uid)) continue;
      final avatar = candidate.avatar.trim();
      newNotInCall.add(
        GroupCallParticipant(
          userId: uid,
          name: candidate.displayName,
          profileImage: avatar.isEmpty ? null : avatar,
          isLocal: false,
          videoOn: false,
          connected: false,
        ),
      );
    }

    for (final live in callController.activeParticipants) {
      if (seen.add(live.userId)) {
        newInCall.add(live);
      }
    }

    newInCall.sort((a, b) {
      if (a.isLocal != b.isLocal) return a.isLocal ? -1 : 1;
      return (a.name ?? '').compareTo(b.name ?? '');
    });
    newNotInCall.sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));

    ringingParticipantUserIds.removeWhere((uid) {
      if (activeIds.contains(uid)) return true;
      final st = Socket_GroupCallService.instance.participantStatus[uid]?.toLowerCase() ?? '';
      return st == 'rejected' || st == 'missed' || st == 'left' || st == 'accepted';
    });

    inCallList.assignAll(newInCall);
    notInCallList.assignAll(newNotInCall);
  }

  void notify(GroupCallParticipant participant) {
    ringingParticipantUserIds.add(participant.userId);
    callController.notifyParticipant(
      participant,
      onFailure: () => ringingParticipantUserIds.remove(participant.userId),
    );
  }

  static void clearApiCacheFor(String groupId) {
    _apiLoadedGroupIds.remove(groupId);
  }
}
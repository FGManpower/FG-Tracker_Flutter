import 'dart:developer';

import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/GetMessageRepo.dart';
import 'package:fgtracker/app/Model/LocationDataRes.dart';
import 'package:get/get.dart';

class ParentDashboardController extends GetxController {
  late final String groupId;
  late final String groupName;

  // Kept for compatibility with any existing dashboard consumers.
  final RxInt selectedMonitoringTab = 0.obs;
  final RxInt usageRange = 0.obs;
  final RxInt selectedChildIndex = 0.obs;
  final RxBool isAudioLive = false.obs;
  final RxDouble parentVolume = 0.75.obs;
  final RxBool isLoading = false.obs;

  final RxList<LocationData> groupMembers = <LocationData>[].obs;
  final RxList<DashboardChild> children = <DashboardChild>[].obs;
  final RxBool isLoadingMembers = false.obs;
  final RxString membersError = ''.obs;
  final RxBool isNetworkOrServerError = false.obs;

  int _membersRequestId = 0;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    final arguments = args is Map ? args : null;

    groupId = arguments?['groupId']?.toString() ?? '';
    groupName = arguments?['groupName']?.toString() ??
        'Family - KidSafe Group';

    if (groupId.isNotEmpty) {
      getGroupMembers();
    } else {
      membersError.value = 'Invalid group ID.';
    }
  }

  DashboardChild? get selectedChild {
    if (children.isEmpty) return null;
    final index = selectedChildIndex.value;
    if (index < 0 || index >= children.length) return children.first;
    return children[index];
  }

  void selectChild(int index) {
    if (index < 0 || index >= children.length) return;
    // Intentionally do not reset the monitoring tab on child change.
    selectedChildIndex.value = index;
  }

  void changeMonitoringTab(int index) {
    selectedMonitoringTab.value = index;
  }

  void changeUsageRange(int index) => usageRange.value = index;
  void toggleAudioSession() => isAudioLive.toggle();

  void setParentVolume(double value) {
    parentVolume.value = value.clamp(0.0, 1.0).toDouble();
  }

  void addChild() {
    Get.snackbar(
      'Add Child',
      'Child invitation flow will open here.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> getGroupMembers() async {
    final parsedGroupId = int.tryParse(groupId);
    if (parsedGroupId == null || parsedGroupId <= 0) {
      membersError.value = 'Invalid group ID.';
      isNetworkOrServerError.value = false;
      return;
    }

    final currentUserId = Global.storageServices
        .get(PrefConst.userId)
        ?.toString();
    if (currentUserId == null || currentUserId.isEmpty) {
      membersError.value = 'Unable to identify the signed-in user.';
      isNetworkOrServerError.value = false;
      return;
    }

    final requestId = ++_membersRequestId;
    final selectedUserId = selectedChild?.userId;
    isLoadingMembers.value = true;
    membersError.value = '';
    isNetworkOrServerError.value = false;

    try {
      final result = await MessageRepo.getGroupMembers(
        groupId: parsedGroupId,
      );
      if (isClosed || requestId != _membersRequestId) return;

      if (result.status != true) {
        membersError.value = 'Unable to load group members.';
        return;
      }

      final members = result.locations ?? <LocationData>[];
      groupMembers.assignAll(members);

      final seenUserIds = <String>{};
      final updatedChildren = <DashboardChild>[];
      for (final member in members) {
        final userId = member.userId?.toString().trim() ?? '';
        if (userId.isEmpty ||
            userId == currentUserId ||
            !seenUserIds.add(userId)) {
          continue;
        }

        updatedChildren.add(
          DashboardChild(
            userId: userId,
            name: _displayName(member.name),
            isOnline: _parseBool(member.isOnline),
            batteryPercent: _parseBattery(member.battery),
          ),
        );
      }

      children.assignAll(updatedChildren);
      if (updatedChildren.isEmpty) {
        selectedChildIndex.value = 0;
        return;
      }

      final previousIndex = updatedChildren.indexWhere(
            (child) => child.userId == selectedUserId,
      );
      selectedChildIndex.value = previousIndex >= 0 ? previousIndex : 0;
    } catch (e, stackTrace) {
      if (isClosed || requestId != _membersRequestId) return;
      log('Unable to fetch group members', error: e, stackTrace: stackTrace);

      if (e is HttpGetException) {
        membersError.value = e.message;
        isNetworkOrServerError.value = e.isNetworkOrServer;
      } else {
        membersError.value =
        'Unable to load group members. Please try again.';
      }
    } finally {
      if (!isClosed && requestId == _membersRequestId) {
        isLoadingMembers.value = false;
      }
    }
  }

  String _displayName(dynamic value) {
    final name = value?.toString().trim() ?? '';
    return name.isEmpty ? 'Group member' : name;
  }

  bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final text = value?.toString().trim().toLowerCase();
    return text == 'true' || text == '1';
  }

  int? _parseBattery(dynamic value) {
    final parsed = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');
    if (parsed == null || parsed < 0 || parsed > 100) return null;
    return parsed;
  }

  @override
  void onClose() {
    _membersRequestId++;
    super.onClose();
  }
}

class DashboardChild {
  final String userId;
  final String name;
  final bool isOnline;
  final int? batteryPercent;

  const DashboardChild({
    required this.userId,
    required this.name,
    required this.isOnline,
    this.batteryPercent,
  });

  DashboardChild copyWith({
    String? name,
    bool? isOnline,
    int? batteryPercent,
  }) {
    return DashboardChild(
      userId: userId,
      name: name ?? this.name,
      isOnline: isOnline ?? this.isOnline,
      batteryPercent: batteryPercent ?? this.batteryPercent,
    );
  }
}

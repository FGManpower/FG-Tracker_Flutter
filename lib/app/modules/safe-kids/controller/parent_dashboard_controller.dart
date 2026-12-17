import 'dart:developer';

import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/GetMessageRepo.dart';
import 'package:fgtracker/app/Model/LocationDataRes.dart';
import 'package:get/get.dart';

class ParentDashboardController extends GetxController {
  late final String groupId;
  late final String groupName;

  final RxInt selectedMonitoringTab = 0.obs;
  final RxInt usageRange = 0.obs;
  final RxInt selectedChildIndex = 0.obs;

  final RxBool isAudioLive = false.obs;
  final RxDouble parentVolume = 0.75.obs;
  final RxBool isLoading = false.obs;

  // Members returned from the API.
  final RxList<LocationData> groupMembers = <LocationData>[].obs;

  // Members displayed in the dashboard selector.
  final RxList<DashboardChild> children = <DashboardChild>[].obs;

  final RxBool isLoadingMembers = false.obs;
  final RxString membersError = ''.obs;

  // Prevent an older response from overwriting a newer refresh.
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
    }
  }

  @override
  void onReady() {
    super.onReady();

  }

  /// Null when no selectable group member exists.
  DashboardChild? get selectedChild {
    if (children.isEmpty) return null;

    final index = selectedChildIndex.value;

    if (index < 0 || index >= children.length) {
      return children.first;
    }

    return children[index];
  }

  void selectChild(int index) {
    if (index < 0 || index >= children.length) return;

    selectedChildIndex.value = index;
  }

  void changeMonitoringTab(int index) {
    selectedMonitoringTab.value = index;
  }

  void changeUsageRange(int index) {
    usageRange.value = index;
  }

  void toggleAudioSession() {
    isAudioLive.value = !isAudioLive.value;
  }

  void setParentVolume(double value) {
    parentVolume.value = value.clamp(0.0, 1.0);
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
      return;
    }

    final currentUserId = Global.storageServices
        .get(PrefConst.userId)
        ?.toString();

    if (currentUserId == null || currentUserId.isEmpty) {
      membersError.value = 'Unable to identify the signed-in user.';
      return;
    }

    final requestId = ++_membersRequestId;
    final selectedUserId = selectedChild?.userId;

    isLoadingMembers.value = true;
    membersError.value = '';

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

        // Exclude invalid IDs, the signed-in user and duplicates.
        if (userId.isEmpty ||
            userId == currentUserId ||
            !seenUserIds.add(userId)) {
          continue;
        }

        // TODO: When the API returns a reliable child flag or role,
        // filter here. A non-admin group member is not necessarily a child.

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

      // Keep the same selection after refresh when possible.
      final previousIndex = updatedChildren.indexWhere(
            (child) => child.userId == selectedUserId,
      );

      selectedChildIndex.value =
      previousIndex >= 0 ? previousIndex : 0;
    } catch (e, stackTrace) {
      if (isClosed || requestId != _membersRequestId) return;

      // Avoid logging location or personal data.
      log(
        'Unable to fetch group members',
        error: e,
        stackTrace: stackTrace,
      );

      membersError.value =
      'Unable to load group members. Please try again.';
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

    if (parsed == null || parsed < 0 || parsed > 100) {
      return null;
    }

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
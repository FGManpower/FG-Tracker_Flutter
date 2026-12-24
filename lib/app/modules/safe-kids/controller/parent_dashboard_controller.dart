import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/GetMessageRepo.dart';
import 'package:fgtracker/app/Model/LocationDataRes.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import '../../../routes/app_pages.dart';

class ParentDashboardController extends GetxController {
  RxBool memberDataLoading = false.obs;
  var groupMembers = <LocationData>[].obs;
  var children = <DashboardChild>[].obs;
  var responseError = "".obs;

  final RxInt selectedMonitoringTab = 0.obs;
  final RxInt usageRange = 0.obs;
  final RxInt selectedChildIndex = 0.obs;
  final RxBool isAudioLive = false.obs;
  final RxDouble parentVolume = 0.75.obs;
  final RxBool isLoading = false.obs;

  Map<String, dynamic>? arguments = Get.arguments;

  String get groupId => arguments?['groupId']?.toString() ?? '';

  String get groupName =>
      arguments?['groupName']?.toString() ?? 'Family - KidSafe Group';

  String get groupCode => arguments?['groupCode']?.toString() ?? '';

  @override
  void onInit() {
    super.onInit();
    getGroupMembers(arguments?['groupId']);
  }

  DashboardChild? get selectedChild {
    if (children.isEmpty) return null;
    final index = selectedChildIndex.value;
    if (index < 0 || index >= children.length) return children.first;
    return children[index];
  }

  void selectChild(int index) {
    if (index < 0 || index >= children.length) return;

    selectedChildIndex.value = index;

    debugPrint(
      '[SAFE KID] Selected child: ${selectedChild?.name}',
    );

    debugPrint(
      '[SAFE KID] Selected childId: ${selectedChild?.userId}',
    );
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
    debugPrint('AddChild → groupId:[$groupId] groupCode:[$groupCode]');

    Get.toNamed(
      Routes.safeKidBindingScreen,
      arguments: {
        "groupId": groupId,
        "groupName": groupName,
        "groupCode": groupCode,
      },
    );
  }

  Future<void> getGroupMembers(dynamic groupId) async {
    try {
      memberDataLoading.value = true;

      final parsedGroupId = int.tryParse(groupId?.toString() ?? '');
      if (parsedGroupId == null || parsedGroupId <= 0) {
        responseError.value = 'Invalid group ID.';
        return;
      }

      final result = await MessageRepo.getGroupMembers(
        groupId: parsedGroupId,
      );

      if (result.status == true) {
        String myUserId =
            Global.storageServices.get(PrefConst.userId).toString();

        final members = result.locations ?? <LocationData>[];
        groupMembers.assignAll(members);

        final selectedUserId = selectedChild?.userId;
        final seenUserIds = <String>{};
        final updatedChildren = <DashboardChild>[];

        for (final member in members) {
          final userId = member.userId?.toString().trim() ?? '';
          if (userId.isEmpty ||
              userId == myUserId ||
              !seenUserIds.add(userId)) {
            continue;
          }

          updatedChildren.add(
            DashboardChild(
                userId: userId,
                name: _displayName(member.name),
                isOnline: _parseBool(member.isOnline),
                batteryPercent: _parseBattery(member.battery),
                deviceId: member.mobileDeviceId.toString()),
          );
        }

        children.assignAll(updatedChildren);

        if (updatedChildren.isEmpty) {
          selectedChildIndex.value = 0;
        } else {
          final previousIndex = updatedChildren.indexWhere(
            (child) => child.userId == selectedUserId,
          );
          selectedChildIndex.value = previousIndex >= 0 ? previousIndex : 0;
        }

        responseError.value = "";
      } else {
        responseError.value = result.message.toString();
      }
    } catch (e) {
      responseError.value = e.toString();
    } finally {
      memberDataLoading.value = false;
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
    final parsed =
        value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
    if (parsed == null || parsed < 0 || parsed > 100) return null;
    return parsed;
  }
}

class DashboardChild {
  final String userId;
  final String name;
  final bool isOnline;
  final int? batteryPercent;
  final dynamic deviceId;

  const DashboardChild({
    required this.userId,
    required this.name,
    required this.isOnline,
    this.batteryPercent,
    this.deviceId,
  });

  DashboardChild copyWith({
    String? name,
    bool? isOnline,
    int? batteryPercent,
    dynamic deviceId,
  }) {
    return DashboardChild(
      userId: userId,
      name: name ?? this.name,
      isOnline: isOnline ?? this.isOnline,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      deviceId: deviceId ?? this.deviceId,
    );
  }
}

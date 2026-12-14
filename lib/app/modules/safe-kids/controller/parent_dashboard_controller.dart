
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ParentDashboardController extends GetxController {
  late final String groupId;
  late final String groupName;

  static const String testingChildId = '19';

  // ─────────────────────────────────────────────
  // DASHBOARD STATE
  // ─────────────────────────────────────────────

  final RxInt selectedMonitoringTab = 0.obs;
  final RxInt usageRange = 0.obs;
  final RxInt selectedChildIndex = 0.obs;

  final RxBool isAudioLive = false.obs;
  final RxDouble parentVolume = 0.75.obs;
  final RxBool isLoading = false.obs;

  // ─────────────────────────────────────────────
  // CHILD LIST
  // ─────────────────────────────────────────────

  final RxList<DashboardChild> children = <DashboardChild>[
    DashboardChild(
      userId: testingChildId,
      name: 'Divesh',
      isOnline: false,
      batteryPercent: null,
    ),
  ].obs;

  // ─────────────────────────────────────────────
  // INITIAL CAMERA POSITION
  // ─────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();

    final arguments = Get.arguments as Map<String, dynamic>?;

    groupId = arguments?['groupId']?.toString() ?? '';

    groupName = arguments?['groupName']?.toString() ??
        'Family - KidSafe Group';
  }

  @override
  void onReady() {
    super.onReady();

    if (groupId.isEmpty) {
      Get.snackbar(
        'Group Required',
        'Please select a Safe Kid group.',
      );
    }
  }

  // ─────────────────────────────────────────────
  // SELECTED CHILD
  // ─────────────────────────────────────────────

  DashboardChild get selectedChild {
    if (children.isEmpty) {
      return const DashboardChild(
        userId: testingChildId,
        name: 'Child',
        isOnline: false,
      );
    }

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

  // ─────────────────────────────────────────────
  // MONITORING TAB
  // ─────────────────────────────────────────────

  void changeMonitoringTab(int index) {
    selectedMonitoringTab.value = index;
  }

  // ─────────────────────────────────────────────
  // USAGE RANGE
  // ─────────────────────────────────────────────

  void changeUsageRange(int index) {
    usageRange.value = index;
  }

  // ─────────────────────────────────────────────
  // AUDIO SESSION
  // ─────────────────────────────────────────────

  void toggleAudioSession() {
    isAudioLive.value = !isAudioLive.value;
  }

  void setParentVolume(double value) {
    parentVolume.value = value.clamp(0.0, 1.0);
  }

  // ─────────────────────────────────────────────
  // ADD CHILD
  // ─────────────────────────────────────────────

  void addChild() {
    Get.snackbar(
      'Add Child',
      'Child invitation flow will open here.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// DASHBOARD CHILD MODEL
// ═══════════════════════════════════════════════════════════════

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

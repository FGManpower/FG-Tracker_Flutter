import 'package:get/get.dart';

class ParentDashboardController extends GetxController {
  // ------------------------------------------------------------------ group
  late final String groupId;
  late final String groupName;

  // ------------------------------------------------------------------ state
  /// 0 = Live Location, 1 = Live Camera, 2 = Surrounding Audio, 3 = Usage
  final RxInt selectedMonitoringTab = 0.obs;

  /// 0 = Daily, 1 = Weekly (Usage & History tab)
  final RxInt usageRange = 0.obs;

  /// Selected child in the group (chip on top)
  final RxInt selectedChildIndex = 0.obs;

  /// Session states
  final RxBool isCameraLive = false.obs;
  final RxBool isAudioLive = false.obs;

  /// Parent speaker volume for surrounding audio (0.0 – 1.0)
  final RxDouble parentVolume = 0.75.obs;

  /// Refresh button spinner on the location card
  final RxBool isRefreshingLocation = false.obs;

  /// Loading flag (kept for API calls / group bootstrap)
  final RxBool isLoading = false.obs;

  /// Date label shown on the 5-minute location history card
  final RxString locationHistoryDate = 'Today, Dec 10'.obs;

  // ------------------------------------------------------------------- data
  /// Abhi ke liye hardcoded. API aane par isko
  /// `RxList<DashboardChild>` bana kar fill kar dena.
  final List<DashboardChild> children = const [
    DashboardChild(
      name: 'Aarav',
      isOnline: true,
      batteryPercent: 84,
    ),
  ];

  /// Live location card ke liye (API se aayega)
  final RxString currentAddress =
      'Linking Road, Bandra West, Mumbai'.obs;

  @override
  void onInit() {
    super.onInit();

    final arguments = Get.arguments as Map<String, dynamic>?;

    groupId = arguments?['groupId']?.toString() ?? '';
    groupName =
        arguments?['groupName']?.toString() ?? 'Family - KidSafe Group';
  }

  // onReady runs after the first frame, so a snackbar is safe here.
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

  // ---------------------------------------------------------------- helpers
  DashboardChild get selectedChild => children[selectedChildIndex.value];

  void changeMonitoringTab(int index) {
    selectedMonitoringTab.value = index;
  }

  void changeUsageRange(int index) {
    usageRange.value = index;
  }

  void selectChild(int index) {
    if (index < 0 || index >= children.length) return;
    selectedChildIndex.value = index;
  }

  // --------------------------------------------------------------- actions
  void toggleCameraSession() {
    isCameraLive.value = !isCameraLive.value;
  }

  void toggleAudioSession() {
    isAudioLive.value = !isAudioLive.value;
  }

  void setParentVolume(double value) {
    parentVolume.value = value.clamp(0.0, 1.0);
  }

  Future<void> refreshLocation() async {
    if (isRefreshingLocation.value) return;

    isRefreshingLocation.value = true;
    await Future.delayed(const Duration(milliseconds: 900));

    // TODO: yahan location API / socket refresh call karo
    isRefreshingLocation.value = false;

    Get.snackbar(
      'Location refreshed',
      "Latest position received from ${selectedChild.name}'s device.",
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void addChild() {
    Get.snackbar(
      'Add Child',
      'Child invitation flow will open here.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}

class DashboardChild {
  final String name;
  final bool isOnline;
  final int batteryPercent;

  const DashboardChild({
    required this.name,
    required this.isOnline,
    required this.batteryPercent,
  });
}
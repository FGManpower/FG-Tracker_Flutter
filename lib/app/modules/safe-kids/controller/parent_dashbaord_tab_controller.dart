import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Owns the four monitoring tabs for the parent dashboard.
class ParentDashboardTabController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late final TabController tabController;
  final RxInt selectedIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 4, vsync: this);
    tabController.addListener(_syncSelectedIndex);
  }

  void _syncSelectedIndex() {
    if (selectedIndex.value != tabController.index) {
      selectedIndex.value = tabController.index;
    }
  }

  @override
  void onClose() {
    tabController.removeListener(_syncSelectedIndex);
    tabController.dispose();
    super.onClose();
  }
}


import 'package:get/get.dart';

import '../controller/Child/ChildDashboard_controller.dart';

class SafeKidsChildDashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SafeKidsChildDashboardController>(
          () => SafeKidsChildDashboardController(),
      fenix: true,
    );
  }
}

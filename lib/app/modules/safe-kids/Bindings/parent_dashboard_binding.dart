import 'package:fgtracker/app/Data/Services/Socket/safe_kid_camera_socket_service.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_webrtc_service.dart';
import 'package:fgtracker/app/modules/safe-kids/controller/safe_kid_camera_controller.dart';
import 'package:get/get.dart';

import '../controller/parent_dashbaord_tab_controller.dart';
import '../controller/parent_dashboard_controller.dart';

class ParentDashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ParentDashboardController>(() => ParentDashboardController());
    Get.lazyPut<ParentDashboardTabController>(
        () => ParentDashboardTabController());

    Get.lazyPut<SafeKidCameraSocketService>(
      () => SafeKidCameraSocketService(),
      fenix: true,
    );

    Get.lazyPut<SafeKidWebRtcService>(
      () => SafeKidWebRtcService(),
      fenix: true,
    );

    Get.lazyPut<SafeKidCameraController>(() {
      final dash = Get.find<ParentDashboardController>();
      final rawGroup = dash.arguments?['groupId'];

      return SafeKidCameraController(
        groupId: rawGroup is int ? rawGroup : int.parse('$rawGroup'),
        childId: int.parse(dash.selectedChild!.userId),
      );
    }, fenix: true);
  }
}

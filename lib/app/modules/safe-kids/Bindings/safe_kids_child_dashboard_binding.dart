import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Services/Socket/safe_kid_camera_socket_service.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_child_webrtc_service.dart';
import 'package:get/get.dart';

import '../controller/Child/ChildDashboard_controller.dart';

class SafeKidsChildDashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SafeKidsChildDashboardController>(
      () => SafeKidsChildDashboardController(),
      fenix: true,
    );
    Get.lazyPut<SafeKidCameraSocketService>(
      () => SafeKidCameraSocketService(),
      fenix: true,
    );
    Get.lazyPut<SafeKidChildWebRtcService>(
      () => SafeKidChildWebRtcService(),
      fenix: true,
    );
  }
}

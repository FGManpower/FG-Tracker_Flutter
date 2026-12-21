

import "package:fgtracker/app/modules/safe-kids/controller/safe_kid_camera_controller.dart";
import "package:get/get.dart";

class SafeKidCameraBinding extends Bindings {

  final int groupId;
  final int childId;

  SafeKidCameraBinding({
    required this.groupId,
    required this.childId,
  });

  @override
  void dependencies() {
    Get.put(
      SafeKidCameraController(
        groupId: groupId,
        childId: childId,
      ),
      permanent: false,
    );
  }
}

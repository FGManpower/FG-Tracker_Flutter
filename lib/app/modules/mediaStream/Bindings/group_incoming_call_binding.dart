import 'package:get/get.dart';
import '../Controller/group_incoming_call_controller.dart';

class GroupIncomingCallBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<GroupIncomingCallController>()) {
      Get.delete<GroupIncomingCallController>(force: true);
    }
    Get.put<GroupIncomingCallController>(GroupIncomingCallController());
  }
}
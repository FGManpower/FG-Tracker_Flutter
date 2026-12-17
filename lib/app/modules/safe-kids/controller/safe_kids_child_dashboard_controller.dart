
import 'package:get/get.dart';

class SafeKidsChildDashboardController extends GetxController {
  final RxBool automaticCamera = true.obs;
  final RxBool dashboardActivity = true.obs;
  final RxBool surroundingSound = true.obs;

  void toggleAutomaticCamera(bool value) {
    automaticCamera.value = value;
  }

  void toggleDashboardActivity(bool value) {
    dashboardActivity.value = value;
  }

  void toggleSurroundingSound(bool value) {
    surroundingSound.value = value;
  }

  void sendSOSAlert() {
    // TODO: Integrate SOS API
  }
}

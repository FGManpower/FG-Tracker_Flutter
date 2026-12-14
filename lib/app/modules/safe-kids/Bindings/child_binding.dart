import 'package:get/get.dart';
import '../controller/child_controller.dart';

class ChildBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ChildController>(() => ChildController());
  }
}

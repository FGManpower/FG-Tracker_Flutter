import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/child_controller.dart';

class AgeVerificationScreen extends GetView<ChildController> {
  const AgeVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Join Safe Kids group')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: controller.groupCodeController,
          decoration: const InputDecoration(labelText: 'Group code'),
        ),
        const SizedBox(height: 12),
        Obx(() => Text(controller.error.value)),
        const SizedBox(height: 12),
        Obx(() => ElevatedButton(
          onPressed: controller.isLoading.value ? null : controller.verifyAge,
          child: Text(controller.isLoading.value ? 'Please wait...' : 'Verify with DigiLocker'),
        )),
      ]),
    ),
  );
}

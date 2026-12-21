import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../controller/Child/ChildDigilockerWebViewController.dart';


class ChildDigilockerWebViewScreen extends StatelessWidget {
  final String authorizationUrl;
  final String sessionId;
  final String callbackUrlPrefix;
  final String groupCode;

  const ChildDigilockerWebViewScreen({
    super.key,
    required this.authorizationUrl,
    required this.sessionId,
    this.callbackUrlPrefix =
    'https://fgtracker.fgmanpower.co.in/digilocker-callback',
    required this.groupCode,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ChildDigilockerWebViewController(
      authorizationUrl: authorizationUrl,
      sessionId: sessionId,
      callbackUrlPrefix: callbackUrlPrefix,
      groupCode: groupCode,
    ));

    return Obx(() {
      final progress = controller.progress.value;

      return Scaffold(
        appBar: AppBar(
          title: const Text('DigiLocker Verification'),
          bottom: progress < 100
              ? PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(
              value: progress / 100,
            ),
          )
              : null,
        ),
        body: Column(
          children: [
            if (controller.statusMessage.value != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(controller.statusMessage.value!),
                    ),
                    if (controller.timer.value == null)
                      TextButton(
                        onPressed: () {
                          controller.startPolling();
                          controller.checkStatus();
                        },
                        child: const Text('Check again'),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: WebViewWidget(
                controller: controller.webController,
              ),
            ),
          ],
        ),
      );
    });
  }
}

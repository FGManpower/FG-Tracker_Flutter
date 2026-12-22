import 'package:fgtracker/app/modules/safe-kids/views/Parent/usage_history.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fgtracker/app/modules/safe-kids/controller/usage_history_controller.dart';
import 'package:fgtracker/app/modules/safe-kids/widgets/parent_dashboard_widgets.dart';

class KsUsageHistoryPage extends StatefulWidget {
  const KsUsageHistoryPage({super.key});

  @override
  State<KsUsageHistoryPage> createState() => _KsUsageHistoryPageState();
}

class _KsUsageHistoryPageState extends State<KsUsageHistoryPage> {
  late final UsageHistoryController _controller;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<UsageHistoryController>()) {
      _controller = Get.find<UsageHistoryController>();
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _controller.refresh());
    } else {
      _controller = Get.put(UsageHistoryController());
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFF7F6FB);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: KsColors.dark,
        elevation: 0,
        title: const Text(
          'Usage & History',
          style: TextStyle(
            color: KsColors.dark,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: KsColors.primary,
          onRefresh: _controller.refresh,
          child: const SingleChildScrollView(
            physics: AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: KsUsageHistoryTab(),
          ),
        ),
      ),
    );
  }
}

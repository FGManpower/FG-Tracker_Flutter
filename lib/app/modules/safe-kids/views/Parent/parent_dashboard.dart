import 'package:fgtracker/app/modules/safe-kids/views/Parent/surrounding_audio.dart';
import 'package:fgtracker/app/modules/safe-kids/views/Parent/usage_history.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/parent_dashboard_controller.dart';
import '../../widgets/parent_dashboard_widgets.dart';
import 'live_camera.dart';
import 'live_location.dart';

class ParentDashboardScreen extends GetView<ParentDashboardController> {
  const ParentDashboardScreen({super.key});

  static const double hPad = 14;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KsColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _buildTabCard(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  14,
                  hPad,
                  26 + MediaQuery.of(context).padding.bottom,
                ),
                child: Obx(() {
                  if (controller.isLoadingMembers.value &&
                      controller.children.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (controller.selectedChild == null) {
                    return _buildEmptyState();
                  }

                  switch (controller.selectedMonitoringTab.value) {
                    case 1:
                      return const KsLiveCameraTab();
                    case 2:
                      return const KsSurroundingAudioTab();
                    case 3:
                      return const KsUsageHistoryTab();
                    default:
                      return const KsLiveLocationTab();
                  }
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasError = controller.membersError.value.isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 40,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasError
                  ? Icons.cloud_off_outlined
                  : Icons.group_outlined,
              size: 42,
              color: KsColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              hasError
                  ? controller.membersError.value
                  : 'No other group members found.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: KsColors.muted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => controller.getGroupMembers(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, hPad, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(18),
        ),
        boxShadow: KsColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              KsCircleButton(
                icon: Icons.arrow_back_rounded,
                size: 32,
                onTap: Get.back,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: KsColors.dark,
                        letterSpacing: -0.2,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 1),
                    const Text(
                      'Parent Monitoring Dashboard',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: KsColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const KsPill(
                text: 'KidSafe ON',
                icon: Icons.check_circle_rounded,
                color: KsColors.green,
                background: KsColors.greenSoft,
                borderColor: KsColors.greenBorder,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Flexible(
                child: _buildSelectedChild(),
              ),
              const SizedBox(width: 8),
              _buildAddChildButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedChild() {
    return Obx(() {
      if (controller.isLoadingMembers.value &&
          controller.children.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text(
            'Loading members...',
            style: TextStyle(
              color: KsColors.muted,
              fontSize: 11,
            ),
          ),
        );
      }

      final child = controller.selectedChild;

      if (child == null) {
        return TextButton.icon(
          onPressed: () => controller.getGroupMembers(),
          icon: const Icon(
            Icons.refresh_rounded,
            size: 16,
          ),
          label: Text(
            controller.membersError.value.isNotEmpty
                ? 'Retry members'
                : 'No members',
            style: const TextStyle(fontSize: 11),
          ),
        );
      }

      final batteryText = child.batteryPercent == null
          ? 'N/A'
          : '${child.batteryPercent}%';

      return GestureDetector(
        onTap: _showChildSwitcher,
        child: Container(
          height: 36,
          padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
          decoration: BoxDecoration(
            gradient: KsColors.primaryGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: KsColors.primary.withOpacity(0.24),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 26,
                width: 26,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
                child: const Icon(
                  Icons.child_care_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      child.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${child.isOnline ? 'Online' : 'Offline'}'
                          ' • $batteryText battery',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE3DBFF),
                        fontSize: 8.2,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildAddChildButton() {
    return GestureDetector(
      onTap: controller.addChild,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: KsColors.border,
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_rounded,
              size: 14,
              color: KsColors.primary,
            ),
            SizedBox(width: 4),
            Text(
              'Add Child',
              style: TextStyle(
                color: KsColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChildSwitcher() {
    Get.bottomSheet(
      Container(
        constraints: BoxConstraints(
          maxHeight: Get.height * 0.65,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(22),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 4,
              width: 42,
              decoration: BoxDecoration(
                color: KsColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Select member',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: KsColors.dark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => controller.getGroupMembers(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            Flexible(
              child: Obx(() {
                if (controller.isLoadingMembers.value &&
                    controller.children.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (controller.children.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      controller.membersError.value.isNotEmpty
                          ? controller.membersError.value
                          : 'No other group members found.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final selectedId =
                    controller.selectedChild?.userId;

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: controller.children.length,
                  itemBuilder: (context, index) {
                    final child = controller.children[index];

                    final batteryText = child.batteryPercent == null
                        ? 'N/A'
                        : '${child.batteryPercent}%';

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        height: 38,
                        width: 38,
                        decoration: BoxDecoration(
                          color: KsColors.primaryTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.child_care_rounded,
                          color: KsColors.primary,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        child.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: KsColors.dark,
                        ),
                      ),
                      subtitle: Text(
                        '${child.isOnline ? 'Online' : 'Offline'}'
                            ' • $batteryText battery',
                        style: const TextStyle(
                          fontSize: 11,
                          color: KsColors.muted,
                        ),
                      ),
                      trailing: child.userId == selectedId
                          ? const Icon(
                        Icons.check_circle_rounded,
                        color: KsColors.green,
                      )
                          : null,
                      onTap: () {
                        controller.selectChild(index);
                        Get.back();
                      },
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  static const List<_DashboardTab> _tabs = [
    _DashboardTab(
      'Live Location',
      Icons.location_on_rounded,
    ),
    _DashboardTab(
      'Live Camera',
      Icons.photo_camera_rounded,
    ),
    _DashboardTab(
      'Surrounding Audio',
      Icons.mic_rounded,
    ),
    _DashboardTab(
      'Usage & History',
      Icons.bar_chart_rounded,
    ),
  ];

  Widget _buildTabCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 7),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: KsColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2350).withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: _buildMonitoringTabs(),
    );
  }

  Widget _buildMonitoringTabs() {
    return Obx(() {
      final selectedIndex =
          controller.selectedMonitoringTab.value;

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(_tabs.length, (index) {
          final selected = selectedIndex == index;
          final tab = _tabs[index];

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                controller.changeMonitoringTab(index);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      gradient: selected
                          ? KsColors.tabTileGradient
                          : null,
                      color: selected ? null : KsColors.fieldBg,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: selected
                          ? [
                        BoxShadow(
                          color: KsColors.primary
                              .withOpacity(0.32),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                          : null,
                    ),
                    child: Icon(
                      tab.icon,
                      size: 20,
                      color:
                      selected ? Colors.white : KsColors.primary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 22,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 1,
                      ),
                      child: Text(
                        tab.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected
                              ? KsColors.primary
                              : KsColors.muted,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          fontSize: 9.2,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 2.5,
                    width: selected ? 26 : 0,
                    decoration: BoxDecoration(
                      color: KsColors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      );
    });
  }
}

class _DashboardTab {
  final String title;
  final IconData icon;

  const _DashboardTab(this.title, this.icon);
}
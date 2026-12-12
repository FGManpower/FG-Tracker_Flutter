import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/parent_dashboard_controller.dart';
import '../widgets/live_camera_widgets.dart';
import '../widgets/live_location_widgets.dart';
import '../widgets/parent_dashboard_widgets.dart';
import '../widgets/surrounding_audio_widgets.dart';
import '../widgets/usage_history_widgets.dart';


// ═══════════════════════════════════════════════════════════════════════════
//  PARENT MONITORING DASHBOARD — SCREEN
//  Header + compact child chip + Add Child + tab card + tab content
// ═══════════════════════════════════════════════════════════════════════════

class ParentDashboardScreen extends GetView<ParentDashboardController> {
  const ParentDashboardScreen({super.key});

  /// Dono side same padding — header, tab card aur content, sab isi par align.
  static const double hPad = 14;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KsColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(context),

            // ─────────────────────────────── tab card (floating + shadow)
            Padding(
              padding: const EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
              child: _buildTabCard(),
            ),

            // ─────────────────────────────────────────── tab content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  14,
                  hPad,
                  26 + MediaQuery.of(context).padding.bottom,
                ),
                // IndexedStack nahi: wo sabse lambe tab ki height leta hai,
                // jisse chhote tabs ke neeche khaali gap reh jaata tha.
                child: Obx(() {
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

  // ═════════════════════════════════════════════════════════════════ HEADER
  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, hPad, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
        boxShadow: KsColors.cardShadow,
      ),
      child: Column(
        children: [
          // ─────────────────────── back + title/subtitle + KidSafe ON pill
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
                      style: TextStyle(fontSize: 10.5, color: KsColors.muted),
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

          // ───────────────────── compact child chip + Add Child button
          // Dono wrap-content hain (poora width nahi lete), jaisa Figma me hai.
          Row(
            children: [
              // ── child chip (compact capsule)
              Flexible(
                child: Obx(() {
                  final child = controller.selectedChild;
                  return GestureDetector(
                    onTap: () => _showChildSwitcher(child.name),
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
                          // avatar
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
                          // name + online • battery
                          Column(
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
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    child.isOnline ? 'Online' : 'Offline',
                                    style: const TextStyle(
                                      color: Color(0xFFE3DBFF),
                                      fontSize: 8.2,
                                      fontWeight: FontWeight.w600,
                                      height: 1.1,
                                    ),
                                  ),
                                  const Text(
                                    '  •  ',
                                    style: TextStyle(
                                      color: Color(0xFFC9BCF7),
                                      fontSize: 7,
                                      height: 1.1,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.battery_full_rounded,
                                    color: Colors.white,
                                    size: 9,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${child.batteryPercent}% battery',
                                    style: const TextStyle(
                                      color: Color(0xFFE3DBFF),
                                      fontSize: 8.2,
                                      fontWeight: FontWeight.w600,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(width: 8),

              // ── Add Child (same height / radius, content-width)
              GestureDetector(
                onTap: controller.addChild,
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KsColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Child switcher bottom sheet (multiple children ke liye ready).
  void _showChildSwitcher(String current) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
            const SizedBox(height: 16),
            for (var i = 0; i < controller.children.length; i++)
              ListTile(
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
                  controller.children[i].name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: KsColors.dark,
                  ),
                ),
                subtitle: Text(
                  '${controller.children[i].batteryPercent}% battery',
                  style: const TextStyle(
                    fontSize: 11,
                    color: KsColors.muted,
                  ),
                ),
                trailing: controller.children[i].name == current
                    ? const Icon(
                  Icons.check_circle_rounded,
                  color: KsColors.green,
                )
                    : null,
                onTap: () {
                  controller.selectChild(i);
                  Get.back();
                },
              ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════ TAB SWITCHER
  static const List<_DashboardTab> _tabs = [
    _DashboardTab('Live Location', Icons.location_on_rounded),
    _DashboardTab('Live Camera', Icons.photo_camera_rounded),
    _DashboardTab('Surrounding Audio', Icons.mic_rounded),
    _DashboardTab('Usage & History', Icons.bar_chart_rounded),
  ];

  /// White card with side padding + shadow, jaisa Figma me hai.
  Widget _buildTabCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
      final selectedIndex = controller.selectedMonitoringTab.value;

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(_tabs.length, (index) {
          final selected = selectedIndex == index;
          final tab = _tabs[index];

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => controller.changeMonitoringTab(index),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // icon tile
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      gradient: selected ? KsColors.tabTileGradient : null,
                      color: selected ? null : KsColors.fieldBg,
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: selected
                          ? [
                        BoxShadow(
                          color: KsColors.primary.withOpacity(0.32),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                          : null,
                    ),
                    child: Icon(
                      tab.icon,
                      size: 20,
                      color: selected ? Colors.white : KsColors.primary,
                    ),
                  ),
                  const SizedBox(height: 5),

                  // label (2 lines tak wrap)
                  SizedBox(
                    height: 22,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Text(
                        tab.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                          selected ? KsColors.primary : KsColors.muted,
                          fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 9.2,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),

                  // underline indicator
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

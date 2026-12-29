import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/safe-kids/views/Parent/usage_history.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/app/modules/safe-kids/views/Parent/surrounding_audio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../controller/parent_dashbaord_tab_controller.dart';
import '../../controller/parent_dashboard_controller.dart';

import '../../widgets/parent_dashboard_widgets.dart';
import 'LiveCamera/live_camera.dart';
import 'live_location.dart';

class ParentDashboardScreen extends GetView<ParentDashboardController> {
  const ParentDashboardScreen({super.key});

  static const double hPad = 14;

  static const List<_DashboardTab> _tabs = [
    _DashboardTab('Live Location', Icons.location_on_rounded),
    _DashboardTab('Live Camera', Icons.photo_camera_rounded),
    _DashboardTab('Surrounding Audio', Icons.mic_rounded),
    _DashboardTab('Usage & History', Icons.bar_chart_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final tabController = Get.find<ParentDashboardTabController>();

    return Obx(
      () => Scaffold(
        backgroundColor: KsColors.background,
        body: SafeArea(
          bottom: false,
          child: Skeletonizer(
            enabled: controller.memberDataLoading.value &&
                controller.children.isEmpty &&
                controller.responseError.value.isEmpty,
            child: Column(
              children: [
                _buildHeader(),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _buildTabCard(tabController),
                ),
                Expanded(
                  child: controller.children.isEmpty
                      ? _buildErrorOrEmptyState()
                      : _buildTabView(context, tabController),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabView(
    BuildContext context,
    ParentDashboardTabController tabController,
  ) {
    return TabBarView(
      controller: tabController.tabController,
      children: [
        _tabScroll(context, const KsLiveLocationTab()),
        _tabScroll(context, const KsLiveCameraTab()),
        _tabScroll(context, const KsSurroundingAudioTab()),
        _tabScroll(
            context,
            KsUsageHistoryTab(
              groupId: int.parse(controller.groupId.toString()),
              childId: int.parse(controller.selectedChild!.userId.toString()),deviceId:controller.selectedChild?.deviceId.toString() ?? "" ,
            )),
      ],
    );
  }

  Widget _tabScroll(BuildContext context, Widget child) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        hPad,
        14,
        hPad,
        26 + MediaQuery.of(context).padding.bottom,
      ),
      child: child,
    );
  }

  Widget _buildErrorOrEmptyState() {
    if (controller.responseError.value.isNotEmpty) {
      return LostinternetConnection(
        retry: () =>
            controller.getGroupMembers(controller.arguments?['groupId']),
        messgae: controller.responseError.value,
      );
    }
    return DataEmpty(
      imgname: Assets.images.notFount.path,
      type: "png",
    );
  }

  Widget _buildHeader() {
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
          Row(
            children: [
              KsCircleButton(
                  icon: Icons.arrow_back_rounded, size: 32, onTap: Get.back),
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
              _buildAddChildButton(),
            ],
          ),
          const SizedBox(height: 11),
          _buildHorizontalChildren(),
        ],
      ),
    );
  }

  Widget _buildHorizontalChildren() {
    final children = controller.children;
    final selectedId = controller.selectedChild?.userId;

    if (children.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => controller.getGroupMembers(
            controller.arguments?['groupId'],
          ),
          icon: const Icon(
            Icons.refresh_rounded,
            size: 16,
          ),
          label: Text(
            controller.responseError.value.isNotEmpty
                ? 'Retry members'
                : 'No members',
            style: const TextStyle(fontSize: 11),
          ),
        ),
      );
    }

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: children.length,
        separatorBuilder: (_, __) =>
        const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final child = children[index];

          final isSelected = child.userId == selectedId;

          final battery = child.batteryPercent == null
              ? 'N/A'
              : '${child.batteryPercent}%';

          return GestureDetector(
            onTap: () {
              if (!isSelected) {
                controller.selectChild(index);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.fromLTRB(
                5,
                4,
                12,
                4,
              ),
              decoration: BoxDecoration(
                color: isSelected ? null : Colors.white,
                gradient: isSelected
                    ? KsColors.primaryGradient
                    : null,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: KsColors.primary,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 30,
                    width: 30,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withOpacity(0.22)
                          : KsColors.primaryTint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? Colors.white.withOpacity(0.5)
                            : KsColors.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Icon(
                      Icons.child_care_rounded,
                      color: isSelected
                          ? Colors.white
                          : KsColors.primary,
                      size: 17,
                    ),
                  ),

                  const SizedBox(width: 7),

                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 140,
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      mainAxisAlignment:
                      MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          child.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Colors.black,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),

                        const SizedBox(height: 3),

                        Text(
                          '${child.isOnline ? 'Online' : 'Offline'} • $battery battery',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFFE3DBFF)
                                : Colors.black,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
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
          border: Border.all(color: KsColors.border),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 14, color: KsColors.primary),
            SizedBox(width: 4),
            Text('Add Child',
                style: TextStyle(
                    color: KsColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }


  Widget _buildTabCard(ParentDashboardTabController tabsController) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 6, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: KsColors.border),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF2A2350).withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, 6))
        ],
      ),
      child: TabBar(
        controller: tabsController.tabController,
        indicatorColor: KsColors.primary,
        indicatorWeight: 2.5,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        labelPadding: EdgeInsets.zero,
        tabs: List.generate(_tabs.length, (index) {
          final tab = _tabs[index];
          return Tab(
            height: 72,
            child: AnimatedBuilder(
              animation: tabsController.tabController,
              builder: (context, _) {
                final selected = tabsController.tabController.index == index;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        gradient: selected ? KsColors.tabTileGradient : null,
                        color: selected ? null : KsColors.fieldBg,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                    color: KsColors.primary.withOpacity(0.22),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3))
                              ]
                            : null,
                      ),
                      child: Icon(tab.icon,
                          size: 20,
                          color: selected ? Colors.white : KsColors.primary),
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      height: 22,
                      child: Text(tab.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color:
                                  selected ? KsColors.primary : KsColors.muted,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 9.2,
                              height: 1.2)),
                    ),
                  ],
                );
              },
            ),
          );
        }),
      ),
    );
  }
}

class _DashboardTab {
  final String title;
  final IconData icon;
  const _DashboardTab(this.title, this.icon);
}

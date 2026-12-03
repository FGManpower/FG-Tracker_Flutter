import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../gen/assets.gen.dart';
import '../../../../gen/fonts.gen.dart';
import '../../../global_widget/common_widget.dart';
import '../Widgets/safe_common_widgets.dart';
import '../controller/safe_zone_controller.dart';
import 'package:fgtracker/l10n/l10n.dart';

class SafeZoneView extends StatelessWidget {
  const SafeZoneView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SafeZoneController());

    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: SafeAppBar(
        title: context.l10n.safeZone_title,
        subtitle: context.l10n.safeZone_appBarSubtitle,
        onInfoTap: () => _showSafeZoneHelp(context),
      ),      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              SizedBox(height: 5.h),
              SafeTabBar(controller: controller.tabController),
              Expanded(
                child: TabBarView(
                  controller: controller.tabController,
                  children: [
                    _buildIndividualTab(context, controller),
                    _buildGroupTab(context, controller),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIndividualTab(BuildContext context, SafeZoneController controller) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeCard(
            title: context.l10n.safety_stepSelectMember(1),
            innerCard: true,
            child: GestureDetector(
              onTap: () => _showMemberPicker(context, controller),
              child: Obx(() => SafeMemberCard(
                name: controller.selectedIndividualMember.value,
                phone: controller.memberPhone.value,
                showContainer: false,
              )),
            ),
          ),
          SizedBox(height: 16.h),
          SafeCard(
            title: context.l10n.safeZone_stepSelectLocation(2),
            innerCard: false,
            padding: EdgeInsets.all(12.w),
            child: _buildMapCard(controller, isGroup: false),
          ),
          SizedBox(height: 16.h),
          Obx(() => controller.isPolygonMode.value
              ? const SizedBox.shrink()
              : _buildCombinedRadiusLocationCard(controller, isGroup: false)),
          SizedBox(height: 16.h),
          _buildScheduleCard(context, controller),
          SizedBox(height: 16.h),

          GestureDetector(
            onTap: () => showSafeZoneAlertSheet(context),
            child: SafeCard(
              title: context.l10n.safeZone_stepPreview(4),
              innerCard: true,
              child: _buildPreviewContent(isGroup: false),
            ),
          ),
          SizedBox(height: 24.h),
          SafeSaveButton(
            text: context.l10n.safeZone_saveActivate,
            onPressed: () async {
              final ok = await controller.saveAndActivateSafeZone(isGroup: false);
              if (ok && context.mounted) {
                Get.back();
              }
            },
          ),
          const SafeFooterNote(),
        ],
      ),
    );
  }

  Widget _buildGroupTab(BuildContext context, SafeZoneController controller) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeCard(
            title: context.l10n.safety_stepSelectGroup(1),
            innerCard: true,
            child: GestureDetector(
              onTap: () => _showGroupPicker(context, controller),
              child: Obx(() => SafeGroupCard(
                groupName: controller.selectedGroup.value,
                showContainer: false,
              )),
            ),
          ),
          SizedBox(height: 16.h),
          SafeCard(
            title: context.l10n.safeZone_stepSelectLocation(2),
            innerCard: false,
            padding: EdgeInsets.all(12.w),
            child: _buildMapCard(controller, isGroup: true),
          ),
          SizedBox(height: 16.h),
          Obx(() => controller.isPolygonMode.value
              ? const SizedBox.shrink()
              : _buildCombinedRadiusLocationCard(controller, isGroup: true)),
          SizedBox(height: 16.h),
          _buildScheduleCard(context, controller),
          SizedBox(height: 16.h),

          GestureDetector(
            onTap: () => showSafeZoneAlertSheet(context),
            child: SafeCard(
              title: context.l10n.safeZone_stepPreview(4),
              innerCard: true,
              child: _buildPreviewContent(isGroup: true),
            ),
          ),
          SizedBox(height: 24.h),
          SafeSaveButton(
            text: context.l10n.safeZone_saveActivateGroup,
            onPressed: () async {
              final ok = await controller.saveAndActivateSafeZone(isGroup: true);
              if (ok && context.mounted) {
                Get.back();
              }
            },
          ),
          const SafeFooterNote(),
        ],
      ),
    );
  }

  Widget _buildMapCard(SafeZoneController controller, {required bool isGroup}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Obx(() {
          final LatLng pos = controller.selectedLocation.value;
          final bool isPoly = controller.isPolygonMode.value;
          final double radius = isGroup
              ? controller.radiusOptions[controller.groupRadiusIndex.value]
              : controller.radiusOptions[controller.individualRadiusIndex.value];

          final List<LatLng> points = isPoly
              ? controller.polygonPoints.toList()
              : _calculateCirclePoints(pos, radius);

          final Set<Polygon> fillPolygon = points.length >= 3
              ? {
                  Polygon(
                    polygonId: PolygonId('safe_zone_fill_${isPoly}_$radius'),
                    points: points,
                    fillColor: SafeColors.primary.withOpacity(0.18),
                    strokeColor: isPoly ? SafeColors.primary : Colors.transparent,
                    strokeWidth: isPoly ? 2 : 0,
                  ),
                }
              : {};

          final Set<Polyline> dashedPolyline = !isPoly && points.isNotEmpty
              ? {
                  Polyline(
                    polylineId: PolylineId('safe_zone_dash_$radius'),
                    points: List<LatLng>.from(points)..add(points.first),
                    color: SafeColors.primary,
                    width: 2,
                    patterns: [
                      PatternItem.dash(12),
                      PatternItem.gap(8),
                    ],
                  ),
                }
              : {};

          final Set<Marker> mapMarkers = isPoly
              ? {
                  for (int i = 0; i < points.length; i++)
                    Marker(
                      markerId: MarkerId('poly_pt_$i'),
                      position: points[i],
                      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
                    ),
                }
              : {
                  Marker(
                    markerId: const MarkerId('location'),
                    position: pos,
                    icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
                  ),
                };

          return Column(
            children: [
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Circle'),
                    selected: !isPoly,
                    onSelected: (_) => controller.isPolygonMode.value = false,
                  ),
                  SizedBox(width: 8.w),
                  ChoiceChip(
                    label: Text('Polygon (${controller.polygonPoints.length} pts)'),
                    selected: isPoly,
                    onSelected: (_) => controller.isPolygonMode.value = true,
                  ),
                  const Spacer(),
                  if (isPoly && controller.polygonPoints.isNotEmpty) ...[
                    TextButton(
                      onPressed: () => controller.polygonPoints.removeLast(),
                      child: const Text('Undo'),
                    ),
                    TextButton(
                      onPressed: () => controller.polygonPoints.clear(),
                      child: const Text('Clear', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ],
              ),
              if (isPoly)
                Padding(
                  padding: EdgeInsets.only(bottom: 6.h),
                  child: Text(
                    'Tap on the map to add at least 3 polygon corners',
                    style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                  ),
                ),
              SafeMapCard(
                showContainer: false,
                mapKey: ValueKey('map_${isGroup}_${isPoly}_$radius'),
                searchController: controller.searchController,
                onSearchSubmit: (val) => controller.searchLocation(val),
                onClearSearch: controller.clearSearch,
                onMapCreated: (mapCtrl) => controller.onMapCreated(mapCtrl, isGroup: isGroup),
                onMapTap: isPoly ? (latLng) => controller.polygonPoints.add(latLng) : null,
                onRecenter: () => controller.reCenterMap(isGroup: isGroup),
                onZoomIn: () => controller.zoomIn(isGroup: isGroup),
                onZoomOut: () => controller.zoomOut(isGroup: isGroup),
                initialCamera: CameraPosition(target: pos, zoom: controller.getZoomLevel(radius)),
                mapHeight: 200,
                markers: mapMarkers,
                polygons: fillPolygon,
                polylines: dashedPolyline,
              ),
            ],
          );
        }),

        Obx(() {
          if (controller.suggestions.isEmpty) return const SizedBox.shrink();

          return Positioned(
            top: 54.h,
            left: 12.w,
            right: 12.w,
            child: Container(
              constraints: BoxConstraints(maxHeight: 180.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: Colors.grey.shade200, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10.r),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: controller.suggestions.length,
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, color: Colors.grey.shade100),
                  itemBuilder: (context, index) {
                    final suggestion = controller.suggestions[index];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 2.h),
                      leading: Icon(
                        Icons.location_on_rounded,
                        color: SafeColors.primary,
                        size: 16.sp,
                      ),
                      title: Text(
                        suggestion.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      onTap: () {
                        controller.selectSuggestion(suggestion);
                      },
                    );
                  },
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
  Widget _buildScheduleCard(BuildContext context, SafeZoneController controller) {
    const dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return SafeCard(
      title: 'Active Time Schedule (Optional)',
      innerCard: true,
      child: Obx(() {
        final enabled = controller.scheduleEnabled.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  enabled ? 'Active during selected hours' : 'Active 24/7 (Always)',
                  style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500),
                ),
                Switch(
                  value: enabled,
                  activeColor: SafeColors.primary,
                  onChanged: (v) => controller.scheduleEnabled.value = v,
                ),
              ],
            ),
            if (enabled) ...[
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 9, minute: 0),
                        );
                        if (picked != null) {
                          controller.startTime.value =
                              '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        }
                      },
                      child: Text('Start: ${controller.startTime.value}'),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 18, minute: 0),
                        );
                        if (picked != null) {
                          controller.endTime.value =
                              '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        }
                      },
                      child: Text('End: ${controller.endTime.value}'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 6.w,
                children: List.generate(7, (dayIdx) {
                  final selected = controller.activeDays.contains(dayIdx);
                  return FilterChip(
                    label: Text(dayLabels[dayIdx], style: TextStyle(fontSize: 11.sp)),
                    selected: selected,
                    onSelected: (val) {
                      if (val) {
                        if (!controller.activeDays.contains(dayIdx)) {
                          controller.activeDays.add(dayIdx);
                        }
                      } else {
                        controller.activeDays.remove(dayIdx);
                      }
                    },
                  );
                }),
              ),
            ],
          ],
        );
      }),
    );
  }

  List<LatLng> _calculateCirclePoints(LatLng center, double radiusInMeters) {
    final List<LatLng> points = [];
    const int numberOfPoints = 120;
    const double earthRadius = 6371000;

    final double latRad = center.latitude * pi / 180;
    final double lngRad = center.longitude * pi / 180;
    final double d = radiusInMeters / earthRadius;

    for (int i = 0; i < numberOfPoints; i++) {
      final double bearing = (i * 360 / numberOfPoints) * pi / 180;
      final double pointLatRad = asin(sin(latRad) * cos(d) +
          cos(latRad) * sin(d) * cos(bearing));
      final double pointLngRad = lngRad +
          atan2(sin(bearing) * sin(d) * cos(latRad),
              cos(d) - sin(latRad) * sin(pointLatRad));

      points.add(LatLng(
        pointLatRad * 180 / pi,
        pointLngRad * 180 / pi,
      ));
    }
    return points;
  }

  Widget _buildCombinedRadiusLocationCard(
      SafeZoneController controller, {
        required bool isGroup,
      }) {
    return SafeCard(
      title: appL10n.safeZone_stepRadius(3),
      gapAfterTitle: 16,
      innerCard: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: Column(
              children: [
                Obx(() {
                  final int index = isGroup
                      ? controller.groupRadiusIndex.value
                      : controller.individualRadiusIndex.value;
                  final double alignX = -1.0 + (index / 5.0) * 2.0;
                  final radius = controller.radiusOptions[index];

                  return AnimatedAlign(
                    duration: const Duration(milliseconds: 150),
                    alignment: Alignment(alignX, 0),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 5.h),
                      decoration: BoxDecoration(
                        color: SafeColors.primary,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: reausabletext(controller.formatRadius(radius),
                          fontsize: 11,
                          color: Colors.white,
                          fontweight: FontWeight.w600),
                    ),
                  );
                }),
                Obx(() {
                  final double sliderValue = (isGroup
                      ? controller.groupRadiusIndex.value
                      : controller.individualRadiusIndex.value)
                      .toDouble();

                  return SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: SafeColors.primary,
                      inactiveTrackColor: Colors.grey.shade200,
                      thumbColor: Colors.white,
                      overlayColor: SafeColors.primary.withOpacity(0.1),
                      trackHeight: 3.h,
                      thumbShape: RoundSliderThumbShape(
                          enabledThumbRadius: 9.r, elevation: 2),
                    ),
                    child: Slider(
                      value: sliderValue,
                      min: 0,
                      max: 5,
                      divisions: 5,
                      onChanged: (val) =>
                          controller.onSliderChanged(val, isGroup: isGroup),
                    ),
                  );
                }),
                SizedBox(height: 4.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children:
                    controller.radiusOptions.asMap().entries.map((e) {
                      return Obx(() {
                        final activeIndex = isGroup
                            ? controller.groupRadiusIndex.value
                            : controller.individualRadiusIndex.value;
                        final isActive = e.key == activeIndex;
                        return Column(
                          children: [
                            Container(
                                width: 1,
                                height: 5.h,
                                color: Colors.grey.shade400),
                            SizedBox(height: 2.h),
                            reausabletext(
                              controller.formatRadius(e.value),
                              fontsize: 10,
                              color: isActive
                                  ? SafeColors.primary
                                  : Colors.grey.shade600,
                              fontweight:
                              isActive ? FontWeight.bold : FontWeight.w500,
                            ),
                          ],
                        );
                      });
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          SafeInnerCard(
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: SafeColors.primary.withOpacity(0.08),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: SafeColors.primary.withOpacity(0.3), width: 1),
                  ),
                  child: Icon(Icons.shield_outlined,
                      color: SafeColors.primary, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      reausabletext(appL10n.track_selectedLocation,
                          fontsize: 9,
                          fontweight: FontWeight.w500,
                          color: Colors.grey.shade600),
                      SizedBox(height: 2.h),
                      reausabletext(
                        controller.searchController.text.isEmpty
                            ? "Chembur, Mumbai"
                            : controller.searchController.text,
                        fontsize: 10,
                        fontfamily: FontFamily.interSemiBold,
                        color: Colors.black,
                      ),
                    ],
                  ),
                ),
                Container(
                    height: 30.h,
                    width: 1,
                    margin: EdgeInsets.symmetric(horizontal: 14.w),
                    color: Colors.grey.shade300),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    reausabletext(appL10n.track_radius,
                        fontsize: 11, color: Colors.grey.shade600),
                    SizedBox(height: 2.h),
                    Obx(() {
                      final radius = isGroup
                          ? controller
                          .radiusOptions[controller.groupRadiusIndex.value]
                          : controller.radiusOptions[
                      controller.individualRadiusIndex.value];
                      return reausabletext(
                        controller.formatRadius(radius),
                        fontsize: 15,
                        fontfamily: FontFamily.interSemiBold,
                        color: SafeColors.primary,
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
          if (isGroup) ...[
            SizedBox(height: 10.h),
            SafeInnerCard(
              color: SafeColors.primary.withOpacity(0.06),
              child: Row(
                children: [
                  Icon(Icons.group_outlined,
                      color: SafeColors.primary, size: 20.sp),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: reausabletext(
                      appL10n.safeZone_appliedToGroup(12),
                      fontsize: 11,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPreviewContent({required bool isGroup}) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(10.w),
          decoration:
          BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
          child: Icon(Icons.gpp_good_rounded, color: Colors.green, size: 24.sp),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  text: "${appL10n.safeZone_statusLabel} ",
                  style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.black,
                      fontWeight: FontWeight.bold),
                  children: [
                    TextSpan(
                      text: appL10n.safeZone_activePreview,
                      style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 4.h),
              reausabletext(
                isGroup
                    ? appL10n.safeZone_allMonitored(12)
                    : appL10n.safeZone_membersMonitored,
                fontsize: 9,
                color: Colors.grey.shade600,
              ),
            ],
          ),
        ),
        Assets.icons.singleSafeZone.image(
          width: 100.w,
          height: 60.w,
          fit: BoxFit.contain,
        ),
      ],
    );
  }

  void _showSafeZoneHelp(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.l10n.safeZone_helpTitle,
      barrierColor: Colors.black.withOpacity(0.45),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, animation, secondaryAnimation) {
        return SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 64,
                right: 5,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: screenWidth * 0.485,

                    padding: const EdgeInsets.fromLTRB(
                      16,
                      14,
                      14,
                      14,
                    ),

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),

                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.safeZone_helpTitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xff10205C),
                          ),
                        ),

                        const SizedBox(height: 15),

                        _helpItem(
                          icon: Icons.location_on_rounded,
                          title: context.l10n.safeZone_helpWhatTitle,
                          description: context.l10n.safeZone_helpWhatBody,
                        ),

                        const SizedBox(height: 13),

                        _helpItem(
                          icon: Icons.groups_rounded,
                          title: context.l10n.safeZone_helpHowTitle,
                          description: context.l10n.safeZone_helpHowBody,
                        ),

                        const SizedBox(height: 13),

                        _helpItem(
                          icon: Icons.gps_fixed_rounded,
                          title: context.l10n.safeZone_helpRadiusTitle,
                          description: context.l10n.safeZone_helpRadiusBody,
                        ),
                      ],
                    ),                  ),
                ),
              ),


              Positioned(
                top: 56,
                right: 28,
                child: CustomPaint(
                  size: const Size(16, 9),
                  painter: _HelpArrowPainter(),
                ),
              ),
            ],
          ),
        );
      },
      transitionBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
          ) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          ),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, -0.02),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }
  Widget _helpItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: Color(0xffF0EEFF),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: SafeColors.primary,
            size: 17,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: Color(0xff10205C),
                ),
              ),

              const SizedBox(height: 2),

              Text(
                description,
                style: const TextStyle(
                  fontSize: 8.5,
                  height: 1.25,
                  fontWeight: FontWeight.w500,
                  color: Color(0xff59658A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

}

class _HelpArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

void _showMemberPicker(BuildContext context, SafeZoneController controller) {
  Get.bottomSheet(
    Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select Member', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 12.h),
          Obx(() {
            if (controller.availableMembers.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('No group members found')),
              );
            }
            return Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: controller.availableMembers.length,
                itemBuilder: (_, idx) {
                  final m = controller.availableMembers[idx];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(m.name),
                    subtitle: Text(m.mobileNo),
                    onTap: () {
                      controller.selectMember(m);
                      Get.back();
                    },
                  );
                },
              ),
            );
          }),
        ],
      ),
    ),
  );
}

void _showGroupPicker(BuildContext context, SafeZoneController controller) {
  Get.bottomSheet(
    Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select Group', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 12.h),
          Obx(() {
            if (controller.availableGroups.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('No admin groups found')),
              );
            }
            return Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: controller.availableGroups.length,
                itemBuilder: (_, idx) {
                  final g = controller.availableGroups[idx];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.group)),
                    title: Text(g.groupName),
                    onTap: () {
                      controller.selectGroup(g);
                      Get.back();
                    },
                  );
                },
              ),
            );
          }),
        ],
      ),
    ),
  );
}
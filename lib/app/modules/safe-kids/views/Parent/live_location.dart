import 'package:fgtracker/app/modules/safe-kids/controller/local_location_controller.dart';
import 'package:fgtracker/app/modules/safe-kids/widgets/parent_dashboard_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';



class KsLiveLocationTab extends StatelessWidget {
  const KsLiveLocationTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<LocalLocationController>()
        ? Get.find<LocalLocationController>()
        : Get.put(LocalLocationController());
    final List<_LocationPoint> historyPoints = const [
      _LocationPoint(
        time: '10:25 AM',
        address: 'Linking Road, Bandra West, Mumbai',
        isCurrent: true,
      ),
      _LocationPoint(
        time: '10:20 AM',
        address: 'Turner Road, Bandra West, Mumbai',
      ),
      _LocationPoint(
        time: '10:15 AM',
        address: 'Hill Road, Bandra West, Mumbai',
      ),
      _LocationPoint(
        time: '10:10 AM',
        address: 'Bandra Station West, Mumbai',
      ),
    ];

    return Column(
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(KsColors.rCard),
            border: Border.all(color: KsColors.border),
            boxShadow: KsColors.cardShadow,
          ),
          child: SizedBox(
            height: 228,
            child: Stack(
              children: [
                // GOOGLE MAP
                Positioned.fill(
                  child: Obx(
                    () => GoogleMap(
                      initialCameraPosition:
                          LocalLocationController.defaultCameraPosition,
                      onMapCreated: controller.onMapCreated,
                      markers: controller.childMarkers,
                      mapType: MapType.normal,
                      zoomControlsEnabled: false,
                      compassEnabled: false,
                      myLocationButtonEnabled: false,
                      mapToolbarEnabled: false,
                      buildingsEnabled: true,
                      trafficEnabled: false,
                    ),
                  ),
                ),

                // MY LOCATION BUTTON
                Positioned(
                  right: 12,
                  top: 12,
                  child: KsCircleButton(
                    icon: Icons.my_location_rounded,
                    size: 34,
                    onTap: controller.refreshLocation,
                  ),
                ),

                // FLOATING LOCATION INFO CARD
                Positioned(
                  left: 9,
                  right: 9,
                  bottom: 9,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 9, 9, 9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: KsColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.10),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // CURRENT LOCATION
                        Obx(
                          () => RichText(
                            text: TextSpan(
                              children: [
                                const TextSpan(
                                  text: 'Current Location: ',
                                  style: TextStyle(
                                    color: KsColors.dark,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text: controller.currentAddress.value,
                                  style: const TextStyle(
                                    color: KsColors.dark,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 6),

                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Live location received from child device',
                                style: TextStyle(
                                  color: KsColors.muted,
                                  fontSize: 9,
                                  height: 1.2,
                                ),
                              ),
                            ),

                            const SizedBox(width: 6),

                            // REFRESH LOCATION
                            Obx(
                              () => _RefreshChip(
                                loading: controller.isRefreshingLocation.value,
                                onTap: controller.refreshLocation,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // LOCATION HISTORY CARD
        KsCard(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KsSectionHeader(
                icon: Icons.alt_route_rounded,
                title: '5-Minute Location History',
              ),

              const SizedBox(height: 14),

              // STATIC DATE CHIP
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: KsColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      size: 14,
                      color: KsColors.body,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Today, Dec 10',
                      style: TextStyle(
                        color: KsColors.body,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 15,
                      color: KsColors.muted,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // STATIC TIMELINE
              Column(
                children: List.generate(historyPoints.length, (i) {
                  final point = historyPoints[i];
                  final isLast = i == historyPoints.length - 1;

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // TIMELINE DOT + CONNECTOR
                        Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 3),
                              height: 7,
                              width: 7,
                              decoration: const BoxDecoration(
                                color: KsColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 1.2,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 3,
                                  ),
                                  color: KsColors.border,
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(width: 10),

                        // TIME + LOCATION
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: isLast ? 0 : 15,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 56,
                                  child: Text(
                                    point.time,
                                    style: const TextStyle(
                                      color: KsColors.dark,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Text(
                                  '— ',
                                  style: TextStyle(
                                    color: KsColors.faint,
                                    fontSize: 10.5,
                                  ),
                                ),
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 12,
                                  color: KsColors.primary,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '${point.address}${point.isCurrent ? ' (Current)' : ''}',
                                    style: const TextStyle(
                                      color: KsColors.body,
                                      fontSize: 10.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),

              const SizedBox(height: 15),

              const Divider(
                height: 1,
                color: KsColors.border,
              ),

              const SizedBox(height: 10),

              const KsFootnote(
                icon: Icons.info_outline_rounded,
                text: 'Target 5-minute interval recording',
              ),
            ],
          ),
        ),
      ],
    );
  }
}


class _RefreshChip extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;

  const _RefreshChip({
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F5FE),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: KsColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(
                height: 11,
                width: 11,
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  valueColor: AlwaysStoppedAnimation(
                    KsColors.primary,
                  ),
                ),
              )
            else
              const Icon(
                Icons.refresh_rounded,
                size: 11,
                color: KsColors.primary,
              ),
            const SizedBox(width: 4),
            const Text(
              'Refresh Location',
              style: TextStyle(
                color: KsColors.primary,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationPoint {
  final String time;
  final String address;
  final bool isCurrent;

  const _LocationPoint({
    required this.time,
    required this.address,
    this.isCurrent = false,
  });
}

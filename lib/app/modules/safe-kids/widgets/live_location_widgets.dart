import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/parent_dashboard_controller.dart';
import 'parent_dashboard_widgets.dart';


class KsLiveLocationTab extends StatelessWidget {
  const KsLiveLocationTab({super.key});

  static const List<_LocationPoint> _history = [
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

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ParentDashboardController>();

    return Column(
      children: [
        // ────────────────────────── map card (address floats on the map)
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(KsColors.rCard),
            border: Border.all(color: KsColors.border),
            boxShadow: KsColors.cardShadow,
          ),
          child: SizedBox(
            height: 258,
            child: Stack(
              children: [
                // ── map background
                // TODO: yahan apna GoogleMap(...) widget daalo
                const Positioned.fill(
                  child: CustomPaint(painter: _MapPainter()),
                ),

                // ── child pin (thoda upar, kyunki card neeche occupy karta hai)
                const Align(
                  alignment: Alignment(0.02, -0.24),
                  child: _ChildMapMarker(),
                ),

                // ── my-location button (top right)
                Positioned(
                  right: 12,
                  top: 12,
                  child: KsCircleButton(
                    icon: Icons.my_location_rounded,
                    size: 34,
                    onTap: controller.refreshLocation,
                  ),
                ),

                // ── floating white info card (Figma jaisa)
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
                        // Current Location: <address>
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
                                'Updated just now  •  Every 5s live socket',
                                style: TextStyle(
                                  color: KsColors.muted,
                                  fontSize: 9,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // ↻ Refresh Location (loading spinner state)
                            Obx(
                                  () => _RefreshChip(
                                loading:
                                controller.isRefreshingLocation.value,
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

        // ──────────────────────────────────────────── 5-min history card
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

              // date chip
              Obx(
                    () => Container(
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
                      Text(
                        controller.locationHistoryDate.value,
                        style: const TextStyle(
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
              ),
              const SizedBox(height: 16),

              // dotted timeline
              ...List.generate(_history.length, (i) {
                final point = _history[i];
                final isLast = i == _history.length - 1;
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // dot + connector line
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
                                margin:
                                const EdgeInsets.symmetric(vertical: 3),
                                color: KsColors.border,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      // time — location
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: isLast ? 0 : 15),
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
                                  point.isCurrent
                                      ? '${point.address} (Current)'
                                      : point.address,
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

              const SizedBox(height: 15),
              const Divider(height: 1, color: KsColors.border),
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

// ═══════════════════════════════════════════════════════════════ Refresh chip
class _RefreshChip extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;

  const _RefreshChip({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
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
                  valueColor: AlwaysStoppedAnimation(KsColors.primary),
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

// ═══════════════════════════════════════════════════════════ Map marker pin
class _ChildMapMarker extends StatelessWidget {
  const _ChildMapMarker();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 52,
          width: 52,
          decoration: BoxDecoration(
            color: KsColors.primary.withOpacity(0.16),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: KsColors.primary, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.child_care_rounded,
                color: KsColors.primary,
                size: 22,
              ),
            ),
          ),
        ),
        // pin tail dot
        Container(
          height: 8,
          width: 8,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: KsColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════ Vector map (no API key)
/// Placeholder map. Real app me isko `GoogleMap(...)` se replace karo —
/// baaki card layout waise hi rahega.
class _MapPainter extends CustomPainter {
  const _MapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // land
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF6F3EC),
    );

    // sea (left edge)
    final sea = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.17, 0)
      ..cubicTo(size.width * 0.10, size.height * 0.30, size.width * 0.16,
          size.height * 0.55, size.width * 0.07, size.height * 0.78)
      ..lineTo(0, size.height * 0.86)
      ..close();
    canvas.drawPath(sea, Paint()..color = const Color(0xFFBFDCEC));

    // parks
    final park = Paint()..color = const Color(0xFFDCEBD2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.58, size.height * 0.62,
            size.width * 0.26, size.height * 0.20),
        const Radius.circular(14),
      ),
      park,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.72, size.height * 0.06,
            size.width * 0.20, size.height * 0.16),
        const Radius.circular(12),
      ),
      park,
    );

    // city blocks
    final block = Paint()..color = const Color(0xFFEFECE3);
    const blocks = [
      [0.22, 0.12, 0.13, 0.13],
      [0.40, 0.08, 0.16, 0.11],
      [0.30, 0.34, 0.14, 0.15],
      [0.55, 0.30, 0.12, 0.13],
      [0.66, 0.44, 0.16, 0.11],
      [0.26, 0.68, 0.15, 0.13],
      [0.46, 0.74, 0.13, 0.11],
    ];
    for (final b in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(b[0] * size.width, b[1] * size.height,
              b[2] * size.width, b[3] * size.height),
          const Radius.circular(4),
        ),
        block,
      );
    }

    // highway (amber)
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.10, size.height * 0.92)
        ..cubicTo(size.width * 0.38, size.height * 0.72, size.width * 0.34,
            size.height * 0.46, size.width * 0.52, size.height * 0.24)
        ..cubicTo(size.width * 0.62, size.height * 0.12, size.width * 0.74,
            size.height * 0.16, size.width * 0.86, size.height * 0.02),
      Paint()
        ..color = const Color(0xFFF6D9A8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // main road
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.18, size.height * 0.05)
        ..cubicTo(size.width * 0.30, size.height * 0.28, size.width * 0.40,
            size.height * 0.40, size.width * 0.44, size.height * 1.02),
      Paint()
        ..color = const Color(0xFFFDFBF6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // small roads
    final roads = [
      Path()
        ..moveTo(0, size.height * 0.30)
        ..cubicTo(size.width * 0.3, size.height * 0.26, size.width * 0.6,
            size.height * 0.36, size.width, size.height * 0.22),
      Path()
        ..moveTo(0, size.height * 0.58)
        ..cubicTo(size.width * 0.35, size.height * 0.52, size.width * 0.55,
            size.height * 0.62, size.width, size.height * 0.52),
      Path()
        ..moveTo(size.width * 0.5, 0)
        ..cubicTo(size.width * 0.56, size.height * 0.3, size.width * 0.52,
            size.height * 0.6, size.width * 0.62, size.height),
      Path()
        ..moveTo(size.width * 0.76, 0)
        ..cubicTo(size.width * 0.80, size.height * 0.3, size.width * 0.78,
            size.height * 0.62, size.width * 0.90, size.height),
      Path()
        ..moveTo(0, size.height * 0.82)
        ..cubicTo(size.width * 0.4, size.height * 0.86, size.width * 0.7,
            size.height * 0.80, size.width, size.height * 0.92),
    ];
    final roadPaint = Paint()
      ..color = const Color(0xFFFAF7F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    for (final r in roads) {
      canvas.drawPath(r, roadPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
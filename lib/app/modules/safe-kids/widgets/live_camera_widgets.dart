import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/parent_dashboard_controller.dart';
import 'parent_dashboard_widgets.dart';


class KsLiveCameraTab extends GetView<ParentDashboardController> {
  const KsLiveCameraTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isLive = controller.isCameraLive.value;

      return Column(
        children: [
          KsCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KsSectionHeader(
                  icon: Icons.videocam_rounded,
                  title: "Aarav's Camera Feed",
                  trailing: isLive
                      ? const KsPill(
                    text: 'LIVE • Active Session',
                    color: Colors.white,
                    background: KsColors.red,
                    showDot: true,
                  )
                      : const KsPill(
                    text: 'SESSION INACTIVE',
                    color: KsColors.muted,
                    background: KsColors.fieldBg,
                    borderColor: KsColors.border,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 12),

                // ───────────────────────────────────────────── video frame
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 10.4,
                    child: isLive
                        ? const _LiveVideoFrame()
                        : const _IdleVideoFrame(),
                  ),
                ),
                const SizedBox(height: 12),

                const KsNoticeStrip(
                  text: 'Notice: Child device displays an active camera '
                      'indicator. Silent viewing is restricted by OS policies.',
                ),
                const SizedBox(height: 13),

                Row(
                  children: [
                    Expanded(
                      child: KsPrimaryButton(
                        label: isLive ? 'Stop Session' : 'Start Session',
                        icon: isLive
                            ? Icons.stop_circle_outlined
                            : Icons.videocam_rounded,
                        color: isLive ? KsColors.red : KsColors.primary,
                        onTap: controller.toggleCameraSession,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: KsGhostButton(
                        label: 'Switch Camera',
                        icon: Icons.cameraswitch_rounded,
                        onTap: () {}, // TODO: front/rear camera switch
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () {}, // TODO: fullscreen player
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(46, 44),
                          side: const BorderSide(color: KsColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Icon(
                          Icons.open_in_full_rounded,
                          size: 17,
                          color: KsColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          KsCard(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const KsStatusRow(
                  label: 'Connection Quality',
                  value: 'Excellent (latency ~180ms)',
                  valueIcon: Icons.signal_cellular_alt_rounded,
                ),
                const KsStatusRow(
                  label: 'Child Action State',
                  value: 'Active • App in foreground',
                  valueIcon: Icons.check_rounded,
                ),
                const KsStatusRow(
                  label: 'Camera Permission',
                  value: 'Granted (Android/iOS approved)',
                  showDivider: true,
                ),
                const SizedBox(height: 10),
                const KsFootnote(
                  text: 'Note: Video streaming uses existing WebRTC calling '
                      'components. Sessions are encrypted end-to-end.',
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _LiveVideoFrame extends StatelessWidget {
  const _LiveVideoFrame();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // TODO: yahan RTCVideoView / actual stream widget aayega
        Image.network(
          'https://images.unsplash.com/photo-1503454537195-1dcabb73ffb9'
              '?auto=format&fit=crop&w=1200&q=80',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(
            color: Color(0xFF2A2840),
            child: Center(
              child: Icon(
                Icons.videocam_rounded,
                color: Colors.white54,
                size: 42,
              ),
            ),
          ),
        ),

        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(11, 9, 11, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99000000), Color(0x00000000)],
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    "Aarav's Device  •  Rear Camera",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '1080p • 30fps • 84%',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.battery_full_rounded,
                  color: Colors.white,
                  size: 12,
                ),
              ],
            ),
          ),
        ),

        // bottom HUD — duration + timestamp
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(11, 22, 11, 9),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xA6000000), Color(0x00000000)],
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'Live streaming • 01:24 duration',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'Today, 12:36 PM',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _IdleVideoFrame extends StatelessWidget {
  const _IdleVideoFrame();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF25233A), Color(0xFF15141F)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.videocam_off_rounded,
              color: Colors.white70,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Camera preview',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Preview appears during an approved session',
            style: TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ),
    );
  }
}
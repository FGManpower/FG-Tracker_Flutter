import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide navigator;
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../controller/local_camera_controller.dart';
import '../../widgets/parent_dashboard_widgets.dart';

class KsLiveCameraTab extends StatefulWidget {
  const KsLiveCameraTab({super.key});

  @override
  State<KsLiveCameraTab> createState() => _KsLiveCameraTabState();
}

class _KsLiveCameraTabState extends State<KsLiveCameraTab> {
  late final LocalCameraController cameraController;

  @override
  void initState() {
    super.initState();
    cameraController = Get.put(LocalCameraController());
  }

  Future<void> openFullscreen() async {
    if (!cameraController.isCameraLive.value) return;

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );

    try {
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _CameraFullscreenPage(
            cameraController: cameraController,
          ),
        ),
      );
    } finally {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.edgeToEdge,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isLive = cameraController.isCameraLive.value;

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
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 10.4,
                    child: isLive ||
                            cameraController.isInitializing.value ||
                            cameraController.cameraError.value != null
                        ? _LiveVideoFrame(
                            cameraController: cameraController,
                          )
                        : const _IdleVideoFrame(),
                  ),
                ),
                const SizedBox(height: 12),
                const KsNoticeStrip(
                  text: 'Notice: Camera is active on this device. '
                      'Camera access is controlled by OS permissions.',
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
                        onTap: () {
                          cameraController.toggleCameraSession();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: KsGhostButton(
                        label: 'Switch Camera',
                        icon: Icons.cameraswitch_rounded,
                        onTap: () {
                          if (isLive) {
                            cameraController.switchCamera();
                          } else {
                            Get.snackbar(
                              'Camera Inactive',
                              'Start the camera session first.',
                              snackPosition: SnackPosition.BOTTOM,
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () {
                          if (isLive) {
                            openFullscreen();
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(46, 44),
                          side: const BorderSide(
                            color: KsColors.border,
                          ),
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
                KsStatusRow(
                  label: 'Connection Quality',
                  value: 'Local camera preview',
                  valueIcon: Icons.signal_cellular_alt_rounded,
                ),
                KsStatusRow(
                  label: 'Camera State',
                  value: isLive ? 'Active' : 'Inactive',
                  valueIcon: Icons.check_rounded,
                ),
                const KsStatusRow(
                  label: 'Camera Permission',
                  value: 'Device permission required',
                  showDivider: true,
                ),
                const SizedBox(height: 10),
                const KsFootnote(
                  text: 'Note: This is a local camera preview. '
                      'Remote child-device streaming requires '
                      'WebRTC peer connection integration.',
                ),
              ],
            ),
          ),
        ],
      );
    });
  }

  @override
  void dispose() {
    if (Get.isRegistered<LocalCameraController>()) {
      Get.delete<LocalCameraController>();
    }

    super.dispose();
  }
}

// LIVE CAMERA PREVIEW

class _LiveVideoFrame extends StatelessWidget {
  final LocalCameraController cameraController;

  const _LiveVideoFrame({
    required this.cameraController,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (cameraController.isInitializing.value) {
        return const ColoredBox(
          color: Color(0xFF15141F),
          child: Center(
            child: CircularProgressIndicator(
              color: Colors.white,
            ),
          ),
        );
      }

      if (cameraController.cameraError.value != null) {
        return const ColoredBox(
          color: Color(0xFF15141F),
          child: Center(
            child: Text(
              'Unable to access camera',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          RTCVideoView(
            cameraController.renderer,
            objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            mirror: cameraController.isFrontCamera.value,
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
                  colors: [
                    Color(0x99000000),
                    Color(0x00000000),
                  ],
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Device • Local Camera',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.circle,
                    size: 8,
                    color: Colors.red,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (cameraController.isSwitching.value)
            const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
              ),
            ),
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
                  colors: [
                    Color(0xA6000000),
                    Color(0x00000000),
                  ],
                ),
              ),
              child: Text(
                cameraController.isFrontCamera.value
                    ? 'Front Camera'
                    : 'Rear Camera',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

// FULLSCREEN CAMERA


class _CameraFullscreenPage extends StatelessWidget {
  final LocalCameraController cameraController;

  const _CameraFullscreenPage({
    required this.cameraController,
  });

  Future<void> _stopSession(BuildContext context) async {
    await cameraController.stopCamera();

    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        final isLive = cameraController.isCameraLive.value;
        final isSwitching = cameraController.isSwitching.value;
        final isFront = cameraController.isFrontCamera.value;

        return Stack(
          fit: StackFit.expand,
          children: [
            // ─────────────────────────────────
            // FULLSCREEN CAMERA PREVIEW
            // ─────────────────────────────────

            if (isLive)
              RTCVideoView(
                cameraController.renderer,
                objectFit:
                RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                mirror: isFront,
              )
            else
              const ColoredBox(
                color: Color(0xFF15141F),
                child: Center(
                  child: Icon(
                    Icons.videocam_off_rounded,
                    color: Colors.white54,
                    size: 48,
                  ),
                ),
              ),

            // ─────────────────────────────────
            // TOP GRADIENT
            // ─────────────────────────────────

            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 125,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.65),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ─────────────────────────────────
            // TOP HEADER
            // ─────────────────────────────────

            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      // LIVE INDICATOR
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.48),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              height: 8,
                              width: 8,
                              decoration: const BoxDecoration(
                                color: Colors.redAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'LIVE CAMERA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // MINIMIZE BUTTON
                      _FullscreenIconButton(
                        icon: Icons.fullscreen_exit_rounded,
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ─────────────────────────────────
            // CAMERA SWITCHING LOADER
            // ─────────────────────────────────

            if (isSwitching)
              const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              ),

            // ─────────────────────────────────
            // BOTTOM GRADIENT
            // ─────────────────────────────────

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 300,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.90),
                        Colors.black.withOpacity(0.35),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ─────────────────────────────────
            // BOTTOM CAMERA DETAILS + CONTROLS
            // ─────────────────────────────────

            Positioned(
              left: 16,
              right: 16,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // CAMERA INFORMATION
                      Row(
                        children: [
                          const Icon(
                            Icons.videocam_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 7),
                          const Expanded(
                            child: Text(
                              'My Device • Local Camera',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            isFront ? 'Front Camera' : 'Rear Camera',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // CONNECTION QUALITY + CAMERA STATE
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xDD191919),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.13),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _FullscreenStatusItem(
                                icon: Icons.signal_cellular_alt_rounded,
                                label: 'Connection Quality',
                                value: 'Local Preview',
                                valueColor: Colors.white,
                              ),
                            ),

                            Container(
                              height: 42,
                              width: 1,
                              color: Colors.white24,
                            ),

                            const SizedBox(width: 14),

                            Expanded(
                              child: _FullscreenStatusItem(
                                icon: Icons.videocam_rounded,
                                label: 'Camera State',
                                value: isLive ? 'Active' : 'Inactive',
                                valueColor: isLive
                                    ? const Color(0xFF58D68D)
                                    : Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // CAMERA SWITCH + STOP SESSION
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: OutlinedButton.icon(
                                onPressed: isLive && !isSwitching
                                    ? cameraController.switchCamera
                                    : null,
                                icon: const Icon(
                                  Icons.cameraswitch_rounded,
                                  size: 21,
                                ),
                                label: const Text(
                                  'Switch Camera',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  disabledForegroundColor:
                                  Colors.white38,
                                  backgroundColor:
                                  Colors.white.withOpacity(0.12),
                                  side: BorderSide(
                                    color: Colors.white.withOpacity(0.35),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: ElevatedButton.icon(
                                onPressed: isLive
                                    ? () => _stopSession(context)
                                    : null,
                                icon: const Icon(
                                  Icons.stop_circle_outlined,
                                  size: 21,
                                ),
                                label: const Text(
                                  'Stop Session',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFCE3545),
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: Colors.grey,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// FULLSCREEN ICON BUTTON
// ═══════════════════════════════════════════════════════════════

class _FullscreenIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _FullscreenIconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.55),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          width: 44,
          child: Icon(
            icon,
            color: Colors.white,
            size: 23,
          ),
        ),
      ),
    );
  }
}

class _FullscreenStatusItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  const _FullscreenStatusItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              color: Colors.white70,
              size: 15,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13,
            fontWeight: FontWeight.w800,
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
          colors: [
            Color(0xFF25233A),
            Color(0xFF15141F),
          ],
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
            style: TextStyle(
              color: Colors.white54,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

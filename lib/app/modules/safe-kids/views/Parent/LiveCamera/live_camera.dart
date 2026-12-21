import 'package:fgtracker/app/modules/safe-kids/controller/safe_kid_camera_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';


import '../../../widgets/parent_dashboard_widgets.dart';

class KsLiveCameraTab extends StatefulWidget {
  final String childName;

  const KsLiveCameraTab({
    super.key,
    this.childName = 'Child',
  });

  @override
  State<KsLiveCameraTab> createState() =>
      _KsLiveCameraTabState();
}

class _KsLiveCameraTabState
    extends State<KsLiveCameraTab> {
  late final SafeKidCameraController cameraController;

  @override
  void initState() {
    super.initState();

    cameraController =
        Get.find<SafeKidCameraController>();
  }

  Future<void> openFullscreen() async {
    if (!cameraController.isCameraLive.value) {
      return;
    }

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );

    try {
      if (!mounted) {
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _CameraFullscreenPage(
            cameraController: cameraController,
            childName: widget.childName,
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
      final isLive =
          cameraController.isCameraLive.value;

      final isWaiting =
          cameraController.isWaitingForChild.value;

      final isInitializing =
          cameraController.isInitializing.value;

      final hasError =
          cameraController.cameraError.value != null;

      final canShowVideo =
          isLive &&
              cameraController.isRemoteStreamAvailable;

      final buttonLabel = isLive
          ? 'Stop Session'
          : isWaiting
          ? 'Cancel Request'
          : 'Start Session';

      final buttonIcon = isLive || isWaiting
          ? Icons.stop_circle_outlined
          : Icons.videocam_rounded;

      return Column(
        children: [
          KsCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                KsSectionHeader(
                  icon: Icons.videocam_rounded,
                  title:
                  "${widget.childName}'s Camera Feed",
                  trailing: _buildSessionPill(
                    isLive: isLive,
                    isWaiting: isWaiting,
                  ),
                ),

                const SizedBox(height: 12),

                ClipRRect(
                  borderRadius:
                  BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 10.4,
                    child: isInitializing ||
                        hasError ||
                        isWaiting ||
                        canShowVideo ||
                        cameraController
                            .cameraState ==
                            "OFF"
                        ? _RemoteVideoFrame(
                      cameraController:
                      cameraController,
                      childName:
                      widget.childName,
                    )
                        : const _IdleVideoFrame(),
                  ),
                ),

                const SizedBox(height: 12),

                const KsNoticeStrip(
                  text:
                  'Notice: Camera access is controlled '
                      'by the child device and operating system '
                      'permissions.',
                ),

                const SizedBox(height: 13),

                Row(
                  children: [
                    Expanded(
                      child: KsPrimaryButton(
                        label: buttonLabel,
                        icon: buttonIcon,
                        color: isLive || isWaiting
                            ? KsColors.red
                            : KsColors.primary,
                        onTap: () {
                          if (cameraController.isInitializing.value) {
                            return;
                          }

                          cameraController.toggleCameraSession();
                        },
                      ),
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: KsGhostButton(
                        label: 'Switch Camera',
                        icon:
                        Icons.cameraswitch_rounded,
                        onTap: () {
                          if (!cameraController.isCameraLive.value) {
                            Get.snackbar(
                              'Camera Unavailable',
                              'Start an active camera session first.',
                              snackPosition: SnackPosition.BOTTOM,
                            );
                            return;
                          }

                          if (cameraController.isSwitching.value) {
                            return;
                          }

                          cameraController.switchCamera();
                        },
                      ),
                    ),

                    const SizedBox(width: 8),

                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: isLive
                            ? openFullscreen
                            : null,
                        style:
                        OutlinedButton.styleFrom(
                          backgroundColor:
                          Colors.white,
                          padding: EdgeInsets.zero,
                          minimumSize:
                          const Size(46, 44),
                          side: BorderSide(
                            color: isLive
                                ? KsColors.border
                                : KsColors.muted,
                          ),
                          shape:
                          RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(
                              12,
                            ),
                          ),
                        ),
                        child: Icon(
                          Icons.open_in_full_rounded,
                          size: 17,
                          color: isLive
                              ? KsColors.primary
                              : KsColors.muted,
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
            padding: const EdgeInsets.fromLTRB(
              16,
              4,
              16,
              14,
            ),
            child: Obx(() {
              final cameraState =
                  cameraController.cameraState;

              final cameraLabel =
                  cameraController.cameraLabel;

              final status =
                  cameraController.sessionStatus;

              final quality =
                  cameraController
                      .connectionQuality
                      .value;

              return Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  KsStatusRow(
                    label: 'Connection Quality',
                    value: quality,
                    valueIcon:
                    Icons.signal_cellular_alt_rounded,
                  ),

                  KsStatusRow(
                    label: 'Camera State',
                    value: cameraLabel,
                    valueIcon: cameraState == "OFF"
                        ? Icons.videocam_off_rounded
                        : Icons.check_rounded,
                  ),

                  KsStatusRow(
                    label: 'Session Status',
                    value: status,
                    valueIcon: status == "ACTIVE"
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                  ),

                  const KsStatusRow(
                    label: 'Camera Permission',
                    value:
                    'Controlled on child device',
                    showDivider: true,
                  ),

                  const SizedBox(height: 10),

                  const KsFootnote(
                    text:
                    'Note: Video is received from the '
                        'child device through a WebRTC session. '
                        'The child can turn the camera off at '
                        'any time.',
                  ),
                ],
              );
            }),
          ),
        ],
      );
    });
  }

  Widget _buildSessionPill({
    required bool isLive,
    required bool isWaiting,
  }) {
    if (isLive) {
      return const KsPill(
        text: 'LIVE • Active Session',
        color: Colors.white,
        background: KsColors.red,
        showDot: true,
      );
    }

    if (isWaiting) {
      return const KsPill(
        text: 'WAITING FOR CHILD',
        color: Colors.white,
        background: Colors.orange,
        showDot: true,
      );
    }

    return const KsPill(
      text: 'SESSION INACTIVE',
      color: KsColors.muted,
      background: KsColors.fieldBg,
      borderColor: KsColors.border,
      fontSize: 9,
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// REMOTE VIDEO FRAME
// ═══════════════════════════════════════════════════════════════

class _RemoteVideoFrame extends StatelessWidget {
  final SafeKidCameraController cameraController;
  final String childName;

  const _RemoteVideoFrame({
    required this.cameraController,
    required this.childName,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isInitializing =
          cameraController.isInitializing.value;

      final isWaiting =
          cameraController.isWaitingForChild.value;

      final isSwitching =
          cameraController.isSwitching.value;

      final cameraState =
          cameraController.cameraState;

      final hasRemoteStream =
          cameraController.isRemoteStreamAvailable;

      final error =
          cameraController.cameraError.value;

      if (isInitializing) {
        return const ColoredBox(
          color: Color(0xFF15141F),
          child: Center(
            child: CircularProgressIndicator(
              color: Colors.white,
            ),
          ),
        );
      }

      if (error != null) {
        return ColoredBox(
          color: const Color(0xFF15141F),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      }

      if (isWaiting) {
        return const ColoredBox(
          color: Color(0xFF15141F),
          child: Center(
            child: Column(
              mainAxisAlignment:
              MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  color: Colors.white,
                ),
                SizedBox(height: 14),
                Text(
                  'Waiting for child approval',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'The child must accept the camera request',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (cameraState == "OFF" ||
          !hasRemoteStream) {
        return const ColoredBox(
          color: Color(0xFF15141F),
          child: Center(
            child: Column(
              mainAxisAlignment:
              MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.videocam_off_rounded,
                  color: Colors.white54,
                  size: 44,
                ),
                SizedBox(height: 11),
                Text(
                  'Camera Off',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'The child has disabled camera sharing',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          RTCVideoView(
            cameraController.renderer,
            objectFit:
            RTCVideoViewObjectFit
                .RTCVideoViewObjectFitCover,
            mirror: false,
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                11,
                9,
                11,
                20,
              ),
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
                  Expanded(
                    child: Text(
                      "$childName's Device • Remote Camera",
                      maxLines: 1,
                      overflow:
                      TextOverflow.ellipsis,
                      style: const TextStyle(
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

          if (isSwitching)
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
              padding: const EdgeInsets.fromLTRB(
                11,
                22,
                11,
                9,
              ),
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
                cameraController.cameraLabel,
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

// ═══════════════════════════════════════════════════════════════
// FULLSCREEN REMOTE CAMERA
// ═══════════════════════════════════════════════════════════════

class _CameraFullscreenPage extends StatelessWidget {
  final SafeKidCameraController cameraController;
  final String childName;

  const _CameraFullscreenPage({
    required this.cameraController,
    required this.childName,
  });

  Future<void> _stopSession(
      BuildContext context,
      ) async {
    await cameraController.stopCameraSession(
      reason: "parent_stopped",
    );

    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        final isLive =
            cameraController.isCameraLive.value;

        final isSwitching =
            cameraController.isSwitching.value;

        final hasRemoteStream =
            cameraController.isRemoteStreamAvailable;

        final isCameraOff =
            cameraController.cameraState == "OFF";

        final cameraLabel =
            cameraController.cameraLabel;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (isLive &&
                hasRemoteStream &&
                !isCameraOff)
              RTCVideoView(
                cameraController.renderer,
                objectFit:
                RTCVideoViewObjectFit
                    .RTCVideoViewObjectFitCover,
                mirror: false,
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

            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding:
                  const EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    0,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding:
                        const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                          Colors.black.withOpacity(
                            0.48,
                          ),
                          borderRadius:
                          BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white
                                .withOpacity(0.15),
                          ),
                        ),
                        child: Row(
                          mainAxisSize:
                          MainAxisSize.min,
                          children: [
                            Container(
                              height: 8,
                              width: 8,
                              decoration:
                              const BoxDecoration(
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
                                fontWeight:
                                FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      _FullscreenIconButton(
                        icon: Icons
                            .fullscreen_exit_rounded,
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (isSwitching)
              const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              ),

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

            Positioned(
              left: 16,
              right: 16,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding:
                  const EdgeInsets.only(
                    bottom: 18,
                  ),
                  child: Column(
                    mainAxisSize:
                    MainAxisSize.min,
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.videocam_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              "$childName's Device • Remote Camera",
                              maxLines: 1,
                              overflow:
                              TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight:
                                FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            cameraLabel,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight:
                              FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      Container(
                        padding:
                        const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xDD191919),
                          borderRadius:
                          BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white
                                .withOpacity(0.13),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child:
                              _FullscreenStatusItem(
                                icon: Icons
                                    .signal_cellular_alt_rounded,
                                label:
                                'Connection Quality',
                                value: cameraController
                                    .connectionQuality
                                    .value,
                                valueColor:
                                Colors.white,
                              ),
                            ),
                            Container(
                              height: 42,
                              width: 1,
                              color: Colors.white24,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child:
                              _FullscreenStatusItem(
                                icon: Icons
                                    .videocam_rounded,
                                label: 'Camera State',
                                value: cameraLabel,
                                valueColor:
                                isLive
                                    ? const Color(
                                  0xFF58D68D,
                                )
                                    : Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child:
                              OutlinedButton.icon(
                                onPressed: isLive &&
                                    !isSwitching
                                    ? cameraController
                                    .switchCamera
                                    : null,
                                icon: const Icon(
                                  Icons
                                      .cameraswitch_rounded,
                                  size: 21,
                                ),
                                label: const Text(
                                  'Switch Camera',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight:
                                    FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton
                                    .styleFrom(
                                  foregroundColor:
                                  Colors.white,
                                  disabledForegroundColor:
                                  Colors.white38,
                                  backgroundColor:
                                  Colors.white
                                      .withOpacity(0.12),
                                  side: BorderSide(
                                    color: Colors.white
                                        .withOpacity(0.35),
                                  ),
                                  shape:
                                  RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius
                                        .circular(
                                      14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child:
                              ElevatedButton.icon(
                                onPressed: isLive
                                    ? () => _stopSession(
                                  context,
                                )
                                    : null,
                                icon: const Icon(
                                  Icons
                                      .stop_circle_outlined,
                                  size: 21,
                                ),
                                label: const Text(
                                  'Stop Session',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight:
                                    FontWeight.w800,
                                  ),
                                ),
                                style: ElevatedButton
                                    .styleFrom(
                                  backgroundColor:
                                  const Color(
                                    0xFFCE3545,
                                  ),
                                  foregroundColor:
                                  Colors.white,
                                  disabledBackgroundColor:
                                  Colors.grey,
                                  elevation: 0,
                                  shape:
                                  RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius
                                        .circular(
                                      14,
                                    ),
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
// FULLSCREEN BUTTON
// ═══════════════════════════════════════════════════════════════

class _FullscreenIconButton
    extends StatelessWidget {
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

// ═══════════════════════════════════════════════════════════════
// FULLSCREEN STATUS ITEM
// ═══════════════════════════════════════════════════════════════

class _FullscreenStatusItem
    extends StatelessWidget {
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
      crossAxisAlignment:
      CrossAxisAlignment.start,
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
                overflow:
                TextOverflow.ellipsis,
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

// ═══════════════════════════════════════════════════════════════
// IDLE FRAME
// ═══════════════════════════════════════════════════════════════

class _IdleVideoFrame
    extends StatelessWidget {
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
        mainAxisAlignment:
        MainAxisAlignment.center,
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
            'Camera session inactive',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Start a session to request the child camera',
            textAlign: TextAlign.center,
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
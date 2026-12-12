import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/parent_dashboard_controller.dart';
import 'parent_dashboard_widgets.dart';


class KsSurroundingAudioTab extends GetView<ParentDashboardController> {
  const KsSurroundingAudioTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isLive = controller.isAudioLive.value;

      return Column(
        children: [
          KsCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─────────────────────── header + LIVE / INACTIVE pill
                KsSectionHeader(
                  icon: Icons.mic_none_rounded,
                  title: 'Surrounding Audio',
                  trailing: isLive
                      ? const KsPill(
                    text: 'LIVE • Listening',
                    color: Colors.white,
                    background: KsColors.green,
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
                const SizedBox(height: 14),

                // ──────────────────────────── waveform + timer panel
                // Sirf waveform + timer grey panel ke andar (Figma jaisa).
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: KsColors.fieldBg,
                    borderRadius: BorderRadius.circular(KsColors.rInner),
                    border: Border.all(color: KsColors.border),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _Waveform(active: isLive),
                      _TimerChip(active: isLive),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ─────────── sound level / quality — white card par (panel ke bahar)
                const Center(
                  child: Text(
                    'Sound Level: Low (34 dB) • Real-time streaming',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: KsColors.body,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                const Center(
                  child: Text(
                    'Audio Quality: High • Low Latency',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: KsColors.body,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // ──────────────────────────────────────── OS policy notice
                const KsNoticeStrip(
                  text: 'Notice: Child device displays an active audio '
                      'indicator. Silent audio listening is restricted by OS '
                      'policies.',
                ),
                // ── divider: notice ke neeche (Figma jaisa), phir buttons
                const SizedBox(height: 12),
                const Divider(height: 1, color: KsColors.border),
                const SizedBox(height: 12),

                // ────────────── Stop Listening + Parent Speaker Volume
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: KsPrimaryButton(
                        label: isLive ? 'Stop Listening' : 'Start Listening',
                        icon: isLive
                            ? Icons.stop_circle_outlined
                            : Icons.mic_rounded,
                        color: isLive ? KsColors.red : KsColors.primary,
                        onTap: controller.toggleAudioSession,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.volume_up_rounded,
                                size: 15,
                                color: KsColors.muted,
                              ),
                              Expanded(
                                child: Obx(
                                      () => SliderTheme(
                                    data: SliderThemeData(
                                      trackHeight: 3,
                                      activeTrackColor: KsColors.primary,
                                      inactiveTrackColor: KsColors.border,
                                      thumbColor: Colors.white,
                                      thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 6,
                                        elevation: 2,
                                      ),
                                      overlayShape:
                                      const RoundSliderOverlayShape(
                                        overlayRadius: 12,
                                      ),
                                    ),
                                    child: Slider(
                                      value: controller.parentVolume.value,
                                      onChanged: controller.setParentVolume,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            'Parent Speaker Volume',
                            style: TextStyle(
                              color: KsColors.muted,
                              fontSize: 8.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ───────────────────────────────── session status card
          KsCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const KsSectionHeader(
                  icon: Icons.graphic_eq_rounded,
                  title: 'Audio Session Information & Status',
                  fontSize: 13.5,
                ),
                const SizedBox(height: 2),
                const KsStatusRow(
                  label: 'Connection Status',
                  value: 'Connected (Socket.IO & WebRTC)',
                  valueIcon: Icons.signal_cellular_alt_rounded,
                ),
                const KsStatusRow(
                  label: 'Child Microphone',
                  value: 'Active • Background stream enabled',
                  valueIcon: Icons.check_rounded,
                ),
                const KsStatusRow(
                  label: 'Audio Permission',
                  value: 'Granted (Android/iOS approved)',
                  showDivider: false,
                ),
                const SizedBox(height: 4),
                const KsFootnote(
                  text: 'Note: Surrounding audio streams live environmental '
                      'sound from the child device microphone. Stream is '
                      'encrypted end-to-end.',
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

// ═══════════════════════════════════════════════ Waveform (purple → teal)
class _Waveform extends StatelessWidget {
  final bool active;

  const _Waveform({required this.active});

  /// Relative bar heights (half of the wave, mirror karke poora banta hai).
  static const List<double> _pattern = [
    0.18, 0.34, 0.22, 0.46, 0.62, 0.40, 0.55, 0.78, 0.60,
    0.86, 0.52, 0.70, 0.44, 0.30, 0.42, 0.26, 0.34, 0.20,
  ];

  @override
  Widget build(BuildContext context) {
    const colorA = Color(0xFF8B5CF6);
    const colorB = Color(0xFF3FB6C9);

    final bars = <Widget>[];

    // left → centre
    for (var i = 0; i < _pattern.length; i++) {
      final t = i / (_pattern.length - 1);
      bars.add(_bar(Color.lerp(colorA, colorB, t)!, _pattern[i]));
    }
    // centre → right (mirrored)
    for (var i = _pattern.length - 1; i >= 0; i--) {
      final t = i / (_pattern.length - 1);
      bars.add(_bar(Color.lerp(colorA, colorB, t)!, _pattern[i]));
    }

    return SizedBox(
      height: 84,
      child: Opacity(
        opacity: active ? 1 : 0.55,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: bars,
        ),
      ),
    );
  }

  Widget _bar(Color color, double factor) {
    return Container(
      width: 3.2,
      height: math.max(6, factor * 80),
      margin: const EdgeInsets.symmetric(horizontal: 1.4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════ timer chip
class _TimerChip extends StatelessWidget {
  final bool active;

  const _TimerChip({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: KsColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        // TODO: live timer ke liye stopwatch stream se replace karo
        active ? '01:42' : '00:00',
        style: const TextStyle(
          color: KsColors.dark,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
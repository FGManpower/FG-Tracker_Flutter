
import 'dart:async';
import 'dart:math' as math;

import 'package:get/get.dart';

class LocalSurroundingAudioController extends GetxController {
  final RxBool isListening = false.obs;

  final RxInt elapsedSeconds = 0.obs;

  final RxDouble parentVolume = 0.75.obs;

  final RxList<double> waveform = <double>[].obs;

  Timer? _durationTimer;
  Timer? _waveformTimer;

  final math.Random _random = math.Random();

  @override
  void onInit() {
    super.onInit();

    // Initial idle waveform
    waveform.assignAll(
      List.generate(36, (_) => 0.08),
    );
  }

  // ─────────────────────────────────────────
  // START / STOP LISTENING
  // ─────────────────────────────────────────

  void toggleListening() {
    if (isListening.value) {
      stopListening();
    } else {
      startListening();
    }
  }

  void startListening() {
    if (isListening.value) return;

    elapsedSeconds.value = 0;
    isListening.value = true;

    _startDurationTimer();
    _startWaveformAnimation();
  }

  void stopListening() {
    isListening.value = false;

    _durationTimer?.cancel();
    _durationTimer = null;

    _waveformTimer?.cancel();
    _waveformTimer = null;

    waveform.assignAll(
      List.generate(36, (_) => 0.08),
    );
  }

  // ─────────────────────────────────────────
  // TIMER
  // ─────────────────────────────────────────

  void _startDurationTimer() {
    _durationTimer?.cancel();

    _durationTimer = Timer.periodic(
      const Duration(seconds: 1),
          (_) {
        if (isListening.value) {
          elapsedSeconds.value++;
        }
      },
    );
  }

  String get formattedDuration {
    final minutes = elapsedSeconds.value ~/ 60;
    final seconds = elapsedSeconds.value % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  // ─────────────────────────────────────────
  // WAVEFORM ANIMATION
  // UI SIMULATION ONLY
  // ─────────────────────────────────────────

  void _startWaveformAnimation() {
    _waveformTimer?.cancel();

    _waveformTimer = Timer.periodic(
      const Duration(milliseconds: 140),
          (_) {
        if (!isListening.value) return;

        final values = List.generate(36, (index) {
          // Keep waveform roughly symmetric
          final mirrorIndex = index < 18
              ? index
              : 35 - index;

          final centerFactor =
              1 - (mirrorIndex / 22);

          final randomHeight = 0.15 +
              (_random.nextDouble() * 0.85);

          return (randomHeight * centerFactor)
              .clamp(0.08, 1.0);
        });

        waveform.assignAll(values);
      },
    );
  }

  // ─────────────────────────────────────────
  // PARENT SPEAKER VOLUME
  // ─────────────────────────────────────────

  void setParentVolume(double value) {
    parentVolume.value = value.clamp(0.0, 1.0);
  }

  @override
  void onClose() {
    _durationTimer?.cancel();
    _waveformTimer?.cancel();

    super.onClose();
  }
}

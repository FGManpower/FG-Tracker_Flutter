import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/Data/Services/surrounding_audio_state.dart';
import '../../controller/local_surrounding_audio_controller.dart';
import '../../widgets/parent_dashboard_widgets.dart';

class KsSurroundingAudioTab extends StatelessWidget {
  const KsSurroundingAudioTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller =
    Get.isRegistered<LocalSurroundingAudioController>()
        ? Get.find<LocalSurroundingAudioController>()
        : Get.put(LocalSurroundingAudioController());

    return Obx(() {
      final isLive = controller.isListening.value;

      final isLoading = controller.isLoading.value;

      final isAvailabilityLoading =
          controller.isAvailabilityLoading.value;

      final state = controller.sessionState.value;

      final canStop = controller.canStop;

      final canStart = controller.isSocketConnected &&
          controller.hasSelectedDevice &&
          !isLoading &&
          !isAvailabilityLoading &&
          state != SurroundingAudioState.stopping;

      return Column(
        children: [
          KsCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                KsSectionHeader(
                  icon: Icons.mic_none_rounded,
                  title: 'Surrounding Audio',
                  trailing: isLive
                      ? const KsPill(
                    text: 'LIVE',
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


                _DeviceSelection(
                  controller: controller,
                ),

                const SizedBox(height: 14),


                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: KsColors.fieldBg,
                    borderRadius: BorderRadius.circular(
                      KsColors.rInner,
                    ),
                    border: Border.all(
                      color: KsColors.border,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _Waveform(
                        controller: controller,
                      ),
                      Obx(
                            () => _TimerChip(
                          active: controller.isListening.value,
                          duration: controller.formattedDuration,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),


                Center(
                  child: Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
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
                    'Audio Quality: Not measured',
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


                const KsNoticeStrip(
                  text: 'Live audio requires child-device '
                      'permission and session approval. '
                      'Audio is not recorded or saved.',
                ),

                const SizedBox(height: 12),

                const Divider(
                  height: 1,
                  color: KsColors.border,
                ),

                const SizedBox(height: 12),


                if (controller.errorMessage.value.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      controller.errorMessage.value,
                      style: const TextStyle(
                        color: KsColors.red,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),


                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Opacity(
                        opacity: canStop || canStart ? 1.0 : 0.5,
                        child: KsPrimaryButton(
                          label: isLive
                              ? 'Stop Listening'
                              : canStop
                              ? 'Cancel'
                              : isLoading
                              ? 'Please Wait...'
                              : 'Start Listening',
                          icon: canStop
                              ? Icons.stop_circle_outlined
                              : Icons.mic_rounded,
                          color: canStop
                              ? KsColors.red
                              : KsColors.primary,
                          onTap: () {
                            if (canStop || canStart) {
                              controller.toggleListening();
                            }
                          },
                        ),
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
                                    data: const SliderThemeData(
                                      trackHeight: 3,
                                      activeTrackColor:
                                      KsColors.primary,
                                      inactiveTrackColor:
                                      KsColors.border,
                                      thumbColor: Colors.white,
                                      thumbShape:
                                      RoundSliderThumbShape(
                                        enabledThumbRadius: 6,
                                        elevation: 2,
                                      ),
                                      overlayShape:
                                      RoundSliderOverlayShape(
                                        overlayRadius: 12,
                                      ),
                                    ),
                                    child: Slider(
                                      value: controller
                                          .parentVolume.value,
                                      onChanged:
                                      controller.setParentVolume,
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


          KsCard(
            padding: const EdgeInsets.fromLTRB(
              16,
              14,
              16,
              14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const KsSectionHeader(
                  icon: Icons.graphic_eq_rounded,
                  title: 'Audio Session Information & Status',
                  fontSize: 13.5,
                ),

                const SizedBox(height: 2),


                KsStatusRow(
                  label: 'Selected Child',
                  value: controller.selectedChildName,
                  valueIcon: Icons.person_outline_rounded,
                ),


                KsStatusRow(
                  label: 'Connection Status',
                  value: controller.isSocketConnected
                      ? 'Connected'
                      : 'Not Connected',
                  valueIcon:
                  Icons.signal_cellular_alt_rounded,
                ),


                KsStatusRow(
                  label: 'Sharing Status',
                  value: isAvailabilityLoading
                      ? 'Checking...'
                      : controller
                      .availabilityError.value.isNotEmpty
                      ? 'Unable to Check'
                      : controller.hasAvailableDevices
                      ? 'Available'
                      : 'Not Available',
                  valueIcon: Icons.devices_rounded,
                ),


                KsStatusRow(
                  label: 'Available Devices',
                  value: controller.availableDevices.length
                      .toString(),
                  valueIcon: Icons.phone_android_rounded,
                ),


                KsStatusRow(
                  label: 'Session Status',
                  value: state.message,
                  valueIcon: Icons.info_outline_rounded,
                ),


                KsStatusRow(
                  label: 'Child Microphone',
                  value: isLive
                      ? 'Audio Session Active'
                      : 'Not Verified',
                  valueIcon: Icons.mic_none_rounded,
                ),


                const KsStatusRow(
                  label: 'Audio Permission',
                  value: 'Child Device Controlled',
                  showDivider: false,
                ),

                const SizedBox(height: 4),

                const KsFootnote(
                  text: 'Note: Sharing availability does not '
                      'mean the child microphone is active. '
                      'Live audio requires an approved session.',
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _DeviceSelection extends StatelessWidget {
  final LocalSurroundingAudioController controller;

  const _DeviceSelection({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final devices = controller.availableDevices.toList();

      final isLoading =
          controller.isAvailabilityLoading.value;

      final error =
          controller.availabilityError.value;

      final isLive =
          controller.isListening.value;

      final isSessionLoading =
          controller.isLoading.value;

      final waitingForApproval =
          controller.sessionState.value ==
              SurroundingAudioState.waitingForApproval;

      final isBusy =
          isLive || isSessionLoading || waitingForApproval;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Available Child Devices',
                  style: TextStyle(
                    color: KsColors.dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip: 'Refresh Devices',
                  onPressed: isLoading || isBusy
                      ? null
                      : controller.refreshAvailability,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: KsColors.primary,
                    size: 19,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),


          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: KsColors.primary,
                  ),
                ),
              ),
            )


          else if (error.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: KsColors.fieldBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: KsColors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    error,
                    style: const TextStyle(
                      color: KsColors.red,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  TextButton(
                    onPressed: isBusy
                        ? null
                        : controller.refreshAvailability,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )


          else if (devices.isEmpty)
              const KsNoticeStrip(
                text: 'Sharing Not Available',
              )


            else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: KsColors.fieldBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: KsColors.border,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,

                      value: controller.hasSelectedDevice
                          ? controller.selectedSharingId.value
                          : null,

                      hint: const Text(
                        'Select Device',
                        style: TextStyle(
                          color: KsColors.muted,
                          fontSize: 12,
                        ),
                      ),

                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: KsColors.muted,
                      ),

                      items: List.generate(
                        devices.length,
                            (index) {
                          final device = devices[index];

                          return DropdownMenuItem<String>(
                            value:
                            device['sharingId'].toString(),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.phone_android_rounded,
                                  size: 17,
                                  color: KsColors.primary,
                                ),

                                const SizedBox(width: 8),

                                Expanded(
                                  child: Text(
                                    controller.getDeviceName(
                                      device,
                                      index,
                                    ),
                                    overflow:
                                    TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: KsColors.dark,
                                      fontSize: 12,
                                      fontWeight:
                                      FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      onChanged: isBusy
                          ? null
                          : controller.selectDevice,
                    ),
                  ),
                ),

                const SizedBox(height: 8),


                const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: KsColors.green,
                    ),

                    SizedBox(width: 5),

                    Text(
                      'Sharing Available',
                      style: TextStyle(
                        color: KsColors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
        ],
      );
    });
  }
}


class _Waveform extends StatelessWidget {
  final LocalSurroundingAudioController controller;

  const _Waveform({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    const colorA = Color(0xFF8B5CF6);
    const colorB = Color(0xFF3FB6C9);

    return Obx(() {
      final values = controller.waveform.toList();

      final isActive =
          controller.isListening.value;

      return SizedBox(
        height: 84,
        child: Opacity(
          opacity: isActive ? 1 : 0.55,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              values.length,
                  (index) {
                final t = index < 18
                    ? index / 17
                    : (35 - index) / 17;

                final color = Color.lerp(
                  colorA,
                  colorB,
                  t.clamp(0.0, 1.0),
                )!;

                return AnimatedContainer(
                  duration:
                  const Duration(milliseconds: 130),

                  curve: Curves.easeInOut,

                  width: 3.2,

                  height: (values[index] * 80)
                      .clamp(6.0, 80.0),

                  margin: const EdgeInsets.symmetric(
                    horizontal: 1.4,
                  ),

                  decoration: BoxDecoration(
                    color: color,
                    borderRadius:
                    BorderRadius.circular(3),
                  ),
                );
              },
            ),
          ),
        ),
      );
    });
  }
}


class _TimerChip extends StatelessWidget {
  final bool active;
  final String duration;

  const _TimerChip({
    required this.active,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 9,
      ),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(10),

        border: Border.all(
          color: KsColors.border,
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.06,
            ),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Text(
        active ? duration : '00:00',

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
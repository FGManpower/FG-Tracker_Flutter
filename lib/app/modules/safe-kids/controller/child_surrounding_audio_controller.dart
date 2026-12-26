import 'package:get/get.dart';

import 'package:fgtracker/app/Data/Services/surrounding_audio_manager.dart';
import 'package:fgtracker/app/Data/Services/surrounding_audio_state.dart';

class ChildSurroundingAudioController extends GetxController {
  final SurroundingAudioManager manager =
  SurroundingAudioManager.register();

  final RxBool isStopping = false.obs;

  bool get isSharingEnabled =>
      manager.sharingEnabled.value;

  bool get isAudioActive =>
      manager.sessionState.value ==
          SurroundingAudioState.listening;

  String get formattedDuration =>
      manager.formattedDuration;

  String get statusMessage =>
      manager.sessionState.value.message;

  Future<void> stopSharing() async {
    if (isStopping.value) return;

    isStopping.value = true;

    try {
      manager.sharingEnabled.value = false;
      await manager.clearLocalSession();
    } finally {
      isStopping.value = false;
    }
  }
}
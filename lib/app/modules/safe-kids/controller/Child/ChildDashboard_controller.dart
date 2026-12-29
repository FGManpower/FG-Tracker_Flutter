import 'dart:async';
import 'dart:developer';
import 'package:fgtracker/app/Model/ProfileRes.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/safe_kid_camera_socket_service.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_child_webrtc_service.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_camera_manager.dart';
import 'package:fgtracker/app/Data/Services/surrounding_audio_manager.dart';
import 'package:fgtracker/app/modules/safe-kids/services/ShareUsageActivity.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/Model/GroupRes.dart';
import 'package:fgtracker/app/Data/Repositories/Profile_Repo.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SafeKidsChildDashboardController extends GetxController {
  SafeKidsChildDashboardController();

  static const _kAutoCamera = SafeKidCameraManager.kAutoCamera;

  static const _kDashboardActivity = 'safekid_dashboard_activity';

  static const _kSurroundingSound = 'safekid_surrounding_sound';

  SharedPreferences? _prefs;

  bool _closing = false;

  final SafeKidCameraManager cameraManager = SafeKidCameraManager.register();

  final SurroundingAudioManager surroundingAudioManager =
      SurroundingAudioManager.register();

  final Rxn<UserData> childProfile = Rxn<UserData>();
  final RxBool profileLoading = false.obs;

  RxBool get automaticCamera => cameraManager.automaticCamera;

  RxBool get cameraActive => cameraManager.cameraActive;

  RxBool get socketConnected => cameraManager.socketConnected;

  RxBool get cameraInitializing => cameraManager.cameraInitializing;

  RxBool get cameraSwitching => cameraManager.cameraSwitching;

  RxString get cameraState => cameraManager.cameraState;

  RxString get sessionStatus => cameraManager.sessionStatus;

  RxString get cameraMessage => cameraManager.cameraMessage;

  RxnString get currentSessionId => cameraManager.currentSessionId;

  final RxBool dashboardActivity = true.obs;

  RxBool get surroundingSound =>
      surroundingAudioManager.surroundingSoundPreference;

  final RxBool surroundingAudioLoading = false.obs;

  final RxBool surroundingGroupsLoading = false.obs;

  final RxString surroundingGroupError = ''.obs;

  bool get isSurroundingAudioActive => surroundingAudioManager.isListening;

  bool get isSurroundingAudioConnected =>
      surroundingAudioManager.socketConnected.value;

  String get surroundingAudioDuration =>
      surroundingAudioManager.formattedDuration;

  RxList<GroupsResData> get surroundingChildGroups =>
      surroundingAudioManager.childGroups;

  Rxn<int> get selectedSurroundingGroupId =>
      surroundingAudioManager.selectedChildGroupId;

  bool get hasValidSurroundingGroup =>
      surroundingAudioManager.hasValidChildGroup;

  bool get hasMultipleSurroundingGroups =>
      surroundingAudioManager.hasMultipleChildGroups;

  GroupsResData? get selectedSurroundingGroup =>
      surroundingAudioManager.selectedChildGroup;

  SafeKidCameraSocketService get socketService => cameraManager.socketService;

  SafeKidChildWebRtcService get webRtcService => cameraManager.webRtcService;

  RTCVideoRenderer get localRenderer => webRtcService.localRenderer;

  bool get isCameraSharing => cameraManager.isCameraSharing;

  String get childName {
    final name = childProfile.value?.name?.trim() ?? '';

    return name.isEmpty || name == 'null' ? 'Child' : name;
  }

  String get childProfileImage {
    final image = childProfile.value?.profileImage?.trim() ?? '';

    if (image.isEmpty || image == 'null') {
      return '';
    }

    if (image.startsWith('http://') || image.startsWith('https://')) {
      return image;
    }

    return '${ConstRes.aImageBaseUrl}$image';
  }

  String get bindingCode {
    final code = selectedSurroundingGroup?.groupCode?.trim() ?? '';

    return code.isEmpty || code == 'null' ? '—' : code;
  }

  @override
  void onInit() {
    super.onInit();

    unawaited(loadChildProfile());
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    try {
      _prefs = await SharedPreferences.getInstance();

      if (_closing) return;

      dashboardActivity.value = _prefs!.getBool(_kDashboardActivity) ?? true;

      final savedSurroundingSound =
          _prefs!.getBool(_kSurroundingSound) ?? false;

      surroundingAudioManager.setSurroundingSoundPreference(
        savedSurroundingSound,
      );

      log(
        '[SURROUNDING AUDIO] Restored saved preference: '
        '$savedSurroundingSound',
      );
    } catch (error) {
      log('[CHILD DASHBOARD] Preferences failed: $error');
    }

    if (_closing) return;

    unawaited(loadSurroundingGroups());

    try {
      await cameraManager.initialize();

      if (_closing) return;

      await Shareusageactivity().openUsagePermissionSettings();
    } catch (error) {
      log('[CAM] Bootstrap failed: $error');
    }
  }

  Future<void> loadSurroundingGroups({
    bool refresh = false,
  }) async {
    if (_closing || surroundingGroupsLoading.value) {
      return;
    }

    surroundingGroupsLoading.value = true;
    surroundingGroupError.value = '';

    try {
      final groupController = Get.isRegistered<GroupController>()
          ? Get.find<GroupController>()
          : Get.put(GroupController());



      if (refresh || !groupController.lastGroupFetchSucceeded.value) {
        await groupController.getGroupData();
      }

      if (_closing) return;

      if (!groupController.lastGroupFetchSucceeded.value) {
        surroundingAudioManager.updateChildGroups(
          <GroupsResData>[],
        );

        surroundingGroupError.value = 'Unable to load Safe Kids groups';

        return;
      }

      final groups = groupController.groupData.toList();

      surroundingAudioManager.updateChildGroups(groups);

      if (surroundingChildGroups.isEmpty) {
        surroundingGroupError.value = 'No eligible Safe Kids group found';

        return;
      }

      log(
        '[SURROUNDING AUDIO] Child groups loaded: '
        '${surroundingChildGroups.length}',
      );
    } catch (error) {
      if (_closing) return;

      surroundingAudioManager.updateChildGroups(
        <GroupsResData>[],
      );

      surroundingGroupError.value = 'Unable to load Safe Kids groups';

      log('[SURROUNDING AUDIO] Group loading failed');
    } finally {
      surroundingGroupsLoading.value = false;
    }
  }

  bool selectSurroundingGroup(int groupId) {
    if (_closing ||
        surroundingAudioLoading.value ||
        surroundingGroupsLoading.value ||
        surroundingAudioManager.sharingUpdating.value) {
      return false;
    }

    final selected = surroundingAudioManager.selectChildGroup(groupId);

    if (!selected) {
      Get.snackbar(
        'Surrounding Sound',
        'Unable to select this group right now.',
      );

      return false;
    }

    surroundingGroupError.value = '';

    return true;
  }

  Future<void> toggleAutomaticCamera(bool value) async {
    if (_closing) return;

    automaticCamera.value = value;

    try {
      if (!value) {
        await turnCameraOff(
          reason: 'child_disabled_camera',
        );
      }

      final prefs = _prefs ?? await SharedPreferences.getInstance();

      await prefs.setBool(_kAutoCamera, value);

      if (value) {
        await turnCameraOn();
      }
    } catch (error) {
      log('[CAM] Camera toggle failed: $error');
    }
  }

  void toggleDashboardActivity(bool value) {
    dashboardActivity.value = value;

    _prefs?.setBool(
      _kDashboardActivity,
      value,
    );
  }

  Future<void> toggleSurroundingSound(bool value) async {
    if (_closing ||
        surroundingAudioLoading.value ||
        surroundingAudioManager.sharingUpdating.value) {
      return;
    }

    surroundingAudioLoading.value = true;

    try {
      if (!value) {
        await stopSurroundingAudio();
        return;
      }

      if (surroundingGroupsLoading.value) {
        Get.snackbar(
          'Surrounding Sound',
          'Please wait while groups are loading.',
        );

        return;
      }

      if (!hasValidSurroundingGroup) {
        await loadSurroundingGroups(refresh: true);
      }

      if (_closing) return;

      if (surroundingChildGroups.isEmpty) {
        Get.snackbar(
          'Surrounding Sound',
          'No eligible Safe Kids group found.',
        );

        return;
      }

      if (!hasValidSurroundingGroup) {
        Get.snackbar(
          'Surrounding Sound',
          'Safe Kids group is not available.',
        );

        return;
      }

      await surroundingAudioManager.initialize();

      if (_closing) return;

      if (!surroundingAudioManager.isConnected) {
        Get.snackbar(
          'Surrounding Sound',
          'Unable to connect. Please try again.',
        );

        return;
      }

      if (!hasValidSurroundingGroup) {
        return;
      }

      final enabled = await surroundingAudioManager.enableSharing();

      if (_closing) return;

      if (enabled) {
        surroundingAudioManager.setSurroundingSoundPreference(
          true,
        );

        try {
          final prefs = _prefs ?? await SharedPreferences.getInstance();

          final saved = await prefs.setBool(_kSurroundingSound, true);

          log(
            '[SURROUNDING AUDIO] Saved preference (enabled): $saved',
          );
        } catch (error) {
          log(
            '[SURROUNDING AUDIO] Preference update failed: $error',
          );
        }
      }

      Get.snackbar(
        'Surrounding Sound',
        enabled
            ? 'Audio sharing is now enabled for this child.'
            : 'Unable to enable audio sharing.',
      );
    } catch (error) {
      log('[SURROUNDING AUDIO] Toggle failed');

      if (!_closing) {
        Get.snackbar(
          'Surrounding Sound',
          'Something went wrong. Please try again.',
        );
      }
    } finally {
      surroundingAudioLoading.value = false;
    }
  }

  Future<void> stopSurroundingAudio() async {
    surroundingAudioManager.setSurroundingSoundPreference(false);

    try {
      final stopped = await surroundingAudioManager.disableSharing();

      if (!stopped && !_closing) {
        final message = surroundingAudioManager.errorMessage.value;

        Get.snackbar(
          'Surrounding Sound',
          message.isNotEmpty ? message : 'Unable to confirm sharing stopped.',
        );
      }
    } catch (error) {
      log('[SURROUNDING AUDIO] Stop failed');

      if (!_closing) {
        Get.snackbar(
          'Surrounding Sound',
          'Unable to confirm audio sharing stopped.',
        );
      }
    } finally {
      try {
        final prefs = _prefs ?? await SharedPreferences.getInstance();

        final saved = await prefs.setBool(
          _kSurroundingSound,
          false,
        );

        log(
          '[SURROUNDING AUDIO] Saved preference (disabled): $saved',
        );
      } catch (error) {
        log(
          '[SURROUNDING AUDIO] Preference update failed: $error',
        );
      }
    }
  }

  Future<void> turnCameraOff({
    String reason = 'child_disabled_camera',
  }) async {
    await cameraManager.stopSession(reason: reason);

    cameraMessage.value = 'Camera sharing disabled';
  }

  Future<void> turnCameraOn() async {
    if (_closing || cameraActive.value || cameraInitializing.value) {
      return;
    }

    await cameraManager.initialize();

    cameraMessage.value = 'Waiting for a new camera request';
  }

  Future<void> stopSharing() async {
    await cameraManager.stopSession(
      reason: 'child_stopped',
    );
  }

  Future<void> loadChildProfile() async {
    if (_closing || profileLoading.value) return;

    profileLoading.value = true;

    try {
      final response = await ProfileRepo.getProfileData();

      if (_closing) return;

      if (response.status == true && response.data != null) {
        childProfile.value = response.data;
      }
    } catch (error) {
      log('[CHILD PROFILE] API failed: $error');
    } finally {
      if (!_closing) {
        profileLoading.value = false;
      }
    }
  }

  void sendSOSAlert() {}

  @override
  void onClose() {
    _closing = true;

    super.onClose();
  }
}

import 'dart:async';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'dart:developer';
import 'dart:io';
import 'dart:math' as math;
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/Core/values/Curve/walkie_painter.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Controller/walkieController.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Services/walkie_notification_manager.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/NoVoiceSeatDialog.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/WalkieBottomActions.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/Walkie_Talkie.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/group_info_bottom_sheet.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_plan_details.dart';
import 'package:fgtracker/app/Data/Services/walkie_talkie_trial_service.dart';
import 'package:fgtracker/app/Data/Services/active_chat_tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import '../../../Core/constant/pref_res.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../Core/constant/notification_holder.dart';

class GroupWalkieScreen extends StatefulWidget {
  const GroupWalkieScreen({super.key});

  @override
  State<GroupWalkieScreen> createState() => _GroupWalkieScreenState();
}

class _GroupWalkieScreenState extends State<GroupWalkieScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final controller = Get.put(GroupWalkieController());
  Map<String, dynamic>? args;
  bool _isPlaceholderImage(String url) {
    final lower = url.toLowerCase().trim();
    return lower.isEmpty ||
        lower == 'null' ||
        lower == 'undefined' ||
        lower.endsWith('/null') ||
        lower.contains('default-profile') ||
        lower.contains('default_profile') ||
        lower.contains('default-avatar') ||
        lower.contains('default_avatar') ||
        lower.contains('default-group') ||
        lower.contains('default_group') ||
        lower.contains('default.png') ||
        lower.contains('default-image') ||
        lower.contains('default_image');
  }

  String get _groupProfileUrl {
    final profile = (
        args?['groupProfile'] ??
            args?['groupImage'] ??
            ''
    ).toString().trim();

    if (_isPlaceholderImage(profile)) {
      return '';
    }

    if (profile.startsWith('http://') ||
        profile.startsWith('https://')) {
      return profile;
    }

    return '${ConstRes.aImageBaseUrl}$profile';
  }
  late final AnimationController _rippleController;
  late final AnimationController _pulseController;
  late final AnimationController _lockHintController;

  static const double _lockThreshold = 80.0;
  bool _hasLeft = false;
  bool _isDisposed = false;
  bool _pttInProgress = false;
  bool _isStopping = false;
  bool _wantsToTalk = false;
  final bool _allowPop = false;

  double _startY = 0.0;
  bool _isListenOnly = false;
  Timer? _trialTimer;
  int _trialRemainingSeconds = 3600;
  bool _isSubscribed = false;
  bool _canSpeak = true;

  bool _isTeamAdminWithoutSeat = false;
  int _teamPurchasedSeats = 0;
  int _teamAssignedSeats = 0;
  bool _trialDialogShown = false;
  bool _isMembersLoading = true;
  String? _userId;

  late final Worker _rippleWorker;
  late final Worker _pulseWorker;

  void _safeSetState(VoidCallback fn) {
    if (!mounted || _isDisposed) return;
    if (WidgetsBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks ||
        WidgetsBinding.instance.schedulerPhase ==
            SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isDisposed) {
          setState(fn);
        }
      });
    } else {
      setState(fn);
    }
  }

  Future<void> _handleGroupSwitch(Map<String, dynamic> newArgs) async {
    if (_isDisposed || !mounted) return;
    final newGroupId = newArgs['groupId']?.toString() ?? '';
    if (newGroupId.isEmpty) return;

    log('🔄 Seamlessly switching GroupWalkieScreen from ${controller.currentGroupId} to $newGroupId');

    // 1. Leave the old group's WebRTC session safely
    _hasLeft = true;
    try {
      if (_rippleController.isAnimating) _rippleController.stop();
      if (_pulseController.isAnimating) _pulseController.stop();
      if (_lockHintController.isAnimating) _lockHintController.stop();
    } catch (_) {}

    await GroupWalkieService.instance.leaveGroup();
    controller.reset();
    _hasLeft = false;

    // 2. Update screen arguments and state
    args = Map<String, dynamic>.from(newArgs);

    // Resolve group details if available in GroupController
    if (Get.isRegistered<GroupController>()) {
      final gc = Get.find<GroupController>();
      final match =
          gc.groupData.firstWhereOrNull((g) => g.id?.toString() == newGroupId);
      if (match != null) {
        args!['groupName'] =
            match.groupName ?? args!['groupName'] ?? appL10n.walkie_defaultGroupName;
        args!['groupDesc'] = match.groupDesc ?? '';
        args!['groupCode'] = match.groupCode ?? '';
        args!['groupProfile'] =
            args!['groupProfile'] ?? match.groupProfile ?? '';
      }
    }

    _safeSetState(() {});

    // 3. Setup controller for new group
    controller.setCurrentGroup(newGroupId);
    ActiveChatTracker.openWalkie(newGroupId);
    controller.setConnected(
        GroupWalkieService.instance.socket?.connected == true);

    final myId =
        Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    final myName =
        Global.storageServices.get(PrefConst.userName)?.toString() ?? appL10n.common_you;
    final myImage =
        Global.storageServices.get(PrefConst.profileImage)?.toString() ?? '';
    if (myId.isNotEmpty) {
      controller.addOrUpdateParticipant(
        WalkieParticipant(
          userId: myId,
          name: myName,
          image: myImage,
          isSpeaking: false,
          isListening: true,
        ),
      );
    }

    // 4. Start progressive initialization for new group
    await _runProgressiveInitialization(newGroupId);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    log('initState() initiated');
    WalkieNotificationManager.instance.setWalkieScreenActive(true);
    controller.onSwitchGroupRequested = _handleGroupSwitch;
    try {
      WakelockPlus.enable();
    } catch (_) {}

    if (Get.arguments is Map<String, dynamic>) {
      args = Get.arguments as Map<String, dynamic>;
      log('Arguments parsed successfully: $args');
      if (args?['isSubscribed'] != null) {
        _isSubscribed = args!['isSubscribed'] == true;
      }
    } else {
      log('Warning: No arguments map passed to view.');
    }

    _initTrialAndSubscription();

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      lowerBound: 0.95,
      upperBound: 1.05,
    );

    _lockHintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    String groupId = args?['groupId']?.toString() ?? '';
    if (Get.isRegistered<GroupController>()) {
      final gc = Get.find<GroupController>();
      if (groupId.isEmpty && gc.groupData.isNotEmpty) {
        final g = gc.groupData.first;
        groupId = g.id?.toString() ?? '';
        args = {
          'groupId': groupId,
          'groupName': g.groupName ?? appL10n.walkie_defaultGroupName,
          'groupDesc': g.groupDesc ?? '',
          'groupCode': g.groupCode ?? '',
          'isSubscribed': args?['isSubscribed'] ?? _isSubscribed,
          'groupProfile': args?['groupProfile'] ??
              gc.groupData.first.groupProfile ??
              '',
        };
      } else if (groupId.isNotEmpty &&
          (args?['groupName'] == null ||
              args?['groupName'] == 'Site Operations Team')) {
        final match =
            gc.groupData.firstWhereOrNull((g) => g.id?.toString() == groupId);
        if (match != null) {
          args ??= {};
          args!['groupName'] = match.groupName ?? appL10n.walkie_defaultGroupName;
          args!['groupDesc'] = match.groupDesc ?? '';
          args!['groupCode'] = match.groupCode ?? '';
        }
      }
    }

    if (groupId.isNotEmpty) {
      final groupName = args?['groupName']?.toString() ?? appL10n.walkie_defaultGroupName;
      log('Configuring active session for group ID: $groupId ($groupName)');
      controller.setCurrentGroup(groupId);
      ActiveChatTracker.openWalkie(groupId);

      // Stage 1: Immediate UI rendering, then schedule asynchronous progressive initialization
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed && mounted) {
          controller.setConnected(
              GroupWalkieService.instance.socket?.connected == true);

          final myId =
              Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
          final myName =
              Global.storageServices.get(PrefConst.userName)?.toString() ?? appL10n.common_you;
          final myImage =
              Global.storageServices.get(PrefConst.profileImage)?.toString() ?? '';
          if (myId.isNotEmpty) {
            controller.addOrUpdateParticipant(
              WalkieParticipant(
                userId: myId,
                name: myName,
                image: myImage,
                isSpeaking: false,
                isListening: true,
              ),
            );
          }

          _runProgressiveInitialization(groupId);
        }
      });
    } else {
      log('Error: Invalid Group ID. Returning to previous screen.');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          Get.offAllNamed(Routes.Home_Screen);
        }
        Get.snackbar(appL10n.common_error, appL10n.walkie_selectGroupFirst,
            snackPosition: SnackPosition.BOTTOM);
      });
    }

    _rippleWorker =
        everAll([controller.activeSpeakerId, controller.audioState], (_) {
      if (_isDisposed || !mounted) return;
      final isTalking = controller.isTalking;
      final hasActive = controller.hasActiveSpeaker;
      log('Ripple worker check: isTalking=$isTalking, hasActiveSpeaker=$hasActive');

      if (isTalking || hasActive) {
        if (!_rippleController.isAnimating) {
          log('Starting ripple animation loop');
          _rippleController.repeat();
        }
      } else {
        log('Stopping ripple animation loop');
        _rippleController.stop();
        _rippleController.reset();
      }
    });

    _pulseWorker = ever(controller.isPressed, (bool pressed) {
      if (_isDisposed || !mounted) return;
      log('Pulse worker triggered. PTT Button pressed state: $pressed');
      if (pressed && !controller.isSelfLocked.value) {
        log('PTT active. Starting pulsing animation');
        _pulseController.repeat(reverse: true);
      } else if (!pressed) {
        log('PTT inactive. Stopping pulsing animation');
        _pulseController.stop();
        _pulseController.animateTo(1.0,
            duration: const Duration(milliseconds: 150));
      }
    });
  }

  @override
  void dispose() {
    log('dispose() called');
    WidgetsBinding.instance.removeObserver(this);
    _isDisposed = true;
    _rippleWorker.dispose();
    _pulseWorker.dispose();
    _trialTimer?.cancel();
    _saveTrialRemainingSeconds();
    WalkieLaunchTracker.fromWalkieCall = false;
    WalkieNotificationManager.instance.setWalkieScreenActive(false);
    ActiveChatTracker.closeWalkie(controller.currentGroupId ?? args?['groupId']);
    if (controller.onSwitchGroupRequested == _handleGroupSwitch) {
      controller.onSwitchGroupRequested = null;
    }
    try {
      WakelockPlus.disable();
    } catch (_) {}
    _safeLeave();
    _rippleController.dispose();
    _pulseController.dispose();
    _lockHintController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    log('GroupWalkieScreen lifecycle state changed: $state');
    if (state == AppLifecycleState.resumed) {
      log('GroupWalkieScreen resumed from background/settings: re-checking mic permission silently');
      GroupWalkieService.instance.checkMicPermissionSilently();
      final currentGId = controller.currentGroupId ??
          args?['groupId']?.toString() ??
          GroupWalkieService.instance.currentGroupId;
      if (currentGId != null && currentGId.isNotEmpty) {
        log('GroupWalkieScreen resumed: ensuring active socket & group connection for $currentGId');
        GroupWalkieService.instance.joinGroup(currentGId);
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      if (_wantsToTalk ||
          controller.isPressed.value ||
          controller.isSelfLocked.value ||
          GroupWalkieService.instance.isTalking) {
        log('Stopping PTT transmission due to app backgrounding / interruption');
        _wantsToTalk = false;
        controller.forceUnlockAndReset();
        _stopTalking();
      }
    }
  }

  Future<void> _runProgressiveInitialization(String groupId) async {
    log('🚀 Progressive Initialization started for group: $groupId');
    controller.setInitStage(WalkieInitStage.checkingPrerequisites);

    // Stage 2: Lightweight Prerequisite Checks (silently check mic, network)
    final micState =
        await GroupWalkieService.instance.checkMicPermissionSilently();
    log('Stage 2: Mic permission status: $micState');

    if (_isDisposed || !mounted) return;

    // Stage 3: Load Channel Data asynchronously
    controller.setInitStage(WalkieInitStage.loadingChannel);
    _loadGroupMembersFromDb(groupId);

    if (_isDisposed || !mounted) return;

    // Stage 4: Initialize Connection & Audio
    controller.setInitStage(WalkieInitStage.connecting);
    final joined = await GroupWalkieService.instance.joinGroup(groupId);

    if (_isDisposed || !mounted) return;

    // Stage 5: Activate PTT Readiness
    if (joined) {
      if (micState == WalkieMicPermissionState.granted) {
        controller.setInitStage(WalkieInitStage.ready);
      } else {
        controller.setInitStage(WalkieInitStage.permissionRequired);
      }
    } else {
      controller.setInitStage(WalkieInitStage.failed);
    }
    log('🚀 Progressive Initialization completed with stage: ${controller.initStage.value}');
  }

  Future<void> _safeLeave() async {
    if (_hasLeft) {
      log('_safeLeave() skipped (already processed)');
      return;
    }
    log('Leaving room and cleaning assets...');
    _hasLeft = true;
    if (!_isDisposed) {
      try {
        if (_rippleController.isAnimating) _rippleController.stop();
        if (_pulseController.isAnimating) _pulseController.stop();
        if (_lockHintController.isAnimating) _lockHintController.stop();
      } catch (e) {
        log('Error stopping animations in _safeLeave: $e');
      }
    }
    await GroupWalkieService.instance.leaveGroup();
    controller.reset();
  }

  Future<void> _handleExitNavigation() async {
    log('Exit confirmed. Closing channel sessions...');
    if (Get.isDialogOpen == true) {
      Get.back();
    } else if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    await _safeLeave();

    if (!mounted) return;

    final bool isColdLaunch = WalkieLaunchTracker.fromWalkieCall &&
        (Get.previousRoute == Routes.Splash || !Navigator.of(context).canPop());

    WalkieLaunchTracker.fromWalkieCall = false;

    if (!isColdLaunch && Navigator.of(context).canPop()) {
      log('GroupWalkie: Popping back to previous screen.');
      Navigator.of(context).pop();
    } else {
      log('GroupWalkie: Cold launch or empty stack. Navigating to Home_Screen.');
      Get.offAllNamed(Routes.Home_Screen);
    }
  }

  Future<void> _onPTTPressed() async {
    log('PTT Touch initiated. Checking parameters...');
    if (_pttInProgress) {
      log('Block: PTT transaction already in progress.');
      return;
    }
    if (controller.isPressed.value) {
      log('Block: PTT is already pressed.');
      return;
    }
    if (controller.isSelfLocked.value) {
      log('Block: PTT is currently self-locked.');
      return;
    }
    if (controller.isChannelLocked.value) {
      log('Block: Channel is locked by admin.');
      return;
    }

    final isSocketLive = GroupWalkieService.instance.socket?.connected == true;
    if (isSocketLive && !controller.isConnected.value) {
      controller.setConnected(true);
    }

    if (!controller.isConnected.value && !isSocketLive) {
      log('Block: Socket is not connected / poor internet.');
      HapticFeedback.heavyImpact();
      controller.showNoInternetMessage();
      return;
    }

    if (controller.micPermissionState.value != WalkieMicPermissionState.granted) {
      log('Block: Microphone permission not granted. Showing permission dialog...');
      HapticFeedback.mediumImpact();
      final status = await Permission.microphone.status;
      final isPerm = status.isPermanentlyDenied ||
          status.isRestricted ||
          controller.micPermissionState.value ==
              WalkieMicPermissionState.permanentlyDenied;
      _showMicPermissionDialog(isPermanentlyDenied: isPerm);
      return;
    }

    if (_isTeamAdminWithoutSeat && !_canSpeak) {
      log('Block: User is Team Admin without an assigned voice seat.');
      HapticFeedback.heavyImpact();
      controller.showNoVoiceSeatMessage();
      NoVoiceSeatDialog.show(
        context: context,
        teamAssignedSeats: _teamAssignedSeats,
        teamPurchasedSeats: _teamPurchasedSeats,
      );
      return;
    }

    if (!_canSpeak && !_isSubscribed && _trialRemainingSeconds <= 0) {
      log('Block: Free trial ended / No active plan.');
      HapticFeedback.heavyImpact();
      controller.showTrialEndedMessage();
      _showFreeTrialEndedDialog();
      return;
    }

    // Block PTT when only 1 member (admin only) is in the group so trial is not wasted
    final int knownMemberCount = _allGroupMembers.isNotEmpty
        ? _allGroupMembers.length
        : (int.tryParse((args?['memberCount'] ?? '').toString()) ??
            controller.participants.length);
    if (!_isMembersLoading && knownMemberCount <= 1) {
      log('Block: Group has only 1 member (admin only). Prompting to add members.');
      HapticFeedback.heavyImpact();
      controller.showGenericErrorMessage(
        'Please add at least one member to this group to use Walkie-Talkie.',
      );
      _showAddMemberRequiredDialog();
      return;
    }

    if (controller.isMuted.value) {
      log('Block: User is muted.');
      HapticFeedback.heavyImpact();
      controller.showMutedMessage();
      return;
    }

    final selfId = (GroupWalkieService.instance.selfUserId ??
            Global.storageServices.get(PrefConst.userId)?.toString() ??
            '')
        .trim();
    final activeId = controller.activeSpeakerId.value.trim();
    if (activeId.isNotEmpty) {
      final isSelf = selfId.isNotEmpty &&
          (activeId == selfId ||
              (int.tryParse(activeId) != null &&
                  int.tryParse(activeId) == int.tryParse(selfId)));
      if (!isSelf) {
        log('Block: Channel occupied by ${controller.activeSpeakerName.value}');
        HapticFeedback.heavyImpact();
        controller.showBusyMessage(controller.activeSpeakerName.value);
        return;
      }
    }

    log('Triggering PTT Session...');
    _wantsToTalk = true;
    _pttInProgress = true;
    controller.setPressed(true);
    _lockHintController.repeat(reverse: true);
    HapticFeedback.mediumImpact();

    try {
      final ok = await GroupWalkieService.instance
          .startTalking()
          .timeout(const Duration(seconds: 4), onTimeout: () {
        log('⚠️ startTalking timed out after 4 seconds');
        return false;
      });
      log('PTT activation result: $ok');

      if (!_wantsToTalk && !controller.isSelfLocked.value) {
        log('Finger released before startTalking completed — stopping audio transmission immediately');
        await _stopTalking();
        return;
      }

      if (!ok) {
        log('Failed to start transmission. Reverting changes...');
        controller.setPressed(false);
        _lockHintController.stop();
        _lockHintController.reset();
      }
    } catch (e) {
      log('Error during PTT session activation: $e');
      controller.setPressed(false);
      _lockHintController.stop();
      _lockHintController.reset();
    } finally {
      _pttInProgress = false;
      if (!_wantsToTalk &&
          !controller.isSelfLocked.value &&
          (controller.isPressed.value || GroupWalkieService.instance.isTalking)) {
        await _stopTalking();
      }
    }
  }

  void _onPointerUpOrCancel() {
    _wantsToTalk = false;
    if (!controller.isSelfLocked.value) {
      controller.setDragOffset(0.0);
      _onPTTReleased();
    }
  }

  Future<void> _onPTTReleased() async {
    _wantsToTalk = false;
    log('PTT Touch released. Checking state...');
    if (!controller.isPressed.value && !_pttInProgress) {
      log('Release skipped: PTT is not pressed and not in progress.');
      return;
    }
    if (controller.isSelfLocked.value) {
      log('Release skipped: Channel is in locked-on state.');
      return;
    }
    HapticFeedback.lightImpact();
    await _stopTalking();
  }

  Future<void> _stopTalking() async {
    if (_isStopping) return;
    _isStopping = true;
    try {
      log('Stopping audio transmission and releasing lock state...');
      _wantsToTalk = false;
      controller.setPressed(false);
      _lockHintController.stop();
      _lockHintController.reset();
      controller.resetSelfLock();
      _pttInProgress = false;
      await GroupWalkieService.instance.stopTalking();
    } finally {
      _isStopping = false;
    }
  }

  Future<void> _unlockAndStop() async {
    log('Manual unlock and stop request received.');
    _wantsToTalk = false;
    controller.resetSelfLock();
    await _stopTalking();
  }

  void _onDragUpdate(double currentY) {
    if (!controller.isPressed.value) return;
    if (controller.isSelfLocked.value) return;

    double newOffset = _startY - currentY;
    if (newOffset < 0) newOffset = 0;

    controller.setDragOffset(newOffset);

    if (newOffset >= _lockThreshold) {
      _lockPTT();
    }
  }

  Future<void> _lockPTT() async {
    if (controller.isSelfLocked.value) return;
    log('🔒 PTT slide-to-lock threshold achieved! Activating channel lock...');
    HapticFeedback.heavyImpact();
    controller.setDragOffset(0.0);
    _pulseController.stop();
    _pulseController.animateTo(1.0,
        duration: const Duration(milliseconds: 150));

    controller.activateSelfLock(() {
      _autoExpireLock();
    });
  }

  Future<void> _autoExpireLock() async {
    if (!controller.isSelfLocked.value) return;
    log('⏳ Lock session duration expired. Releasing transmission channel...');
    HapticFeedback.heavyImpact();
    controller.showLockExpiredMessage();
    controller.resetSelfLock();
    controller.setPressed(false);
    _lockHintController.stop();
    _lockHintController.reset();
    await GroupWalkieService.instance.stopTalking();
  }

  @override
  Widget build(BuildContext context) {
    log('Executing build pipeline...');
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) async {
        log('OnPopInvoked triggered. didPop=$didPop');
        if (didPop) return;
        showExitDialog(
          onTap: () => _handleExitNavigation(),
        );
      },
      child: Scaffold(
        backgroundColor: bgLight,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool isLandscapeWide = constraints.maxWidth >= 720 &&
                  constraints.maxWidth > constraints.maxHeight;

              log('Device orientation metrics: isLandscapeWide=$isLandscapeWide, maxWidth=${constraints.maxWidth}');

              return Column(
                children: [
                  _buildHeader(isWide: isLandscapeWide),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isLandscapeWide
                            ? 20.w.clamp(16.0, 32.0)
                            : 16.w.clamp(12.0, 20.0),
                      ),
                      child: isLandscapeWide
                          ? _buildWideLayout(constraints)
                          : Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 520),
                                child: _buildPortraitLayout(constraints),
                              ),
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Obx(() {
      final bool showCustomStatus = controller.showStatus.value;
      final bool isDisconnected = !controller.isConnected.value;
      final stage = controller.initStage.value;

      if (showCustomStatus) {
        final String message = controller.statusMessage.value;
        final Color color = controller.statusColor.value;
        return _buildStatusBanner(message, color, Icons.info_outline_rounded);
      }

      if (stage == WalkieInitStage.connecting ||
          stage == WalkieInitStage.loadingChannel) {
        return _buildStatusBanner(
          context.l10n.walkie_connectingChannel,
          const Color(0xFF6B46C1),
          Icons.sync_rounded,
        );
      }

      if (stage == WalkieInitStage.preparingAudio) {
        return _buildStatusBanner(
          context.l10n.walkie_preparingAudio,
          const Color(0xFF6B46C1),
          Icons.graphic_eq_rounded,
        );
      }

      if (isDisconnected && stage != WalkieInitStage.notStarted) {
        return _buildStatusBanner(
          context.l10n.walkie_unableToConnectReconnecting,
          Colors.orange.shade800,
          Icons.wifi_off_rounded,
        );
      }

      return const SizedBox.shrink();
    });
  }

  Widget _buildStatusBanner(String message, Color color, IconData icon) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: EdgeInsets.only(bottom: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withOpacity(0.35), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 15.sp),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              message,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitLayout(BoxConstraints constraints) {
    return Column(
      children: [
        _buildStatusBar(),
        SizedBox(height: 4.h.clamp(2.0, 6.0)),
        _buildGroupInfoCard(),
        SizedBox(height: 6.h.clamp(3.0, 8.0)),
        Expanded(
          child: _buildPTTSection(),
        ),
        SizedBox(height: 6.h.clamp(3.0, 8.0)),
        _buildMuteMeCard(),
        SizedBox(height: 8.h.clamp(4.0, 10.0)),
        WalkieBottomActions(
          controller: controller,
          onAudioRouteTap: () => _showAudioRouteBottomSheet(context),
          onChatTap: () {
            Get.toNamed(
              Routes.groupChatScreen,
              arguments: {
                "groupId": args?['groupId']?.toString() ?? "",
                "groupName": controller.currentGroupName,
                "groupImage": _groupProfileUrl,
                "groupProfile": _groupProfileUrl,              },
            );
          },
        ),
        SizedBox(height: 8.h.clamp(4.0, 12.0)),
      ],
    );
  }

  Widget _buildWideLayout(BoxConstraints constraints) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 380.w.clamp(320.0, 420.0),
          child: Column(
            children: [
              _buildStatusBar(),
              Expanded(
                child: _buildGroupInfoCard(isWide: true),
              ),
              SizedBox(height: 10.h.clamp(8.0, 14.0)),
              _buildMuteMeCard(),
              SizedBox(height: 10.h.clamp(8.0, 14.0)),
              WalkieBottomActions(
                controller: controller,
                onAudioRouteTap: () => _showAudioRouteBottomSheet(context),
                onChatTap: () {
                  Get.toNamed(
                    Routes.groupChatScreen,
                    arguments: {
                      "groupId": args?['groupId']?.toString() ?? "",
                      "groupName": controller.currentGroupName,
                      "groupImage": _groupProfileUrl,
                      "groupProfile": _groupProfileUrl,                    },
                  );
                },
              ),
              SizedBox(height: 12.h.clamp(8.0, 16.0)),
            ],
          ),
        ),
        SizedBox(width: 16.w.clamp(12.0, 24.0)),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: 12.h.clamp(8.0, 16.0)),
            child: Container(
              decoration: BoxDecoration(
                color: cardWhite,
                borderRadius: BorderRadius.circular(28.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _buildPTTSection(isWide: true),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader({bool isWide = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16.w.clamp(12.0, 20.0),
        8.h.clamp(6.0, 12.0),
        16.w.clamp(12.0, 20.0),
        6.h.clamp(4.0, 8.0),
      ),
      child: Row(
        children: [
          AppBackButton(
            onTap: () {
              showExitDialog(
                onTap: () => _handleExitNavigation(),
              );
            },
          ),
          SizedBox(width: 14.w.clamp(10.0, 16.0)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.walkie_title,
                  style: TextStyle(
                    color: textDark,
                    fontSize: 17.sp.clamp(16.0, 19.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  isWide ? controller.currentGroupName : context.l10n.walkie_groupCommunication,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 11.5.sp.clamp(10.5, 12.5),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          _buildTrialTimerPill(),
          SizedBox(width: 8.w),
          Container(
            width: 42.r.clamp(38.0, 46.0),
            height: 42.r.clamp(38.0, 46.0),
            decoration: BoxDecoration(
              color: cardWhite,
              borderRadius: BorderRadius.circular(14.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded,
                  color: primaryPurple, size: 20.sp.clamp(18.0, 22.0)),
              color: cardWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
              onSelected: (value) async {
                log('Menu item clicked: $value');
                switch (value) {
                  case 'audio-output':
                    _showAudioRouteBottomSheet();
                    break;
                  case 'mute-group':
                    await GroupWalkieService.instance.toggleMute();
                    break;
                  case 'exit':
                    showExitDialog(
                      onTap: () => _handleExitNavigation(),
                    );
                    break;
                }
              },
              itemBuilder: (context) => [
                menuItem('audio-output', Icons.speaker_phone_rounded,
                    context.l10n.walkie_audioOutput),
                menuItem('exit', Icons.logout_rounded, context.l10n.walkie_exitWalkie,
                    color: mutedRed),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<MemberData> _allGroupMembers = [];
  Map<String, MemberData> _dbMembersMap = {};

  Future<void> _loadGroupMembersFromDb(String groupId) async {
    if (groupId.isEmpty) return;
    try {
      _safeSetState(() => _isMembersLoading = true);
      final res = await GroupRepo.getMemberData(groupId);
      if (res.status == true &&
          res.memberData != null &&
          res.memberData!.isNotEmpty) {
        _allGroupMembers = res.memberData!;
        _dbMembersMap = {
          for (var m in res.memberData!)
            if (m.userId != null) m.userId.toString(): m
        };

        // Auto-discover backend admin if args?['adminId'] was not provided
        if (args?['adminId'] == null ||
            args!['adminId'].toString().trim().isEmpty) {
          final creatorMember = res.memberData!.firstWhereOrNull(
              (m) => m.isCreator == true || m.isCreator == 1 || m.isCreator == '1');
          if (creatorMember?.userId != null) {
            args ??= {};
            args!['adminId'] = creatorMember!.userId.toString();
          }
        }

        // Enrich only the active real-time socket participants with their profile image/name if missing
        bool updated = false;
        for (int i = 0; i < controller.participants.length; i++) {
          final p = controller.participants[i];
          if (_dbMembersMap.containsKey(p.userId)) {
            final dbMember = _dbMembersMap[p.userId];
            final dbImg = dbMember?.profileImage;
            final dbName = dbMember?.name;
            if ((p.image.isEmpty && dbImg != null && dbImg.isNotEmpty) ||
                (p.name == 'User' && dbName != null && dbName.isNotEmpty)) {
              controller.participants[i] = WalkieParticipant(
                userId: p.userId,
                name: (p.name.isEmpty || p.name == 'User')
                    ? (dbName ?? p.name)
                    : p.name,
                image: (p.image.isNotEmpty) ? p.image : (dbImg ?? ''),
                isMuted: p.isMuted,
                isListening: p.isListening,
                isSpeaking: p.isSpeaking,
              );
              updated = true;
            }
          }
        }
        if (updated) {
          if (WidgetsBinding.instance.schedulerPhase ==
              SchedulerPhase.persistentCallbacks) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              controller.participants.refresh();
            });
          } else {
            controller.participants.refresh();
          }
        }
      }
    } catch (e) {
      log('Error loading members from DB: $e');
    } finally {
      _safeSetState(() => _isMembersLoading = false);
    }
  }

  Future<void> _initTrialAndSubscription() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getString(PrefConst.userId) ?? '';

      // Load locally persisted trial seconds (default: 3600s = 1 hour)
      final localRemaining =
          prefs.getInt('walkie_trial_remaining_seconds_$_userId');
      if (localRemaining != null) {
        _trialRemainingSeconds = localRemaining;
      } else {
        _trialRemainingSeconds = 3600;
        await prefs.setInt('walkie_trial_remaining_seconds_$_userId', 3600);
      }
      _safeSetState(() {});

      // Sync with overview backend API if reachable
      try {
        final overview = await WalkieTalkieTrialService().getOverview();
        final bool canUse = overview.access?.canUseWalkie == true;
        final bool indivActive =
            overview.subscriptions?.individual.hasActiveSubscription == true;
        final bool teamActive =
            overview.subscriptions?.team.hasActiveSubscription == true;
        final bool isAssignedTeamMember =
            overview.access?.hasTeamAccess == true ||
                overview.access?.accessType == 'team' ||
                overview.subscriptions?.team.currentSubscription
                        ?.isAssignedMember ==
                    true ||
                (overview.subscriptions?.team.subscriptions
                        .any((s) => s.isAssignedMember) ??
                    false);
        final bool isTeamOwner =
            overview.subscriptions?.team.currentSubscription?.isOwner == true;

        if (overview.trial != null) {
          if (overview.trial!.isExpired == true ||
              overview.trial!.remainingSeconds <= 0) {
            _trialRemainingSeconds = 0;
          } else if (overview.trial!.remainingSeconds > 0) {
            _trialRemainingSeconds = overview.trial!.remainingSeconds;
          }
          await prefs.setInt('walkie_trial_remaining_seconds_$_userId',
              _trialRemainingSeconds);
        }

        final bool hasActiveTrial =
            (overview.trial?.isActive == true || _trialRemainingSeconds > 0) &&
                overview.trial?.isExpired != true;

        if (indivActive ||
            isAssignedTeamMember ||
            (canUse && overview.access?.accessType != 'trial')) {
          _isSubscribed = true;
          _canSpeak = true;
          _isListenOnly = false;
          _isTeamAdminWithoutSeat = false;
        } else if (teamActive && isTeamOwner && !isAssignedTeamMember) {
          _teamPurchasedSeats = overview
                  .subscriptions?.team.currentSubscription?.purchasedSeats ??
              1;
          _teamAssignedSeats =
              overview.subscriptions?.team.currentSubscription?.assignedSeats ??
                  0;
          _isTeamAdminWithoutSeat = true;
          _isSubscribed = false;
          _canSpeak = hasActiveTrial && canUse;
          _isListenOnly = !_canSpeak;
        } else if (hasActiveTrial && canUse) {
          _isSubscribed = false;
          _canSpeak = true;
          _isListenOnly = false;
          _isTeamAdminWithoutSeat = false;
        } else {
          _isSubscribed = false;
          _canSpeak = false;
          _isListenOnly = false;
          _isTeamAdminWithoutSeat = false;
          _trialRemainingSeconds = 0;
        }

        _safeSetState(() {});
      } catch (e) {
        log('Backend overview check skipped: $e');
      }

      _startTrialCountdown();
    } catch (e) {
      log('Trial init error: $e');
      _startTrialCountdown();
    }
  }

  void _startTrialCountdown() {
    _trialTimer?.cancel();
    _trialDialogShown = false;

    _trialTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // If user is subscribed, trial is NOT consumed
      if (_isSubscribed) {
        return;
      }

      // Trail SHOULD ONLY CONSUME WHEN:
      // 1. User is joined in that socket (connected && groupId matches)
      // 2. Active voice transmission occurs (walkie_speaker_active or local user is talking)
      final bool isSocketConnected =
          GroupWalkieService.instance.socket?.connected == true;
      final bool isGroupJoined =
          GroupWalkieService.instance.currentGroupId != null;
      final bool isVoiceActive =
          controller.isTalking || controller.hasActiveSpeaker;

      if (isSocketConnected && isGroupJoined && isVoiceActive) {
        if (_trialRemainingSeconds > 0) {
          setState(() {
            _trialRemainingSeconds--;
          });

          if (_trialRemainingSeconds % 5 == 0 || _trialRemainingSeconds == 0) {
            _saveTrialRemainingSeconds();
          }
        }

        if (_trialRemainingSeconds <= 0) {
          _trialRemainingSeconds = 0;
          _saveTrialRemainingSeconds();
          if (controller.isTalking || controller.isPressed.value) {
            _stopTalking();
          }
          if (!_trialDialogShown && mounted) {
            _trialDialogShown = true;
            if (_isTeamAdminWithoutSeat) {
              NoVoiceSeatDialog.show(
                context: context,
                teamAssignedSeats: _teamAssignedSeats,
                teamPurchasedSeats: _teamPurchasedSeats,
              );
            } else {
              _showFreeTrialEndedDialog();
            }
          }
        }
      }
    });
  }

  Future<void> _saveTrialRemainingSeconds() async {
    if (_userId != null && _userId!.isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
            'walkie_trial_remaining_seconds_$_userId', _trialRemainingSeconds);
      } catch (_) {}
    }
  }

  String get _trialFormattedTime {
    if (_trialRemainingSeconds <= 0) return "00:00";
    final int hours = _trialRemainingSeconds ~/ 3600;
    final int minutes = (_trialRemainingSeconds % 3600) ~/ 60;
    final int seconds = _trialRemainingSeconds % 60;
    if (hours > 0) {
      return "${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
    }
    return "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
  }

  Widget _buildTrialTimerPill() {
    if (_isSubscribed) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: const Color(0xFFBBF7D0),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.verified_rounded,
              color: const Color(0xFF16A34A),
              size: 16.sp,
            ),
            SizedBox(width: 5.w),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 96.w),
              child: AutoFitText(
                context.l10n.walkie_subscribed,
                style: TextStyle(
                  color: const Color(0xFF16A34A),
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: FontFamily.interBold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_isTeamAdminWithoutSeat) {
      return GestureDetector(
        onTap: () => NoVoiceSeatDialog.show(
          context: context,
          teamAssignedSeats: _teamAssignedSeats,
          teamPurchasedSeats: _teamPurchasedSeats,
        ),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: const Color(0xFFBFDBFE),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.headphones_rounded,
                color: const Color(0xFF2563EB),
                size: 15.sp,
              ),
              SizedBox(width: 5.w),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 96.w),
                child: AutoFitText(
                  context.l10n.walkie_listenOnly,
                  style: TextStyle(
                    color: const Color(0xFF2563EB),
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w700,
                    fontFamily: FontFamily.interBold,
                  ),
                ),
              ),
              SizedBox(width: 3.w),
              Icon(
                Icons.info_outline_rounded,
                color: const Color(0xFF3B82F6),
                size: 13.sp,
              ),
            ],
          ),
        ),
      );
    }

    return Obx(() {
      final isConnected = controller.isConnected.value;
      final isTalking = controller.isTalking;
      final hasActiveSpeaker = controller.hasActiveSpeaker;
      final bool isEnded = _trialRemainingSeconds <= 0;
      final bool isGroupJoined =
          GroupWalkieService.instance.currentGroupId != null;
      final bool isConsuming =
          isConnected && isGroupJoined && (isTalking || hasActiveSpeaker);

      return GestureDetector(
        onTap: isEnded ? _showFreeTrialEndedDialog : null,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: isEnded
                ? const Color(0xFFFFF0ED)
                : (isConsuming
                    ? const Color(0xFFFEF2F2)
                    : const Color(0xFFF5F3FF)),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: isEnded
                  ? const Color(0xFFFFD6CF)
                  : (isConsuming
                      ? const Color(0xFFFCA5A5)
                      : const Color(0xFFDDD6FE)),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: (isConsuming ? Colors.red : Colors.deepPurple)
                    .withOpacity(0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isEnded
                    ? Icons.access_time_filled_rounded
                    : (isConsuming
                        ? Icons.record_voice_over_rounded
                        : Icons.access_time_rounded),
                color: isEnded
                    ? const Color(0xFFEF4444)
                    : (isConsuming
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF6D28D9)),
                size: 18.sp,
              ),
              SizedBox(width: 6.w),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _trialFormattedTime,
                    style: TextStyle(
                      color: isEnded
                          ? const Color(0xFFEF4444)
                          : (isConsuming
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF6D28D9)),
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      fontFamily: FontFamily.interBold,
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 96.w),
                    child: AutoFitText(
                      isEnded
                          ? context.l10n.walkie_freeTrialEnded
                          : (isConsuming
                              ? context.l10n.walkie_consumingTrial
                              : context.l10n.walkie_trialActive1hr),
                      style: TextStyle(
                        color: isConsuming
                            ? const Color(0xFFDC2626)
                            : Colors.grey.shade600,
                        fontSize: 8.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }

  void _showMicPermissionDialog({bool isPermanentlyDenied = false}) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Container(
            padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 20.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: 28.r,
                      height: 28.r,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16.sp,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 64.r,
                  height: 64.r,
                  decoration: BoxDecoration(
                    color: primaryPurple.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.mic_rounded,
                      size: 34.sp,
                      color: primaryPurple,
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  context.l10n.walkie_micPermissionTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  isPermanentlyDenied
                      ? context.l10n.walkie_micDisabledMessage
                      : context.l10n.walkie_micRequiredMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: const Color(0xFF475569),
                    fontFamily: FontFamily.interRegular,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 11.h),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: AutoFitText(
                          context.l10n.common_notNow,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 11.h),
                          backgroundColor: primaryPurple,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final granted = await GroupWalkieService.instance
                              .requestMicPermissionUserInitiated();
                          if (!granted && mounted) {
                            final status = await Permission.microphone.status;
                            if (status.isPermanentlyDenied || status.isRestricted) {
                              await openAppSettings();
                            }
                          }
                        },
                        child: AutoFitText(
                          isPermanentlyDenied ? context.l10n.common_settings : context.l10n.walkie_enable,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFreeTrialEndedDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.symmetric(horizontal: 22.w),
          child: Container(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: 28.r,
                      height: 28.r,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16.sp,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ),
                ),
                buildCrownGraphic(),
                SizedBox(height: 8.h),
                Text(
                  context.l10n.walkie_freeTrialEndedTitle,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  context.l10n.walkie_freeTrialEndedMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: const Color(0xFF475569),
                    fontFamily: FontFamily.interRegular,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: 16.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 6.w, vertical: 12.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16.r),
                    border:
                        Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildDialogFeatureCol(
                          icon: Icons.groups_rounded,
                          title: context.l10n.walkie_featureUnlimited,
                          subtitle: context.l10n.walkie_featureTeamCommunication,
                        ),
                      ),
                      Container(
                        height: 36.h,
                        width: 1.w,
                        color: const Color(0xFFE2E8F0),
                      ),
                      Expanded(
                        child: _buildDialogFeatureCol(
                          icon: Icons.verified_user_rounded,
                          title: context.l10n.walkie_featureSafeReliable,
                          subtitle: context.l10n.walkie_featureRealtime,
                        ),
                      ),
                      Container(
                        height: 36.h,
                        width: 1.w,
                        color: const Color(0xFFE2E8F0),
                      ),
                      Expanded(
                        child: _buildDialogFeatureCol(
                          icon: Icons.devices_rounded,
                          title: context.l10n.walkie_featureAllDevices,
                          subtitle: context.l10n.walkie_featureStayConnected,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                Container(
                  width: double.infinity,
                  height: 48.h,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6356F6), Color(0xFF4F46E5)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16.r),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16.r),
                      onTap: () {
                        Navigator.pop(ctx);
                        Get.to(() => const WalkieTalkiePlanDetails());
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Row(
                          children: [
                            CustomPaint(
                              size: Size(20.w, 17.h),
                              painter: MiniCrownPainter(color: Colors.white),
                            ),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: AutoFitText(
                                context.l10n.walkie_upgradeNow,
                                style: TextStyle(
                                  fontSize: 14.5.sp,
                                  fontFamily: FontFamily.interBold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 18.sp,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 4.h),
                    child: Text(
                      context.l10n.walkie_maybeLater,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: const Color(0xFF475569),
                        fontFamily: FontFamily.interMedium,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDialogFeatureCol({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          color: const Color(0xFF5B4DFF),
          size: 20.sp,
        ),
        SizedBox(height: 4.h),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5.sp,
            fontFamily: FontFamily.interBold,
            color: const Color(0xFF1E1B4B),
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 7.5.sp,
            color: const Color(0xFF64748B),
            fontFamily: FontFamily.interRegular,
          ),
        ),
      ],
    );
  }

  Widget _buildGroupInfoCard({bool isWide = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14.w.clamp(12.0, 18.0),
        vertical: 10.h.clamp(8.0, 14.0),
      ),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: isWide ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipOval(
                    child: _groupProfileUrl.isNotEmpty
                        ? Image.network(
                      _groupProfileUrl,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 52,
                          height: 52,
                          color: primaryPurple.withOpacity(0.1),
                          child: Icon(
                            Icons.groups_rounded,
                            color: primaryPurple,
                            size: 28,
                          ),
                        );
                      },
                    )
                        : Container(
                      width: 52,
                      height: 52,
                      color: primaryPurple.withOpacity(0.1),
                      child: Icon(
                        Icons.groups_rounded,
                        color: primaryPurple,
                        size: 28,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 10.r.clamp(8.0, 12.0),
                      height: 10.r.clamp(8.0, 12.0),
                      decoration: BoxDecoration(
                        color: activeGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(width: 10.w.clamp(8.0, 14.0)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.currentGroupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textDark,
                        fontSize: 15.sp.clamp(13.5, 16.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Obx(() {
                      final count = controller.totalParticipants.value;
                      final isConn = controller.isConnected.value;
                      final displayCount = count > 0 ? count : (isConn ? 1 : 0);
                      return RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: "$displayCount ",
                              style: TextStyle(
                                color: primaryPurple,
                                fontSize: 11.5.sp.clamp(10.5, 12.5),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: context.l10n.walkie_membersOnlineLabel(displayCount),
                              style: TextStyle(
                                color: textSecondary,
                                fontSize: 11.5.sp.clamp(10.5, 12.5),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _showGroupInfoModal,
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 8.w.clamp(6.0, 12.0),
                      vertical: 5.h.clamp(3.0, 6.0)),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                    border:
                        Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: primaryPurple, size: 13.sp.clamp(12.0, 15.0)),
                      SizedBox(width: 4.w),
                      Text(
                        context.l10n.walkie_info,
                        style: TextStyle(
                          color: primaryPurple,
                          fontSize: 11.sp.clamp(10.0, 12.5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h.clamp(6.0, 14.0)),
          if (isWide)
            Expanded(child: _buildMembersListWide())
          else
            _buildMembersHorizontalList(),
        ],
      ),
    );
  }

  Widget _buildMembersListWide() {
    return Obx(() {
      final sortedList = controller.sortedParticipants;

      if (_isMembersLoading && sortedList.isEmpty) {
        return buildMembersSkeleton(isWide: true);
      }

      if (sortedList.isEmpty) {
        return buildEmptyMembersState();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.l10n.walkie_membersInChannel,
                style: TextStyle(
                  color: textDark,
                  fontSize: 13.sp.clamp(12.0, 14.5),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                context.l10n.walkie_totalCount(sortedList.length),
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 11.sp.clamp(10.0, 12.5),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.symmetric(vertical: 4.h),
              itemCount: sortedList.length,
              separatorBuilder: (_, __) => SizedBox(height: 6.h),
              itemBuilder: (context, index) {
                final p = sortedList[index];
                final isSpeaking = p.isSpeaking;
                final isMuted = p.isMuted;
                final rawAdminId = args?['adminId']?.toString().trim();
                final bool isAdmin = (rawAdminId != null &&
                        rawAdminId.isNotEmpty &&
                        (rawAdminId == p.userId.trim() ||
                            (int.tryParse(rawAdminId) != null &&
                                int.tryParse(rawAdminId) ==
                                    int.tryParse(p.userId.trim())))) ||
                    (_dbMembersMap[p.userId.trim()]?.isCreator == true);

                return Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
                  decoration: BoxDecoration(
                    color: isSpeaking
                        ? const Color(0xFFF3F0FF)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isSpeaking
                          ? primaryPurple.withOpacity(0.4)
                          : Colors.transparent,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          buildSafeAvatar(p, 16.r.clamp(14.0, 18.0)),
                          Positioned(
                            right: -1,
                            bottom: -1,
                            child: Container(
                              width: isMuted ? 13.r.clamp(12.0, 15.0) : 8.r,
                              height: isMuted ? 13.r.clamp(12.0, 15.0) : 8.r,
                              decoration: BoxDecoration(
                                color: isMuted ? mutedRed : activeGreen,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: isMuted
                                  ? Center(
                                      child: Icon(
                                        Icons.mic_off_rounded,
                                        color: Colors.white,
                                        size: 7.5.sp,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textDark,
                                fontSize: 13.sp.clamp(12.0, 14.5),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              isSpeaking
                                  ? context.l10n.walkie_speaking
                                  : (isMuted
                                      ? (isAdmin ? context.l10n.walkie_adminMuted : context.l10n.walkie_muted)
                                      : (isAdmin ? context.l10n.walkie_admin : context.l10n.common_online)),
                              style: TextStyle(
                                color: isSpeaking
                                    ? primaryPurple
                                    : (isMuted ? mutedRed : textSecondary),
                                fontSize: 10.5.sp.clamp(9.5, 12.0),
                                fontWeight: isSpeaking
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSpeaking)
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 8.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: primaryPurple,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.graphic_eq_rounded,
                                  color: Colors.white, size: 11.sp),
                              SizedBox(width: 3.w),
                              Text(context.l10n.walkie_live,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.sp,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      );
    });
  }

  void _showAddMemberRequiredDialog() {
    if (!mounted || _isDisposed) return;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.r),
        ),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: const Icon(
                Icons.group_add_rounded,
                color: Color(0xFF5A3EFE),
                size: 22,
              ),
            ),
            SizedBox(width: 10.w),
            const Expanded(
              child: Text(
                'Add Group Members',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Only you are in this group right now. Please add at least one member to the group to use Walkie-Talkie.',
          style: TextStyle(
            fontSize: 14,
            height: 1.4,
            color: Color(0xFF4B5563),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('OK'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5A3EFE),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              _showGroupInfoModal();
            },
            child: const Text('Group Info'),
          ),
        ],
      ),
    );
  }

  void _showGroupInfoModal() {

    GroupInfoBottomSheet.show(
      context: context,
      groupId: controller.currentGroupId ?? args?['groupId']?.toString(),
      groupName: controller.currentGroupName,
      groupDesc: controller.currentGroupDesc,
      groupCode: controller.currentGroupCode,
      adminId: args?['adminId']?.toString(),
      allGroupMembers: _allGroupMembers,
      controller: controller,
    );
  }

  Widget _buildMembersHorizontalList() {
    return Obx(() {
      final sortedList = controller.sortedParticipants;

      if (_isMembersLoading && sortedList.isEmpty) {
        return buildMembersSkeleton(isWide: false);
      }

      if (sortedList.isEmpty) {
        return buildEmptyMembersState();
      }

      return SizedBox(
        height: 96.h.clamp(88.0, 108.0),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(vertical: 4.h),
          itemCount: sortedList.length,
          separatorBuilder: (_, __) => SizedBox(width: 12.w),
          itemBuilder: (context, index) {
            return buildMemberAvatar(
              sortedList[index],
              index: index,
              args: args,
              isCreator: _dbMembersMap[sortedList[index].userId.trim()]?.isCreator == true,
            );
          },
        ),
      );
    });
  }

  Widget _buildPTTSection({bool isWide = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double totalH = constraints.maxHeight;
        final double totalW = constraints.maxWidth;

        final double availableStackH = (totalH - 96.0).clamp(140.0, 460.0);
        final double buttonSize =
            (availableStackH * (isWide ? 0.46 : 0.50)).clamp(120.0, 175.0);
        final double maxRingRadius = math.min(availableStackH, totalW);
        final double lockTargetTop =
            math.max(6.0, ((availableStackH - buttonSize) / 2) - 76.0);

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Obx(() {
              final isConn = controller.isConnected.value;
              final quality = controller.networkQuality.value;
              final latency = controller.networkLatencyMs.value;

              final Color statusColor;
              final IconData statusIcon;
              final String statusText;

              if (!isConn) {
                statusColor = mutedRed;
                statusIcon = Icons.signal_cellular_connected_no_internet_0_bar_rounded;
                statusText = context.l10n.walkie_reconnecting;
              } else {
                switch (quality) {
                  case WalkieNetworkQuality.strong:
                    statusColor = activeGreen;
                    statusIcon = Icons.signal_cellular_alt_rounded;
                    statusText = latency > 0 ? context.l10n.walkie_strongConnectionMs(latency) : context.l10n.walkie_strongConnection;
                    break;
                  case WalkieNetworkQuality.good:
                    statusColor = const Color(0xFF10B981);
                    statusIcon = Icons.signal_cellular_alt_rounded;
                    statusText = latency > 0 ? context.l10n.walkie_goodConnectionMs(latency) : context.l10n.walkie_connected;
                    break;
                  case WalkieNetworkQuality.fair:
                    statusColor = Colors.orange;
                    statusIcon = Icons.signal_cellular_alt_2_bar_rounded;
                    statusText = latency > 0 ? context.l10n.walkie_fairConnectionMs(latency) : context.l10n.walkie_fairConnection;
                    break;
                  case WalkieNetworkQuality.weak:
                    statusColor = mutedRed;
                    statusIcon = Icons.signal_cellular_alt_1_bar_rounded;
                    statusText = latency > 0 ? context.l10n.walkie_weakSignalMs(latency) : context.l10n.walkie_weakSignal;
                    break;
                  case WalkieNetworkQuality.disconnected:
                    statusColor = mutedRed;
                    statusIcon = Icons.signal_cellular_null_rounded;
                    statusText = context.l10n.walkie_disconnected;
                    break;
                  case WalkieNetworkQuality.unknown:
                    statusColor = activeGreen;
                    statusIcon = Icons.signal_cellular_alt_rounded;
                    statusText = context.l10n.walkie_youAreConnected;
                    break;
                }
              }

              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 14.w.clamp(12.0, 18.0),
                  vertical: 6.h.clamp(5.0, 8.0),
                ),
                decoration: BoxDecoration(
                  color: cardWhite,
                  borderRadius: BorderRadius.circular(20.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    )
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 14.sp.clamp(13.0, 16.0)),
                    SizedBox(width: 7.w.clamp(5.0, 9.0)),
                    Flexible(
                      child: AutoFitText(
                        statusText,
                        style: TextStyle(
                          color: textDark,
                          fontSize: 12.sp.clamp(11.0, 13.5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            SizedBox(height: 6.h.clamp(3.0, 8.0)),
            SizedBox(
              height: availableStackH,
              width: totalW,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: math.min(buttonSize * 2.2, maxRingRadius),
                    height: math.min(buttonSize * 2.2, maxRingRadius),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: primaryPurple.withOpacity(0.025),
                        width: 1.2,
                      ),
                    ),
                  ),
                  Container(
                    width: math.min(buttonSize * 1.75, maxRingRadius),
                    height: math.min(buttonSize * 1.75, maxRingRadius),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: primaryPurple.withOpacity(0.04),
                        width: 1.2,
                      ),
                    ),
                  ),
                  Container(
                    width: math.min(buttonSize * 1.35, maxRingRadius),
                    height: math.min(buttonSize * 1.35, maxRingRadius),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: primaryPurple.withOpacity(0.06),
                        width: 1.2,
                      ),
                    ),
                  ),
                  Container(
                    width: math.min(buttonSize * 1.05, maxRingRadius),
                    height: math.min(buttonSize * 1.05, maxRingRadius),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: primaryPurple.withOpacity(0.08),
                        width: 1.2,
                      ),
                    ),
                  ),
                  Obx(() {
                    if (!controller.hasActiveSpeaker && !controller.isTalking) {
                      return const SizedBox.shrink();
                    }
                    return AnimatedBuilder(
                      animation: _rippleController,
                      builder: (_, __) {
                        return Stack(
                          alignment: Alignment.center,
                          children: List.generate(4, (i) {
                            final progress =
                                ((_rippleController.value + i * 0.25) % 1.0);
                            final rippleSize = buttonSize * 0.85 +
                                (progress * (buttonSize * 1.25));
                            final opacity = (1 - progress).clamp(0.0, 1.0);
                            return Container(
                              width: rippleSize,
                              height: rippleSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      primaryPurple.withOpacity(opacity * 0.25),
                                  width: 1.5,
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    );
                  }),
                  Positioned(
                    top: lockTargetTop,
                    child: Container(
                      width: 36.w.clamp(32.0, 40.0),
                      height: 74.h.clamp(66.0, 80.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Icon(Icons.lock_rounded,
                              color: primaryPurple,
                              size: 16.sp.clamp(14.0, 18.0)),
                          Icon(Icons.keyboard_arrow_up_rounded,
                              color: primaryPurple,
                              size: 18.sp.clamp(16.0, 20.0)),
                          Transform.translate(
                            offset: const Offset(0, -4),
                            child: Icon(Icons.keyboard_arrow_up_rounded,
                                color: lightPurple,
                                size: 18.sp.clamp(16.0, 20.0)),
                          ),
                          Transform.translate(
                            offset: const Offset(0, -8),
                            child: Icon(Icons.keyboard_arrow_up_rounded,
                                color: lightPurple.withOpacity(0.5),
                                size: 18.sp.clamp(16.0, 20.0)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: lockTargetTop + 14.0,
                    left: (totalW / 2) + 24.0,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w.clamp(8.0, 14.0),
                        vertical: 5.h.clamp(4.0, 6.0),
                      ),
                      decoration: BoxDecoration(
                        color: cardWhite,
                        borderRadius: BorderRadius.circular(14.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      constraints: BoxConstraints(
                        maxWidth: math.max(0.0, (totalW / 2) - 32.0),
                      ),
                      child: AutoFitText(
                        context.l10n.walkie_slideUpToLock,
                        style: TextStyle(
                          color: primaryPurple,
                          fontSize: 10.5.sp.clamp(9.5, 12.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Obx(() {
                    if (controller.isMuted.value) {
                      return buildMutedListeningView(size: buttonSize);
                    }
                    if (controller.isSelfLocked.value) {
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _unlockAndStop,
                        child: buildPTTButton(size: buttonSize),
                      );
                    }
                    return Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (PointerDownEvent event) {
                        log('Raw pointer down at screen coordinates Dy: ${event.position.dy}');
                        _startY = event.position.dy;
                        _onPTTPressed();
                      },
                      onPointerMove: (PointerMoveEvent event) {
                        _onDragUpdate(event.position.dy);
                      },
                      onPointerUp: (PointerUpEvent event) {
                        log('Raw pointer up captured.');
                        _onPointerUpOrCancel();
                      },
                      onPointerCancel: (PointerCancelEvent event) {
                        log('⚠️ Warning: Raw touch input canceled by gesture recognizer.');
                        _onPointerUpOrCancel();
                      },
                      child: Obx(() {
                        final dragOffset =
                            controller.dragOffset.value.clamp(0.0, _lockThreshold);
                        return Transform.translate(
                          offset: Offset(0, -dragOffset),
                          child: buildPTTButton(size: buttonSize),
                        );
                      }),
                    );
                  }),
                  Positioned(
                    top: lockTargetTop + 10.0,
                    child: Obx(() {
                      if (!controller.isSelfLocked.value) {
                        return const SizedBox.shrink();
                      }
                      return GestureDetector(
                        onTap: _unlockAndStop,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w.clamp(10.0, 16.0),
                            vertical: 7.h.clamp(5.0, 9.0),
                          ),
                          decoration: BoxDecoration(
                            color: primaryPurple,
                            borderRadius: BorderRadius.circular(20.r),
                            boxShadow: [
                              BoxShadow(
                                color: primaryPurple.withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lock_rounded,
                                  color: Colors.white,
                                  size: 13.sp.clamp(11.0, 15.0)),
                              SizedBox(width: 6.w.clamp(4.0, 8.0)),
                              Text(
                                context.l10n.walkie_autoUnlockIn(controller.lockRemainingSeconds.value),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5.sp.clamp(10.5, 13.0),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            SizedBox(height: 6.h.clamp(3.0, 8.0)),
            Obx(() {
              final isSelfLocked = controller.isSelfLocked.value;
              final isMuted = controller.isMuted.value;
              final bool isNoSeat = _isTeamAdminWithoutSeat && !_canSpeak;
              final bool isPressed = controller.isPressed.value;
              final micState = controller.micPermissionState.value;
              final bool isMicNotGranted =
                  micState != WalkieMicPermissionState.granted;

              if (isMicNotGranted && !isMuted && !isNoSeat) {
                final isPermanentlyDenied =
                    micState == WalkieMicPermissionState.permanentlyDenied;
                final actionText = isPermanentlyDenied ? context.l10n.common_settings : context.l10n.walkie_enable;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    _showMicPermissionDialog(
                        isPermanentlyDenied: isPermanentlyDenied);
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w.clamp(8.0, 14.0),
                      vertical: 2.5.h.clamp(2.0, 4.0),
                    ),
                    decoration: BoxDecoration(
                      color: primaryPurple.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.mic_off_rounded,
                          color: primaryPurple,
                          size: 13.sp.clamp(11.0, 15.0),
                        ),
                        SizedBox(width: 5.w.clamp(3.0, 7.0)),
                        Flexible(
                          child: AutoFitText(
                            context.l10n.walkie_micAccessRequired,
                            style: TextStyle(
                              color: primaryPurple,
                              fontSize: 11.sp.clamp(10.0, 12.0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w.clamp(4.0, 8.0)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w.clamp(5.0, 9.0),
                            vertical: 1.5.h.clamp(1.0, 3.0),
                          ),
                          decoration: BoxDecoration(
                            color: primaryPurple,
                            borderRadius: BorderRadius.circular(7.r),
                          ),
                          child: Text(
                            actionText,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5.sp.clamp(9.5, 11.5),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isMuted
                        ? Icons.headphones_rounded
                        : isNoSeat
                            ? Icons.headphones_rounded
                            : isSelfLocked
                                ? Icons.lock_rounded
                                : isPressed
                                    ? Icons.volume_up_rounded
                                    : Icons.touch_app_rounded,
                    color: isMuted
                        ? mutedRed
                        : isNoSeat
                            ? const Color(0xFF2563EB)
                            : primaryPurple,
                    size: 15.sp.clamp(13.0, 17.0),
                  ),
                  SizedBox(width: 6.w.clamp(4.0, 8.0)),
                  Flexible(
                    child: AutoFitText(
                      isMuted
                          ? context.l10n.walkie_listeningOnly
                          : isNoSeat
                              ? context.l10n.walkie_listenOnlyTapPlan
                              : isSelfLocked
                                  ? context.l10n.walkie_lockedTapMic
                                  : isPressed
                                      ? context.l10n.walkie_releaseToStop
                                      : context.l10n.walkie_holdToTalkSlideLock,
                      style: TextStyle(
                        color: isMuted
                            ? mutedRed
                            : isNoSeat
                                ? const Color(0xFF2563EB)
                                : primaryPurple,
                        fontSize: 12.sp.clamp(11.0, 13.5),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildMuteMeCard() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 16.w.clamp(12.0, 20.0),
        vertical: 10.h.clamp(8.0, 12.0),
      ),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38.r.clamp(34.0, 42.0),
            height: 38.r.clamp(34.0, 42.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [lightPurple, primaryPurple],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.mic_off_rounded,
                color: Colors.white, size: 20.sp.clamp(18.0, 22.0)),
          ),
          SizedBox(width: 12.w.clamp(8.0, 14.0)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.walkie_muteMe,
                  style: TextStyle(
                    color: textDark,
                    fontSize: 14.sp.clamp(13.0, 15.5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  context.l10n.walkie_othersWontHear,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 11.5.sp.clamp(10.5, 12.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Obx(() => CupertinoSwitch(
                value: controller.isMuted.value,
                activeTrackColor: primaryPurple,
                onChanged: (v) async {
                  log('User changed toggle mute value: $v');
                  await GroupWalkieService.instance.toggleMute();
                },
              )),
        ],
      ),
    );
  }

  void _showAudioRouteBottomSheet([BuildContext? ctx]) {
    final effectiveContext = ctx ?? context;
    log('Opening Audio Output selection sheet...');
    HapticFeedback.lightImpact();
    final isIOS = Platform.isIOS;
    final phoneLabel = isIOS ? "iPhone" : context.l10n.walkie_audioPhone;
    final phoneIcon =
        isIOS ? Icons.phone_iphone_rounded : Icons.phone_android_rounded;

    showModalBottomSheet(
      context: effectiveContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.35),
      builder: (sheetContext) {
        return SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                margin: EdgeInsets.symmetric(
                  horizontal: 14.w.clamp(10.0, 20.0),
                  vertical: 12.h,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Obx(() {
                  final currentRoute = controller.audioRoute.value;
                  final hasBT = controller.hasBluetooth.value;
                  final btName = controller.bluetoothDisplayName;
                  final hasHeadset = controller.hasHeadset.value;
                  final headsetName = controller.headsetDisplayName;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          margin: EdgeInsets.only(top: 10.h, bottom: 8.h),
                          width: 38.w.clamp(32.0, 44.0),
                          height: 4.h.clamp(3.0, 5.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(2.r),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 18.w,
                          vertical: 6.h,
                        ),
                        child: Row(
                          children: [
                            Text(
                              context.l10n.walkie_audioOutput,
                              style: TextStyle(
                                color: textDark,
                                fontSize: 16.sp.clamp(15.0, 18.0),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () => Navigator.of(sheetContext).pop(),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF1F5F9),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16.sp,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 4.h),
                      const Divider(
                        color: Color(0xFFF1F5F9),
                        height: 1,
                        thickness: 1,
                      ),
                      buildAudioRouteItem(
                        title: phoneLabel,
                        trailingIcon: phoneIcon,
                        isSelected: currentRoute == WalkieAudioRoute.earpiece,
                        onTap: () async {
                          log('User changed audio route to: EARPIECE / RECEIVER');
                          HapticFeedback.mediumImpact();
                          Navigator.of(sheetContext).pop();
                          await controller.setRoute(WalkieAudioRoute.earpiece);
                        },
                      ),
                      buildAudioRouteDivider(),
                      buildAudioRouteItem(
                        title: context.l10n.walkie_audioSpeaker,
                        trailingIcon: Icons.volume_up_rounded,
                        isSelected: currentRoute == WalkieAudioRoute.speaker,
                        onTap: () async {
                          log('User changed audio route to: LOUDSPEAKER');
                          HapticFeedback.mediumImpact();
                          Navigator.of(sheetContext).pop();
                          await controller.setRoute(WalkieAudioRoute.speaker);
                        },
                      ),
                      buildAudioRouteDivider(),
                      buildAudioRouteItem(
                        title: hasBT ? btName : context.l10n.walkie_audioBluetooth,
                        subtitle: hasBT ? context.l10n.walkie_connected : context.l10n.walkie_notConnected,
                        trailingIcon: Icons.bluetooth_audio_rounded,
                        isSelected: currentRoute == WalkieAudioRoute.bluetooth,
                        isEnabled: hasBT,
                        onTap: () async {
                          if (!hasBT) {
                            log('Warning: Attempted to switch to Bluetooth but no device is active.');
                            Get.snackbar(
                              context.l10n.walkie_audioBluetooth,
                              context.l10n.walkie_noBluetoothDevice,
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: Colors.black87,
                              colorText: Colors.white,
                              duration: const Duration(seconds: 3),
                            );
                            return;
                          }
                          log('User changed audio route to: BLUETOOTH SCO');
                          HapticFeedback.mediumImpact();
                          Navigator.of(sheetContext).pop();
                          await controller.setRoute(WalkieAudioRoute.bluetooth);
                        },
                      ),
                      buildAudioRouteDivider(),
                      buildAudioRouteItem(
                        title: hasHeadset ? headsetName : context.l10n.walkie_audioWiredHeadphones,
                        subtitle: hasHeadset ? context.l10n.walkie_connected : context.l10n.walkie_notConnected,
                        trailingIcon: Icons.headphones_rounded,
                        isSelected: currentRoute == WalkieAudioRoute.headset,
                        isEnabled: hasHeadset,
                        onTap: () async {
                          if (!hasHeadset) {
                            log('Warning: Attempted to switch to Wired Headset but no device is active.');
                            Get.snackbar(
                              context.l10n.walkie_audioWiredHeadphones,
                              context.l10n.walkie_noWiredDevice,
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: Colors.black87,
                              colorText: Colors.white,
                              duration: const Duration(seconds: 3),
                            );
                            return;
                          }
                          log('User changed audio route to: WIRED HEADSET');
                          HapticFeedback.mediumImpact();
                          Navigator.of(sheetContext).pop();
                          await controller.setRoute(WalkieAudioRoute.headset);
                        },
                      ),
                      SizedBox(height: 10.h),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: TextButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFF1F5F9),
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: Text(
                            context.l10n.common_cancel,
                            style: TextStyle(
                              color: textDark,
                              fontSize: 14.5.sp.clamp(13.0, 16.0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 12.h),
                    ],
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildPTTButton({required double size}) {
    return Obx(() {
      final isTalking = controller.isTalking;
      final isBusy = controller.isRemoteSpeakerActive && !controller.isTalking;
      final isLocked = controller.isChannelLocked.value;
      final isSelfLocked = controller.isSelfLocked.value;
      final bool isNoSeat = _isTeamAdminWithoutSeat && !_canSpeak;

      return ScaleTransition(
        scale: _pulseController,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isNoSeat
                ? const Color(0xFF3B82F6).withOpacity(0.08)
                : primaryPurple.withOpacity(0.08),
            boxShadow: [
              BoxShadow(
                color: isNoSeat
                    ? const Color(0xFF3B82F6).withOpacity(0.25)
                    : primaryPurple.withOpacity(0.25),
                blurRadius: 32,
                spreadRadius: 3,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: EdgeInsets.all((size * 0.06).clamp(6.0, 12.0)),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            padding: EdgeInsets.all((size * 0.035).clamp(4.0, 8.0)),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isBusy || isLocked
                      ? [Colors.grey.shade400, Colors.grey.shade500]
                      : isNoSeat
                          ? [const Color(0xFF60A5FA), const Color(0xFF2563EB)]
                          : [lightPurple, primaryPurple],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isLocked
                        ? Icons.lock_rounded
                        : isSelfLocked
                            ? Icons.lock_open_rounded
                            : isBusy
                                ? Icons.mic_off_rounded
                                : isNoSeat
                                    ? Icons.headphones_rounded
                                    : Icons.mic_rounded,
                    color: Colors.white,
                    size: (size * 0.28).clamp(36.0, 52.0),
                  ),
                  SizedBox(height: (size * 0.02).clamp(2.0, 5.0)),
                  AutoFitText(
                    isSelfLocked
                        ? context.l10n.walkie_tapToUnlock
                        : isTalking
                            ? context.l10n.walkie_talking
                            : isNoSeat
                                ? context.l10n.walkie_listenOnly
                                : context.l10n.walkie_holdToTalk,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: (size * 0.075).clamp(11.0, 14.0),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

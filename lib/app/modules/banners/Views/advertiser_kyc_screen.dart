import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_digilocker_webview_screen.dart';
import 'package:fgtracker/app/modules/banners/Widgets/advertiser_kyc_widgets.dart';
import 'package:fgtracker/app/modules/banners/Widgets/kyc_chat_widgets.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

enum _KycChatStep {
  chooseType,
  enterPan,
  enterGstin,
  verifyDigilocker,
  enterConstituency,
  enterParty,
  attachMcmc,
  intlChooseType,
  intlFullName,
  intlBizName,
  intlAttachDoc,
  done,
}

enum _ChatMsgKind { bot, user, error, chip, fileCard, statusCard }

class _ChatMsg {
  final _ChatMsgKind kind;
  final String text;
  final String? title;
  final bool isWarning;
  final bool canChangeType;
  final bool isPendingStatus;
  final String? statusButtonLabel;

  const _ChatMsg({
    required this.kind,
    this.text = '',
    this.title,
    this.isWarning = false,
    this.canChangeType = false,
    this.isPendingStatus = false,
    this.statusButtonLabel,
  });
}

class AdvertiserKycScreen extends StatefulWidget {
  final BannerKycStatusResponse initialStatus;

  const AdvertiserKycScreen({super.key, required this.initialStatus});

  @override
  State<AdvertiserKycScreen> createState() => _AdvertiserKycScreenState();
}

class _AdvertiserKycScreenState extends State<AdvertiserKycScreen>
    with WidgetsBindingObserver {
  late BannerKycStatusResponse _status = widget.initialStatus;
  String _selectedTab = 'personal'; // 'personal' | 'business' | 'politician'
  bool _submitting = false;
  String? _errorMessage;
  bool _hasErrorReplies = false;

  // Existing controllers preserved
  final _panCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _intlNameCtrl = TextEditingController();
  final _intlBizCtrl = TextEditingController();
  String _intlType = 'personal';
  File? _intlDocFile;

  final _constituencyCtrl = TextEditingController();
  final _partyCtrl = TextEditingController();
  String? _digilockerVerificationId;
  String? _digilockerReferenceId;
  String? _digilockerUrl;
  File? _mcmcFile;

  // Local UI-only chat state
  final _composerCtrl = TextEditingController();
  final _composerFocus = FocusNode();
  final _scrollCtrl = ScrollController();
  final List<_ChatMsg> _messages = [];
  late _KycChatStep _step;
  String _lastSubmittedInput = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _composerCtrl.addListener(_onComposerChanged);
    _seedInitialChat();
  }

  void _onComposerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    _scrollToBottom();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _composerCtrl.removeListener(_onComposerChanged);
    _composerCtrl.dispose();
    _composerFocus.dispose();
    _scrollCtrl.dispose();
    _gstCtrl.dispose();
    _panCtrl.dispose();
    _intlNameCtrl.dispose();
    _intlBizCtrl.dispose();
    _constituencyCtrl.dispose();
    _partyCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _addMsg(_ChatMsg msg) {
    _messages.add(msg);
    _scrollToBottom();
  }

  void _seedInitialChat() {
    final profile = _status.profile;
    final hasVerifiedAadhaar = profile != null &&
        profile.advertiserType == 'politician' &&
        (profile.aadhaarMasked?.trim().isNotEmpty ?? false);
    final hasMcmcUploaded =
        profile?.mcmcDocumentUrl?.trim().isNotEmpty ?? false;

    if (profile != null && profile.verificationStatus == 'pending') {
      if (hasVerifiedAadhaar && !hasMcmcUploaded) {
        _selectedTab = 'politician';
        _digilockerVerificationId = 'ALREADY_VERIFIED';
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.chip,
            text: appL10n.banner_aadhaarAlreadyVerified(profile.aadhaarMasked ?? ''),
          ),
        );
        _step = _KycChatStep.enterConstituency;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: appL10n.banner_enterConstituencyPrompt,
          ),
        );
        return;
      }

      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.chip,
          text: appL10n.banner_kycSubmittedPending,
          isWarning: true,
        ),
      );
      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.statusCard,
          title: appL10n.banner_pendingAdminApprovalTitle,
          text: hasVerifiedAadhaar
              ? appL10n.banner_aadhaarVerifiedMcmcPending(
                  profile.aadhaarMasked ?? '',
                )
              : appL10n.banner_kycSubmittedAdminPending,
          isPendingStatus: true,
          statusButtonLabel: appL10n.banner_refreshStatus,
        ),
      );
      _step = _KycChatStep.done;
      return;
    }

    if (profile != null && profile.verificationStatus == 'rejected') {
      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.error,
          title: appL10n.banner_previousKycRejected,
          text: profile.rejectionReason ?? appL10n.banner_resubmitValidDetails,
        ),
      );
      if (hasVerifiedAadhaar) {
        _selectedTab = 'politician';
        _digilockerVerificationId = 'ALREADY_VERIFIED';
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.chip,
            text: appL10n.banner_aadhaarAlreadyVerified(profile.aadhaarMasked ?? ''),
          ),
        );
        _step = _KycChatStep.enterConstituency;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: appL10n.banner_enterConstituencyResubmit,
          ),
        );
        return;
      }
    }

    if (_status.isIndian) {
      _step = _KycChatStep.chooseType;
      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: appL10n.banner_whoIsRunningAd,
        ),
      );
    } else {
      _step = _KycChatStep.intlChooseType;
      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: appL10n.banner_whoIsRunningAd,
        ),
      );
    }
  }

  void _resetToTypeChoice() {
    _composerCtrl.clear();
    _errorMessage = null;
    _hasErrorReplies = false;
    _digilockerVerificationId = null;
    _digilockerReferenceId = null;
    _digilockerUrl = null;
    _mcmcFile = null;
    _intlDocFile = null;
    setState(() {
      _step = _status.isIndian
          ? _KycChatStep.chooseType
          : _KycChatStep.intlChooseType;
      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: context.l10n.banner_chooseAgainWhoRunning,
        ),
      );
    });
  }

  void _selectIndianType(String tab, String userLabel) {
    _composerCtrl.clear();
    _errorMessage = null;
    _hasErrorReplies = false;
    setState(() {
      _selectedTab = tab;
      _addMsg(
        _ChatMsg(kind: _ChatMsgKind.user, text: userLabel, canChangeType: true),
      );
      if (tab == 'personal') {
        _step = _KycChatStep.verifyDigilocker;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: context.l10n.banner_verifyPanAadhaarDigilocker,
          ),
        );
      } else if (tab == 'business') {
        _step = _KycChatStep.enterGstin;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: context.l10n.banner_enter15DigitGstin,
          ),
        );
      } else {
        if (!_status.politicalAdsEnabled) {
          _addMsg(
            _ChatMsg(
              kind: _ChatMsgKind.error,
              title: context.l10n.banner_politicalAdsClosedTitle,
              text: context.l10n.banner_politicalAdsClosedMessage,
            ),
          );
          _step = _KycChatStep.chooseType;
        } else {
          final existingProfile = _status.profile;
          if (existingProfile != null &&
              existingProfile.advertiserType == 'politician' &&
              (existingProfile.aadhaarMasked?.trim().isNotEmpty ?? false)) {
            _digilockerVerificationId = 'ALREADY_VERIFIED';
            _step = _KycChatStep.enterConstituency;
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.chip,
                text: context.l10n.banner_aadhaarAlreadyVerified(
                  existingProfile.aadhaarMasked ?? '',
                ),
              ),
            );
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: context.l10n.banner_enterConstituencyPrompt,
              ),
            );
          } else {
            _step = _KycChatStep.verifyDigilocker;
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: context.l10n.banner_verifyAadhaarDigilocker,
              ),
            );
          }
        }
      }
    });
  }

  void _selectIntlType(String type, String userLabel) {
    _composerCtrl.clear();
    _errorMessage = null;
    _hasErrorReplies = false;
    setState(() {
      _intlType = type;
      _addMsg(
        _ChatMsg(kind: _ChatMsgKind.user, text: userLabel, canChangeType: true),
      );
      _step = _KycChatStep.intlFullName;
      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: context.l10n.banner_enterFullNamePrompt,
        ),
      );
    });
  }

  Future<void> _refreshStatus() async {
    setState(() => _submitting = true);
    try {
      final latest = await BannerRepo.getKycStatus();
      if (!mounted) return;
      setState(() => _status = latest);
      if (latest.isVerified) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _addMsg(
            _ChatMsg(
              kind: _ChatMsgKind.chip,
              text: context.l10n.banner_reviewStillPending,
              isWarning: true,
            ),
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_statusCheckFailed,
            text: e.toString(),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifyPan() async {
    FocusScope.of(context).unfocus();
    final pan = _panCtrl.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$').hasMatch(pan)) {
      final msg = context.l10n.banner_invalidPanMessage;
      setState(() {
        _errorMessage = msg;
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_invalidPanTitle,
            text: msg,
          ),
        );
      });
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _hasErrorReplies = false;
    });
    try {
      final profile = await BannerRepo.verifyPersonalPan(pan);
      if (!mounted) return;
      final displayName = (profile.verifiedName?.trim().isNotEmpty ?? false)
          ? profile.verifiedName!.trim()
          : null;
      setState(() {
        _status = BannerKycStatusResponse(
          politicalAdsEnabled: _status.politicalAdsEnabled,
          isVerified: true,
          isIndian: _status.isIndian,
          profile: profile,
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: displayName != null
                ? context.l10n.banner_foundWithName(displayName)
                : context.l10n.banner_panVerified,
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: context.l10n.banner_allDoneStatus,
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: context.l10n.banner_verifiedAdvertiser,
            text: displayName != null
                ? context.l10n.banner_personalPanWithName(displayName)
                : context.l10n.banner_personalPan,
            isPendingStatus: false,
            statusButtonLabel: context.l10n.banner_viewPlans,
          ),
        );
        _step = _KycChatStep.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_panVerificationFailed,
            text: e.toString(),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifyGstin() async {
    FocusScope.of(context).unfocus();
    final gst = _gstCtrl.text.trim().toUpperCase();
    if (gst.length != 15) {
      final msg = context.l10n.banner_invalidGstinMessage;
      setState(() {
        _errorMessage = context.l10n.banner_enterValid15Gstin;
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_invalidGstinTitle,
            text: msg,
          ),
        );
      });
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _hasErrorReplies = false;
    });
    try {
      final profile = await BannerRepo.verifyBusinessGstin(gst);
      if (!mounted) return;
      final legalName = (profile.gstLegalName?.trim().isNotEmpty ?? false)
          ? profile.gstLegalName!.trim()
          : ((profile.verifiedName?.trim().isNotEmpty ?? false)
              ? profile.verifiedName!.trim()
              : null);
      final preview = GstinPreviewData.fromText(gst);
      final stateName = preview.stateChip?.split(' · ').lastOrNull;
      final detailParts = <String>[
        if (legalName != null) legalName,
        if (stateName != null && stateName != preview.stateChip) stateName,
        if (profile.verificationStatus.trim().isNotEmpty)
          profile.verificationStatus,
      ];
      setState(() {
        _status = BannerKycStatusResponse(
          politicalAdsEnabled: _status.politicalAdsEnabled,
          isVerified: true,
          isIndian: _status.isIndian,
          profile: profile,
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: detailParts.isNotEmpty
                ? context.l10n.banner_foundWithName(detailParts.join(' · '))
                : context.l10n.banner_gstinVerified,
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: context.l10n.banner_allDoneStatus,
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: context.l10n.banner_verifiedAdvertiser,
            text: legalName != null
                ? context.l10n.banner_businessGstinWithName(legalName)
                : context.l10n.banner_businessGstin,
            isPendingStatus: false,
            statusButtonLabel: context.l10n.banner_viewPlans,
          ),
        );
        _step = _KycChatStep.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_gstinVerificationFailed,
            text: e.toString(),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _startDigilockerVerification() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _hasErrorReplies = false;
    });
    try {
      String? url = _digilockerUrl;
      String? verificationId = _digilockerVerificationId;
      String? referenceId = _digilockerReferenceId;

      final isPersonal = _selectedTab == 'personal';
      if (url == null || url.isEmpty || verificationId == null || verificationId.isEmpty) {
        final res = isPersonal
            ? await BannerRepo.createPersonalDigilockerUrl(
                redirectUrl:
                    'https://fgtracker.fgmanpower.co.in/digilocker-callback',
              )
            : await BannerRepo.createPoliticianDigilockerUrl(
                redirectUrl:
                    'https://fgtracker.fgmanpower.co.in/digilocker-callback',
              );
        url = res['url']?.toString();
        verificationId = res['verificationId']?.toString();
        referenceId = res['referenceId']?.toString();
        if (url == null || url.isEmpty || verificationId == null || verificationId.isEmpty) {
          throw Exception(
            res['message']?.toString() ??
                (mounted
                    ? context.l10n.banner_digilockerUrlFailed
                    : appL10n.banner_digilockerUrlFailed),
          );
        }
      }

      _digilockerUrl = url;
      _digilockerVerificationId = verificationId;
      _digilockerReferenceId = referenceId;
      if (mounted) setState(() => _submitting = false);

      if (!mounted) return;
      final webRes = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => BannerDigilockerWebViewScreen(
            initialUrl: url!,
            verificationId: verificationId!,
            referenceId: referenceId,
            isPersonal: isPersonal,
          ),
        ),
      );

      Map<String, dynamic>? verifiedData = webRes;
      if (verifiedData == null || verifiedData['verified'] != true) {
        verifiedData = isPersonal
            ? await BannerRepo.checkPersonalDigilockerStatus(
                verificationId: verificationId,
                referenceId: referenceId,
              )
            : await BannerRepo.checkPoliticianDigilockerStatus(
                verificationId: verificationId,
                referenceId: referenceId,
              );
      }

      if (!mounted) return;
      if (verifiedData['verified'] == true) {
        if (isPersonal) {
          final docType = (verifiedData['documentType'] ?? 'ID').toString();
          final masked = verifiedData['maskedId']?.toString() ?? '';
          final profMap = verifiedData['profile'];
          final profile = profMap is Map<String, dynamic>
              ? BannerKycProfile.fromJson(profMap)
              : null;
          setState(() {
            _errorMessage = null;
            _hasErrorReplies = false;
            _status = BannerKycStatusResponse(
              politicalAdsEnabled: _status.politicalAdsEnabled,
              isVerified: true,
              isIndian: _status.isIndian,
              profile: profile ?? _status.profile,
            );
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.chip,
                text: masked.isNotEmpty
                    ? context.l10n.banner_docVerifiedDigilockerMasked(
                        docType,
                        masked,
                      )
                    : context.l10n.banner_docVerifiedDigilocker(docType),
              ),
            );
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: context.l10n.banner_allDoneVerified,
              ),
            );
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.statusCard,
                title: context.l10n.banner_verifiedAdvertiser,
                text: context.l10n.banner_personalDocType(docType),
                isPendingStatus: false,
                statusButtonLabel: context.l10n.banner_viewPlans,
              ),
            );
            _step = _KycChatStep.done;
          });
        } else {
          final masked = verifiedData['aadhaarMasked']?.toString();
          setState(() {
            _errorMessage = null;
            _hasErrorReplies = false;
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.chip,
                text: masked != null && masked.isNotEmpty
                    ? context.l10n.banner_aadhaarVerifiedDigilockerMasked(masked)
                    : context.l10n.banner_aadhaarVerifiedDigilocker,
              ),
            );
            _step = _KycChatStep.enterConstituency;
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: context.l10n.banner_enterConstituencyPrompt,
              ),
            );
          });
        }
      } else {
        setState(() {
          _addMsg(
            _ChatMsg(
              kind: _ChatMsgKind.chip,
              text: context.l10n.banner_digilockerNotCompleted,
              isWarning: true,
            ),
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_digilockerLaunchFailed,
            text: e.toString(),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickMcmcFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (result != null && result.files.single.path != null && mounted) {
      final file = File(result.files.single.path!);
      setState(() {
        _mcmcFile = file;
        _hasErrorReplies = false;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.fileCard,
            text: file.path.split(Platform.pathSeparator).last,
          ),
        );
      });
      await _verifyPolitician();
    }
  }

  Future<void> _verifyPolitician() async {
    if (_digilockerVerificationId == null || _digilockerVerificationId!.isEmpty) {
      setState(() {
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_digilockerRequiredTitle,
            text: context.l10n.banner_digilockerRequiredMessage,
          ),
        );
      });
      return;
    }
    if (_constituencyCtrl.text.trim().isEmpty) {
      setState(() {
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_constituencyRequiredTitle,
            text: context.l10n.banner_constituencyRequiredMessage,
          ),
        );
      });
      return;
    }
    if (_mcmcFile == null) {
      setState(() {
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_mcmcRequiredTitle,
            text: context.l10n.banner_mcmcRequiredMessage,
          ),
        );
      });
      return;
    }

    setState(() {
      _submitting = true;
      _hasErrorReplies = false;
    });
    try {
      final profile = await BannerRepo.verifyPoliticianDigilockerAndMcmc(
        verificationId: _digilockerVerificationId!,
        referenceId: _digilockerReferenceId,
        constituency: _constituencyCtrl.text.trim(),
        partyName: _partyCtrl.text.trim(),
        mcmcFile: _mcmcFile!,
      );
      if (!mounted) return;
      final isPending = profile.verificationStatus == 'pending';
      setState(() {
        _status = BannerKycStatusResponse(
          politicalAdsEnabled: _status.politicalAdsEnabled,
          isVerified: !isPending,
          isIndian: _status.isIndian,
          profile: profile,
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.chip,
            text: context.l10n.banner_aadhaarVerifiedChip,
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: context.l10n.banner_allDoneStatus,
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: isPending
                ? context.l10n.banner_submittedForReview
                : context.l10n.banner_verifiedAdvertiser,
            text: context.l10n.banner_politicianPartyLabel,
            isPendingStatus: isPending,
            statusButtonLabel: isPending
                ? context.l10n.banner_refreshStatus
                : context.l10n.banner_viewPlans,
          ),
        );
        _step = _KycChatStep.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_submissionFailed,
            text: e.toString(),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickIntlDoc() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (result != null && result.files.single.path != null && mounted) {
      final file = File(result.files.single.path!);
      setState(() {
        _intlDocFile = file;
        _hasErrorReplies = false;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.fileCard,
            text: file.path.split(Platform.pathSeparator).last,
          ),
        );
      });
      await _submitIntlKyc();
    }
  }

  Future<void> _submitIntlKyc() async {
    FocusScope.of(context).unfocus();
    if (_intlNameCtrl.text.trim().isEmpty) {
      setState(() {
        _errorMessage = context.l10n.banner_fullNameRequiredMessage;
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_fullNameRequiredTitle,
            text: context.l10n.banner_fullNameRequiredMessage,
          ),
        );
      });
      return;
    }
    if (_intlDocFile == null) {
      setState(() {
        _errorMessage = context.l10n.banner_documentRequiredMessage;
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_documentRequiredTitle,
            text: context.l10n.banner_documentRequiredMessage,
          ),
        );
      });
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _hasErrorReplies = false;
    });
    try {
      final profile = await BannerRepo.submitInternationalKyc(
        advertiserType: _intlType,
        fullName: _intlNameCtrl.text.trim(),
        businessName: _intlBizCtrl.text.trim(),
        docFile: _intlDocFile!,
      );
      if (!mounted) return;
      final isPending = profile.verificationStatus == 'pending';
      setState(() {
        _status = BannerKycStatusResponse(
          politicalAdsEnabled: _status.politicalAdsEnabled,
          isVerified: !isPending,
          isIndian: _status.isIndian,
          profile: profile,
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: context.l10n.banner_allDoneStatus,
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: isPending
                ? context.l10n.banner_submittedForReview
                : context.l10n.banner_verifiedAdvertiser,
            text: _intlType == 'business'
                ? context.l10n.banner_internationalBusiness
                : context.l10n.banner_personalLabel,
            isPendingStatus: isPending,
            statusButtonLabel: isPending
                ? context.l10n.banner_refreshStatus
                : context.l10n.banner_viewPlans,
          ),
        );
        _step = _KycChatStep.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: context.l10n.banner_submissionFailed,
            text: e.toString(),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _onSendPressed() async {
    if (_submitting) return;
    if (_step == _KycChatStep.attachMcmc) {
      await _pickMcmcFile();
      return;
    }
    if (_step == _KycChatStep.intlAttachDoc) {
      await _pickIntlDoc();
      return;
    }

    final raw = _composerCtrl.text.trim();
    if (raw.isEmpty) return;
    _lastSubmittedInput = raw;
    _hasErrorReplies = false;

    switch (_step) {
      case _KycChatStep.enterPan:
        final pan = raw.toUpperCase();
        _panCtrl.text = pan;
        _composerCtrl.clear();
        setState(() => _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: pan)));
        await _verifyPan();
        break;

      case _KycChatStep.enterGstin:
        final gst = raw.toUpperCase();
        _gstCtrl.text = gst;
        _composerCtrl.clear();
        setState(() => _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: gst)));
        await _verifyGstin();
        break;

      case _KycChatStep.verifyDigilocker:
      case _KycChatStep.attachMcmc:
      case _KycChatStep.intlAttachDoc:
      case _KycChatStep.chooseType:
      case _KycChatStep.intlChooseType:
      case _KycChatStep.done:
        break;

      case _KycChatStep.enterConstituency:
        _constituencyCtrl.text = raw;
        _composerCtrl.clear();
        setState(() {
          _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: raw));
          _step = _KycChatStep.enterParty;
          _addMsg(
            _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: context.l10n.banner_enterPartyPrompt,
            ),
          );
        });
        break;

      case _KycChatStep.enterParty:
        _partyCtrl.text = raw;
        _composerCtrl.clear();
        setState(() {
          _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: raw));
          _step = _KycChatStep.attachMcmc;
          _addMsg(
            _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: context.l10n.banner_attachMcmcPrompt,
            ),
          );
        });
        break;

      case _KycChatStep.intlFullName:
        _intlNameCtrl.text = raw;
        _composerCtrl.clear();
        setState(() {
          _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: raw));
          if (_intlType == 'business') {
            _step = _KycChatStep.intlBizName;
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: context.l10n.banner_enterBusinessNameOptional,
              ),
            );
          } else {
            _step = _KycChatStep.intlAttachDoc;
            _addMsg(
              _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: context.l10n.banner_attachIdDocPrompt,
              ),
            );
          }
        });
        break;

      case _KycChatStep.intlBizName:
        _intlBizCtrl.text = raw;
        _composerCtrl.clear();
        setState(() {
          _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: raw));
          _step = _KycChatStep.intlAttachDoc;
          _addMsg(
            _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: context.l10n.banner_attachBusinessDocPrompt,
            ),
          );
        });
        break;

      case _KycChatStep.attachMcmc:
      case _KycChatStep.intlAttachDoc:
      case _KycChatStep.chooseType:
      case _KycChatStep.intlChooseType:
      case _KycChatStep.done:
        break;
    }
  }

  void _onRetryTapped() {
    if (_step == _KycChatStep.attachMcmc) {
      _pickMcmcFile();
      return;
    }
    if (_step == _KycChatStep.intlAttachDoc) {
      _pickIntlDoc();
      return;
    }
    setState(() {
      _hasErrorReplies = false;
      _composerCtrl.text = _lastSubmittedInput;
      _composerCtrl.selection = TextSelection.collapsed(
        offset: _composerCtrl.text.length,
      );
    });
    _composerFocus.requestFocus();
  }

  bool get _composerEnabled {
    if (_submitting) return false;
    return _step != _KycChatStep.chooseType &&
        _step != _KycChatStep.intlChooseType &&
        _step != _KycChatStep.verifyDigilocker &&
        _step != _KycChatStep.done;
  }

  bool get _isAttachMode =>
      _step == _KycChatStep.attachMcmc || _step == _KycChatStep.intlAttachDoc;

  bool get _canSend {
    if (_isAttachMode) return true;
    final text = _composerCtrl.text.trim();
    switch (_step) {
      case _KycChatStep.enterPan:
        return text.isNotEmpty;
      case _KycChatStep.enterGstin:
        return text.isNotEmpty;
      case _KycChatStep.enterConstituency:
      case _KycChatStep.enterParty:
      case _KycChatStep.intlFullName:
      case _KycChatStep.intlBizName:
        return text.isNotEmpty;
      case _KycChatStep.attachMcmc:
      case _KycChatStep.intlAttachDoc:
        return true;
      case _KycChatStep.chooseType:
      case _KycChatStep.intlChooseType:
      case _KycChatStep.verifyDigilocker:
      case _KycChatStep.done:
        return false;
    }
  }

  String get _composerHint {
    switch (_step) {
      case _KycChatStep.chooseType:
      case _KycChatStep.intlChooseType:
        return context.l10n.banner_hintChooseOption;
      case _KycChatStep.verifyDigilocker:
        return context.l10n.banner_hintUseDigilocker;
      case _KycChatStep.enterPan:
        return context.l10n.banner_hintEnterPan;
      case _KycChatStep.enterGstin:
        return context.l10n.banner_hintEnterGstin;
      case _KycChatStep.enterConstituency:
        return context.l10n.banner_hintEnterConstituency;
      case _KycChatStep.enterParty:
        return context.l10n.banner_hintEnterParty;
      case _KycChatStep.intlFullName:
        return context.l10n.banner_hintEnterFullName;
      case _KycChatStep.intlBizName:
        return context.l10n.banner_hintEnterBusinessName;
      case _KycChatStep.attachMcmc:
      case _KycChatStep.intlAttachDoc:
        return context.l10n.banner_hintAttachFile;
      case _KycChatStep.done:
        return context.l10n.banner_hintVerificationComplete;
    }
  }

  TextInputType get _keyboardType => TextInputType.text;

  TextCapitalization get _textCapitalization {
    if (_step == _KycChatStep.enterPan || _step == _KycChatStep.enterGstin) {
      return TextCapitalization.characters;
    }
    return TextCapitalization.words;
  }

  int? get _maxLength {
    switch (_step) {
      case _KycChatStep.enterPan:
        return 10;
      case _KycChatStep.enterGstin:
        return 15;
      default:
        return null;
    }
  }

  List<TextInputFormatter>? get _inputFormatters {
    switch (_step) {
      case _KycChatStep.enterPan:
        return [_UpperCaseFormatter(), LengthLimitingTextInputFormatter(10)];
      case _KycChatStep.enterGstin:
        return [_UpperCaseFormatter(), LengthLimitingTextInputFormatter(15)];
      default:
        return null;
    }
  }

  List<KycQuickReplyItem> get _quickReplies {
    if (_submitting) return const [];
    if (_hasErrorReplies && (_errorMessage == null || _errorMessage!.isNotEmpty)) {
      return [
        KycQuickReplyItem(
          label: context.l10n.common_tryAgain,
          onTap: _onRetryTapped,
        ),
        if (_selectedTab == 'politician')
          KycQuickReplyItem(
            label: context.l10n.banner_openDigilocker,
            onTap: _startDigilockerVerification,
          ),
        if (_selectedTab == 'business' && _step == _KycChatStep.enterGstin)
          KycQuickReplyItem(
            label: context.l10n.banner_usePersonalDigilocker,
            onTap: () => _selectIndianType(
              'personal',
              context.l10n.banner_myselfPanAadhaar,
            ),
          ),
      ];
    }
    if (_step == _KycChatStep.chooseType) {
      return [
        KycQuickReplyItem(
          label: context.l10n.banner_myselfPanAadhaar,
          onTap: () => _selectIndianType(
            'personal',
            context.l10n.banner_myselfPanAadhaar,
          ),
        ),
        KycQuickReplyItem(
          label: context.l10n.banner_myBusinessGstin,
          onTap: () => _selectIndianType(
            'business',
            context.l10n.banner_myBusinessGstin,
          ),
        ),
        KycQuickReplyItem(
          label: context.l10n.banner_politicianPartyLabel,
          onTap: () => _selectIndianType(
            'politician',
            context.l10n.banner_politicianPartyLabel,
          ),
        ),
      ];
    }
    if (_step == _KycChatStep.intlChooseType) {
      return [
        KycQuickReplyItem(
          label: context.l10n.banner_personalIndividual,
          onTap: () => _selectIntlType(
            'personal',
            context.l10n.banner_personalIndividual,
          ),
        ),
        KycQuickReplyItem(
          label: context.l10n.banner_businessCompany,
          onTap: () => _selectIntlType(
            'business',
            context.l10n.banner_businessCompany,
          ),
        ),
      ];
    }
    if (_step == _KycChatStep.verifyDigilocker) {
      return [
        KycQuickReplyItem(
          label: context.l10n.banner_verifyWithDigilocker,
          onTap: _startDigilockerVerification,
        ),
        if (_digilockerVerificationId != null)
          KycQuickReplyItem(
            label: context.l10n.banner_checkStatus,
            onTap: _startDigilockerVerification,
          ),
      ];
    }
    if (_step == _KycChatStep.enterParty) {
      return [
        KycQuickReplyItem(
          label: context.l10n.banner_independent,
          onTap: () {
            _composerCtrl.text = context.l10n.banner_independent;
            _onSendPressed();
          },
        ),
      ];
    }
    if (_step == _KycChatStep.intlBizName) {
      return [
        KycQuickReplyItem(
          label: context.l10n.banner_skip,
          onTap: () {
            _intlBizCtrl.clear();
            _composerCtrl.clear();
            setState(() {
              _addMsg(
                _ChatMsg(kind: _ChatMsgKind.user, text: context.l10n.banner_skip),
              );
              _step = _KycChatStep.intlAttachDoc;
              _addMsg(
                _ChatMsg(
                  kind: _ChatMsgKind.bot,
                  text: context.l10n.banner_attachIdOrBusinessDocPrompt,
                ),
              );
            });
          },
        ),
      ];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final replies = _quickReplies;
    final stackedReplies =
        _step == _KycChatStep.chooseType || _step == _KycChatStep.intlChooseType;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Get.back();
      },
      child: Scaffold(
        backgroundColor: KycChatPalette.lavenderBg,
        body: Column(
          children: [
            KycChatHeader(onBack: () => Get.back()),
          Expanded(
            child: ListView.separated(
              controller: _scrollCtrl,
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
              itemCount: _messages.length + (_submitting ? 1 : 0),
              separatorBuilder: (_, __) => SizedBox(height: 10.h),
              itemBuilder: (context, index) {
                if (_submitting && index == _messages.length) {
                  return const KycTypingBubble();
                }
                final m = _messages[index];
                switch (m.kind) {
                  case _ChatMsgKind.bot:
                    return KycBotBubble(text: m.text);
                  case _ChatMsgKind.user:
                    return KycUserBubble(
                      text: m.text,
                      onChangeType: m.canChangeType && !_submitting
                          ? _resetToTypeChoice
                          : null,
                    );
                  case _ChatMsgKind.error:
                    return KycErrorBotBubble(
                      title: m.title ?? context.l10n.common_error,
                      message: m.text,
                    );
                  case _ChatMsgKind.chip:
                    return KycSystemChip(text: m.text, isWarning: m.isWarning);
                  case _ChatMsgKind.fileCard:
                    return KycFileCardBubble(
                      fileName: m.text,
                      uploading: _submitting && index == _messages.length - 1,
                    );
                  case _ChatMsgKind.statusCard:
                    return KycStatusCardBubble(
                      title: m.title ?? context.l10n.banner_verifiedAdvertiser,
                      subtitle: m.text,
                      isPending: m.isPendingStatus,
                      buttonLabel:
                          m.statusButtonLabel ?? context.l10n.banner_viewPlans,
                      onButtonTap: m.isPendingStatus
                          ? _refreshStatus
                          : () => Navigator.pop(context, true),
                    );
                }
              },
            ),
          ),
          if (replies.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
              child: KycQuickReplyList(items: replies, stacked: stackedReplies),
            ),
          KycChatComposer(
            controller: _composerCtrl,
            focusNode: _composerFocus,
            hintText: _composerHint,
            enabled: _composerEnabled,
            isAttachMode: _isAttachMode,
            canSend: _canSend,
            keyboardType: _keyboardType,
            textCapitalization: _textCapitalization,
            maxLength: _maxLength,
            inputFormatters: _inputFormatters,
            onSendOrAttach: _onSendPressed,
          ),
        ],
      ),
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

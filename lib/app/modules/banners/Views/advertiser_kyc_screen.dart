import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/modules/banners/Widgets/advertiser_kyc_widgets.dart';
import 'package:fgtracker/app/modules/banners/Widgets/kyc_chat_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum _KycChatStep {
  chooseType,
  enterPan,
  enterGstin,
  enterAadhaar,
  enterOtp,
  enterConstituency,
  enterParty,
  attachMcmc,
  intlChooseType,
  intlFullName,
  intlBizName,
  intlAttachDoc,
  done,
}

enum _ChatMsgKind { bot, user, error, chip, otpPreview, fileCard, statusCard }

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

  final _aadhaarCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _constituencyCtrl = TextEditingController();
  final _partyCtrl = TextEditingController();
  String? _aadhaarRefId;
  String? _aadhaarLast4;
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
    if (_step == _KycChatStep.enterOtp) {
      _otpCtrl.text = _composerCtrl.text;
    }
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
    _aadhaarCtrl.dispose();
    _otpCtrl.dispose();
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
    if (profile != null && profile.verificationStatus == 'pending') {
      _addMsg(
        const _ChatMsg(
          kind: _ChatMsgKind.chip,
          text: 'KYC submitted · Review pending',
          isWarning: true,
        ),
      );
      _addMsg(
        const _ChatMsg(
          kind: _ChatMsgKind.statusCard,
          title: 'Pending Admin Approval',
          text:
              'Your KYC details have been submitted. Admin approval is pending.',
          isPendingStatus: true,
          statusButtonLabel: 'Refresh Status',
        ),
      );
      _step = _KycChatStep.done;
      return;
    }

    if (profile != null && profile.verificationStatus == 'rejected') {
      _addMsg(
        _ChatMsg(
          kind: _ChatMsgKind.error,
          title: 'Previous KYC Rejected',
          text: profile.rejectionReason ?? 'Please resubmit valid details',
        ),
      );
    }

    if (_status.isIndian) {
      _step = _KycChatStep.chooseType;
      _addMsg(
        const _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: "Hi! Who's running this ad?",
        ),
      );
    } else {
      _step = _KycChatStep.intlChooseType;
      _addMsg(
        const _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: "Hi! Who's running this ad?",
        ),
      );
    }
  }

  void _resetToTypeChoice() {
    _composerCtrl.clear();
    _errorMessage = null;
    _hasErrorReplies = false;
    _aadhaarRefId = null;
    _aadhaarLast4 = null;
    _mcmcFile = null;
    _intlDocFile = null;
    setState(() {
      _step = _status.isIndian
          ? _KycChatStep.chooseType
          : _KycChatStep.intlChooseType;
      _addMsg(
        const _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: "Sure, choose again: who's running this ad?",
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
        _step = _KycChatStep.enterPan;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: 'Enter your 10-character PAN.',
          ),
        );
      } else if (tab == 'business') {
        _step = _KycChatStep.enterGstin;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: 'Great! Enter your 15-digit GSTIN.',
          ),
        );
      } else {
        if (!_status.politicalAdsEnabled) {
          _addMsg(
            const _ChatMsg(
              kind: _ChatMsgKind.error,
              title: 'Political ads are closed',
              text:
                  'Political / Election advertisements are currently closed. They are enabled only during active election windows.',
            ),
          );
          _step = _KycChatStep.chooseType;
        } else {
          _step = _KycChatStep.enterAadhaar;
          _addMsg(
            const _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: 'Enter your Aadhaar number to get an OTP.',
            ),
          );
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
        const _ChatMsg(
          kind: _ChatMsgKind.bot,
          text: 'Enter your full name.',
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
            const _ChatMsg(
              kind: _ChatMsgKind.chip,
              text: 'Review is still pending',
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
            title: 'Status check failed',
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
      const msg = 'Enter a valid 10-character PAN (e.g. ABCDE1234F)';
      setState(() {
        _errorMessage = msg;
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: "This PAN doesn't look right",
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
                ? '✓ Found\n$displayName'
                : '✓ PAN verified',
          ),
        );
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: "All done! Here's your status:",
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: 'Verified advertiser',
            text: displayName != null
                ? 'Personal (PAN) · $displayName'
                : 'Personal (PAN)',
            isPendingStatus: false,
            statusButtonLabel: 'View plans',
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
            title: 'PAN verification failed',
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
      const msg = 'It starts with a 2-digit state code, like 27.';
      setState(() {
        _errorMessage = 'Enter a valid 15-character GSTIN';
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: "This GSTIN doesn't look right",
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
                ? '✓ Found\n${detailParts.join(' · ')}'
                : '✓ GSTIN verified',
          ),
        );
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: "All done! Here's your status:",
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: 'Verified advertiser',
            text: legalName != null
                ? 'Business (GSTIN) · $legalName'
                : 'Business (GSTIN)',
            isPendingStatus: false,
            statusButtonLabel: 'View plans',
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
            title: 'GSTIN verification failed',
            text: e.toString(),
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _sendAadhaarOtp() async {
    FocusScope.of(context).unfocus();
    final digits = _aadhaarCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 12) {
      const msg = 'Enter a valid 12-digit Aadhaar number';
      setState(() {
        _errorMessage = msg;
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: 'Invalid Aadhaar number',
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
      final res = await BannerRepo.sendPoliticianAadhaarOtp(digits);
      final ref = res['refId']?.toString();
      if (ref == null || ref.isEmpty) {
        throw Exception(
          res['message']?.toString() ?? 'Failed to receive OTP reference ID',
        );
      }
      if (!mounted) return;
      setState(() {
        _aadhaarRefId = ref;
        _aadhaarLast4 = digits.substring(8);
        _otpCtrl.clear();
        _composerCtrl.clear();
        _step = _KycChatStep.enterOtp;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.otpPreview,
            text: 'Enter OTP',
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _hasErrorReplies = true;
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.error,
            title: 'Failed to send OTP',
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
    if (_aadhaarRefId == null || _otpCtrl.text.trim().isEmpty) {
      setState(() {
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: 'Aadhaar OTP required',
            text: 'Please send and enter Aadhaar OTP',
          ),
        );
      });
      return;
    }
    if (_constituencyCtrl.text.trim().isEmpty) {
      setState(() {
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: 'Constituency required',
            text: 'Election / Constituency name is required',
          ),
        );
      });
      return;
    }
    if (_mcmcFile == null) {
      setState(() {
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: 'MCMC certificate required',
            text: 'Please upload MCMC Pre-Certification document',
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
      final profile = await BannerRepo.verifyPoliticianAadhaarAndMcmc(
        refId: _aadhaarRefId!,
        otp: _otpCtrl.text.trim(),
        aadhaarLast4: _aadhaarLast4 ?? 'XXXX',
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
          const _ChatMsg(
            kind: _ChatMsgKind.chip,
            text: '✓ Aadhaar verified',
          ),
        );
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: "All done! Here's your status:",
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: isPending ? 'Submitted for review' : 'Verified advertiser',
            text: 'Politician / party',
            isPendingStatus: isPending,
            statusButtonLabel: isPending ? 'Refresh Status' : 'View plans',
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
            title: 'Submission failed',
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
        _errorMessage = 'Full name is required';
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: 'Full name required',
            text: 'Full name is required',
          ),
        );
      });
      return;
    }
    if (_intlDocFile == null) {
      setState(() {
        _errorMessage = 'Please upload your ID or Business document';
        _hasErrorReplies = true;
        _addMsg(
          const _ChatMsg(
            kind: _ChatMsgKind.error,
            title: 'Document required',
            text: 'Please upload your ID or Business document',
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
          const _ChatMsg(
            kind: _ChatMsgKind.bot,
            text: "All done! Here's your status:",
          ),
        );
        _addMsg(
          _ChatMsg(
            kind: _ChatMsgKind.statusCard,
            title: isPending ? 'Submitted for review' : 'Verified advertiser',
            text: _intlType == 'business' ? 'International Business' : 'Personal',
            isPendingStatus: isPending,
            statusButtonLabel: isPending ? 'Refresh Status' : 'View plans',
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
            title: 'Submission failed',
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

      case _KycChatStep.enterAadhaar:
        final digits = raw.replaceAll(RegExp(r'\D'), '');
        _aadhaarCtrl.text = digits;
        _composerCtrl.clear();
        final masked = digits.length == 12
            ? 'XXXX XXXX ${digits.substring(8)}'
            : raw;
        setState(
          () => _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: masked)),
        );
        await _sendAadhaarOtp();
        break;

      case _KycChatStep.enterOtp:
        _otpCtrl.text = raw;
        _composerCtrl.clear();
        setState(() {
          _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: raw));
          _step = _KycChatStep.enterConstituency;
          _addMsg(
            const _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: 'Enter the Election / Constituency name.',
            ),
          );
        });
        break;

      case _KycChatStep.enterConstituency:
        _constituencyCtrl.text = raw;
        _composerCtrl.clear();
        setState(() {
          _addMsg(_ChatMsg(kind: _ChatMsgKind.user, text: raw));
          _step = _KycChatStep.enterParty;
          _addMsg(
            const _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: "Enter the Party name (or tap 'Independent').",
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
            const _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: 'Last step: attach your MCMC pre-certificate.',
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
              const _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: 'Enter your Business name (optional).',
              ),
            );
          } else {
            _step = _KycChatStep.intlAttachDoc;
            _addMsg(
              const _ChatMsg(
                kind: _ChatMsgKind.bot,
                text: 'Last step: attach your ID document.',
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
            const _ChatMsg(
              kind: _ChatMsgKind.bot,
              text: 'Last step: attach your Business registration document.',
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
      case _KycChatStep.enterAadhaar:
        return text.replaceAll(RegExp(r'\D'), '').length == 12;
      case _KycChatStep.enterOtp:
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
      case _KycChatStep.done:
        return false;
    }
  }

  String get _composerHint {
    switch (_step) {
      case _KycChatStep.chooseType:
      case _KycChatStep.intlChooseType:
        return 'Choose an option above…';
      case _KycChatStep.enterPan:
        return 'Enter 10-character PAN…';
      case _KycChatStep.enterGstin:
        return 'Enter 15-digit GSTIN…';
      case _KycChatStep.enterAadhaar:
        return 'Enter 12-digit Aadhaar…';
      case _KycChatStep.enterOtp:
        return 'Enter OTP…';
      case _KycChatStep.enterConstituency:
        return 'Enter constituency…';
      case _KycChatStep.enterParty:
        return 'Enter party name…';
      case _KycChatStep.intlFullName:
        return 'Enter full name…';
      case _KycChatStep.intlBizName:
        return 'Enter business name…';
      case _KycChatStep.attachMcmc:
      case _KycChatStep.intlAttachDoc:
        return 'Attach file…';
      case _KycChatStep.done:
        return 'Verification complete';
    }
  }

  TextInputType get _keyboardType {
    if (_step == _KycChatStep.enterAadhaar || _step == _KycChatStep.enterOtp) {
      return TextInputType.number;
    }
    return TextInputType.text;
  }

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
      case _KycChatStep.enterOtp:
        return 6;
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
      case _KycChatStep.enterAadhaar:
        return [AadhaarNumberFormatter()];
      case _KycChatStep.enterOtp:
        return [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ];
      default:
        return null;
    }
  }

  List<KycQuickReplyItem> get _quickReplies {
    if (_submitting) return const [];
    if (_hasErrorReplies && (_errorMessage == null || _errorMessage!.isNotEmpty)) {
      return [
        KycQuickReplyItem(label: 'Try again', onTap: _onRetryTapped),
        if (_selectedTab == 'business' && _step == _KycChatStep.enterGstin)
          KycQuickReplyItem(
            label: 'Use PAN instead',
            onTap: () => _selectIndianType('personal', 'Myself (PAN)'),
          ),
      ];
    }
    if (_step == _KycChatStep.chooseType) {
      return [
        KycQuickReplyItem(
          label: 'Myself (PAN)',
          onTap: () => _selectIndianType('personal', 'Myself (PAN)'),
        ),
        KycQuickReplyItem(
          label: 'My business (GSTIN)',
          onTap: () => _selectIndianType('business', 'My business (GSTIN)'),
        ),
        KycQuickReplyItem(
          label: 'Politician / party',
          onTap: () => _selectIndianType('politician', 'Politician / party'),
        ),
      ];
    }
    if (_step == _KycChatStep.intlChooseType) {
      return [
        KycQuickReplyItem(
          label: 'Personal (Individual)',
          onTap: () => _selectIntlType('personal', 'Personal (Individual)'),
        ),
        KycQuickReplyItem(
          label: 'Business / Company',
          onTap: () => _selectIntlType('business', 'Business / Company'),
        ),
      ];
    }
    if (_step == _KycChatStep.enterOtp && _aadhaarRefId != null) {
      return [
        KycQuickReplyItem(label: 'Resend OTP', onTap: _sendAadhaarOtp),
      ];
    }
    if (_step == _KycChatStep.enterParty) {
      return [
        KycQuickReplyItem(
          label: 'Independent',
          onTap: () {
            _composerCtrl.text = 'Independent';
            _onSendPressed();
          },
        ),
      ];
    }
    if (_step == _KycChatStep.intlBizName) {
      return [
        KycQuickReplyItem(
          label: 'Skip',
          onTap: () {
            _intlBizCtrl.clear();
            _composerCtrl.clear();
            setState(() {
              _addMsg(const _ChatMsg(kind: _ChatMsgKind.user, text: 'Skip'));
              _step = _KycChatStep.intlAttachDoc;
              _addMsg(
                const _ChatMsg(
                  kind: _ChatMsgKind.bot,
                  text: 'Last step: attach your ID / Business document.',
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

    return Scaffold(
      backgroundColor: KycChatPalette.lavenderBg,
      body: Column(
        children: [
          KycChatHeader(onBack: () => Navigator.pop(context)),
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
                      title: m.title ?? 'Error',
                      message: m.text,
                    );
                  case _ChatMsgKind.chip:
                    return KycSystemChip(text: m.text, isWarning: m.isWarning);
                  case _ChatMsgKind.otpPreview:
                    return KycBotBubble(
                      text: m.text,
                      child: KycOtpBoxesPreview(
                        otpText: _step == _KycChatStep.enterOtp
                            ? _composerCtrl.text
                            : _otpCtrl.text,
                      ),
                    );
                  case _ChatMsgKind.fileCard:
                    return KycFileCardBubble(
                      fileName: m.text,
                      uploading: _submitting && index == _messages.length - 1,
                    );
                  case _ChatMsgKind.statusCard:
                    return KycStatusCardBubble(
                      title: m.title ?? 'Verified advertiser',
                      subtitle: m.text,
                      isPending: m.isPendingStatus,
                      buttonLabel: m.statusButtonLabel ?? 'Plans dekho',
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

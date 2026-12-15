import 'dart:developer';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/modules/banners/Widgets/kyc_chat_widgets.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

enum _SupportStep {
  chooseTopic,
  chooseType,
  chooseSubOption,
  enterDetails,
  done,
}

enum _SupportMsgKind {
  bot,
  user,
  error,
  statusCard,
}

class _SupportOption {
  final String id;
  final String Function(AppLocalizations l10n) label;

  const _SupportOption({
    required this.id,
    required this.label,
  });
}

class _SupportChatMsg {
  final _SupportMsgKind kind;
  final String text;
  final String? title;
  final bool canChangeType;

  const _SupportChatMsg({
    required this.kind,
    this.text = '',
    this.title,
    this.canChangeType = false,
  });
}

/// Opens the Support & Feedback chat flow inside a dismissible overlay popup.
/// Tapping anywhere outside the popup closes it immediately.
Future<void> showSupportPopup(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogCtx, _, __) {
      final size = MediaQuery.sizeOf(dialogCtx);
      final viewInsetsBottom = MediaQuery.viewInsetsOf(dialogCtx).bottom;
      final double availableH =
          (size.height - viewInsetsBottom - 40).clamp(280.0, size.height * 0.78);
      final double popupW = (size.width * 0.92).clamp(280.0, 460.0);

      return AnimatedPadding(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: viewInsetsBottom),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 16.h),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: popupW,
                    maxHeight: availableH,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.24),
                        blurRadius: 30,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23.r),
                    child: Material(
                      color: KycChatPalette.lavenderBg,
                      child: const SupportFeedbackScreen(isPopup: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Interactive chat-style Support & Feedback flow matching Banner's KYC chat UI.
class SupportFeedbackScreen extends StatefulWidget {
  final bool isPopup;

  const SupportFeedbackScreen({super.key, this.isPopup = false});

  @override
  State<SupportFeedbackScreen> createState() => _SupportFeedbackScreenState();
}

class _SupportFeedbackScreenState extends State<SupportFeedbackScreen> {
  static const String _supportEmail = 'fgtracker@fgmanpower.com';
  static const String _supportWhatsApp = '919372723727';

  static final List<_SupportOption> _topicOptions = [
    _SupportOption(id: 'Walkie-Talkie', label: (l) => l.support_topicWalkie),
    _SupportOption(id: 'Attendance', label: (l) => l.support_topicAttendance),
    _SupportOption(id: 'Live Tracking', label: (l) => l.support_topicTracking),
    _SupportOption(id: 'Safe Zone', label: (l) => l.support_topicSafeZone),
    _SupportOption(id: 'Safe Route', label: (l) => l.support_topicSafeRoute),
    _SupportOption(id: 'Chat', label: (l) => l.support_topicChat),
    _SupportOption(id: 'Calling', label: (l) => l.support_topicCalls),
    _SupportOption(
      id: 'Plans & Payments',
      label: (l) => l.support_topicPlansPayments,
    ),
    _SupportOption(id: 'Banner Ads', label: (l) => l.support_topicBannerAds),
    _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
  ];

  static final List<_SupportOption> _typeOptions = [
    _SupportOption(
      id: 'Feedback / Suggestion',
      label: (l) => l.support_typeFeedback,
    ),
    _SupportOption(
      id: 'Report an Issue',
      label: (l) => l.support_typeIssue,
    ),
    _SupportOption(
      id: 'Plan / Payment Help',
      label: (l) => l.support_typeAccountBilling,
    ),
    _SupportOption(id: 'Other Query', label: (l) => l.support_typeOther),
  ];

  static final Map<String, List<_SupportOption>> _subOptionsByTopic = {
    'Walkie-Talkie': [
      _SupportOption(
        id: 'Audio / Voice Delay',
        label: (l) => l.support_subWalkieAudio,
      ),
      _SupportOption(
        id: 'Channel / Mic Not Working',
        label: (l) => l.support_subWalkieChannel,
      ),
      _SupportOption(
        id: 'Member Seats / Assignment',
        label: (l) => l.support_subWalkieSeats,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Attendance': [
      _SupportOption(
        id: 'Punch-In / Punch-Out',
        label: (l) => l.support_subAttPunch,
      ),
      _SupportOption(
        id: 'Camera / Selfie Verification',
        label: (l) => l.support_subAttCamera,
      ),
      _SupportOption(
        id: 'Location / Report History',
        label: (l) => l.support_subAttReport,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Live Tracking': [
      _SupportOption(
        id: 'Location Not Updating',
        label: (l) => l.support_subTrackUpdate,
      ),
      _SupportOption(
        id: 'Wrong Location / Map Pin',
        label: (l) => l.support_subTrackAccuracy,
      ),
      _SupportOption(
        id: 'Background / Battery Sync',
        label: (l) => l.support_subTrackBackground,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Safe Zone': [
      _SupportOption(
        id: 'Entry / Exit Alert Missing',
        label: (l) => l.support_subZoneAlert,
      ),
      _SupportOption(
        id: 'Create / Edit Zone Boundary',
        label: (l) => l.support_subZoneSetup,
      ),
      _SupportOption(
        id: 'Member Assignment',
        label: (l) => l.support_subZoneMembers,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Safe Route': [
      _SupportOption(
        id: 'Route Deviation Alerts',
        label: (l) => l.support_subRouteDeviation,
      ),
      _SupportOption(
        id: 'Create Route / Waypoints',
        label: (l) => l.support_subRouteCreate,
      ),
      _SupportOption(
        id: 'Live Route Tracking',
        label: (l) => l.support_subRouteLive,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Chat': [
      _SupportOption(
        id: 'Message Send / Delivery',
        label: (l) => l.support_subChatDelivery,
      ),
      _SupportOption(
        id: 'Media / Location Sharing',
        label: (l) => l.support_subChatMedia,
      ),
      _SupportOption(
        id: 'Group Chat / Admin Controls',
        label: (l) => l.support_subChatGroup,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Calling': [
      _SupportOption(
        id: 'Incoming Call / Ringing',
        label: (l) => l.support_subCallRinging,
      ),
      _SupportOption(
        id: 'Audio / Video Quality',
        label: (l) => l.support_subCallQuality,
      ),
      _SupportOption(
        id: 'Call Drop / Connecting',
        label: (l) => l.support_subCallDrop,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Plans & Payments': [
      _SupportOption(
        id: 'Payment Deducted / Failed',
        label: (l) => l.support_subPayFailed,
      ),
      _SupportOption(
        id: 'Plan Activation / Renewal',
        label: (l) => l.support_subPayActivation,
      ),
      _SupportOption(
        id: 'Coupon / Pricing Query',
        label: (l) => l.support_subPayCoupon,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Banner Ads': [
      _SupportOption(
        id: 'Ad Upload / Approval Status',
        label: (l) => l.support_subBannerUpload,
      ),
      _SupportOption(
        id: 'Clicks / Impressions Analytics',
        label: (l) => l.support_subBannerAnalytics,
      ),
      _SupportOption(
        id: 'Advertiser KYC Verification',
        label: (l) => l.support_subBannerKyc,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
    'Other': [
      _SupportOption(
        id: 'App Slow / Crash',
        label: (l) => l.support_subOtherCrash,
      ),
      _SupportOption(
        id: 'Account / Profile / Login',
        label: (l) => l.support_subOtherAccount,
      ),
      _SupportOption(
        id: 'New Feature Request',
        label: (l) => l.support_subOtherFeature,
      ),
      _SupportOption(id: 'Other', label: (l) => l.support_topicOther),
    ],
  };

  final TextEditingController _composerCtrl = TextEditingController();
  final FocusNode _composerFocus = FocusNode();
  final ScrollController _scrollCtrl = ScrollController();

  final List<_SupportChatMsg> _messages = [];
  _SupportStep _step = _SupportStep.chooseTopic;
  _SupportOption? _selectedTopic;
  _SupportOption? _selectedType;
  _SupportOption? _selectedSubOption;
  String _detailsText = '';
  bool _hasSentConfirmation = false;

  @override
  void initState() {
    super.initState();
    _composerCtrl.addListener(_onComposerChanged);
    _seedInitialChat();
  }

  void _onComposerChanged() {
    if (mounted) setState(() {});
  }

  void _seedInitialChat() {
    _messages
      ..clear()
      ..add(
        _SupportChatMsg(
          kind: _SupportMsgKind.bot,
          text: appL10n.support_welcomePrompt,
        ),
      );
    _step = _SupportStep.chooseTopic;
    _selectedTopic = null;
    _selectedType = null;
    _selectedSubOption = null;
    _detailsText = '';
    _hasSentConfirmation = false;
    _composerCtrl.clear();
  }

  @override
  void dispose() {
    _composerCtrl.removeListener(_onComposerChanged);
    _composerCtrl.dispose();
    _composerFocus.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _addMsg(_SupportChatMsg msg) {
    _messages.add(msg);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _onTopicSelected(_SupportOption topic) {
    final l10n = context.l10n;
    final topicLabel = topic.label(l10n);
    setState(() {
      _selectedTopic = topic;
      _addMsg(
        _SupportChatMsg(
          kind: _SupportMsgKind.user,
          text: topicLabel,
          canChangeType: true,
        ),
      );
      _addMsg(
        _SupportChatMsg(
          kind: _SupportMsgKind.bot,
          text: l10n.support_selectTypePrompt(topicLabel),
        ),
      );
      _step = _SupportStep.chooseType;
    });
  }

  void _onTypeSelected(_SupportOption type) {
    final l10n = context.l10n;
    final topicLabel = _selectedTopic?.label(l10n) ?? l10n.support_topicOther;
    final typeLabel = type.label(l10n);
    setState(() {
      _selectedType = type;
      _addMsg(_SupportChatMsg(kind: _SupportMsgKind.user, text: typeLabel));
      _addMsg(
        _SupportChatMsg(
          kind: _SupportMsgKind.bot,
          text: l10n.support_selectRelatedPrompt(topicLabel),
        ),
      );
      _step = _SupportStep.chooseSubOption;
    });
  }

  void _onSubOptionSelected(_SupportOption subOption) {
    final l10n = context.l10n;
    final topicLabel = _selectedTopic?.label(l10n) ?? l10n.support_topicOther;
    final typeLabel = _selectedType?.label(l10n) ?? l10n.support_typeOther;
    final subLabel = subOption.label(l10n);
    setState(() {
      _selectedSubOption = subOption;
      _addMsg(_SupportChatMsg(kind: _SupportMsgKind.user, text: subLabel));
      _addMsg(
        _SupportChatMsg(
          kind: _SupportMsgKind.bot,
          text: l10n.support_describePrompt(typeLabel, topicLabel),
        ),
      );
      _step = _SupportStep.enterDetails;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _composerFocus.requestFocus();
    });
  }

  void _onSkipDetails() {
    if (_step != _SupportStep.enterDetails) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _detailsText = '';
      _composerCtrl.clear();
      _addMsg(const _SupportChatMsg(kind: _SupportMsgKind.statusCard));
      _step = _SupportStep.done;
    });
  }

  void _onSendPressed() {
    if (_step != _SupportStep.enterDetails) return;
    final raw = _composerCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _addMsg(
          _SupportChatMsg(
            kind: _SupportMsgKind.error,
            title: context.l10n.common_error,
            text: context.l10n.support_emptyMessageError,
          ),
        );
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _detailsText = raw;
      _composerCtrl.clear();
      _addMsg(_SupportChatMsg(kind: _SupportMsgKind.user, text: raw));
      _addMsg(const _SupportChatMsg(kind: _SupportMsgKind.statusCard));
      _step = _SupportStep.done;
    });
  }

  void _resetChat() {
    FocusScope.of(context).unfocus();
    setState(() {
      _seedInitialChat();
    });
  }

  String _buildFormattedBody() {
    final l10n = context.l10n;
    final topicId = _selectedTopic?.id ?? 'Other';
    final topicLocal = _selectedTopic?.label(l10n) ?? l10n.support_topicOther;
    final typeId = _selectedType?.id ?? 'Other Query';
    final typeLocal = _selectedType?.label(l10n) ?? l10n.support_typeOther;
    final subId = _selectedSubOption?.id ?? 'Other';
    final subLocal =
        _selectedSubOption?.label(l10n) ?? l10n.support_topicOther;

    String? userName;
    String? userPhone;
    String? userId;
    try {
      if (Get.isRegistered<HomeController>()) {
        final user = Get.find<HomeController>().userData.value;
        userName = user.name?.trim();
        userPhone = user.mobileNo?.trim();
        userId = user.userId?.toString();
      }
      userPhone ??= Global.storageServices.get(PrefConst.userPhone)?.toString();
      userId ??= Global.storageServices.get(PrefConst.userId)?.toString();
    } catch (_) {}

    final lines = <String>[
      'FG Tracker Support Request',
      'Feature: $topicId ($topicLocal)',
      'Category: $typeId ($typeLocal)',
      'Related To: $subId ($subLocal)',
      'App Version: v${ConstRes.appVersion}',
      if (userName != null && userName.isNotEmpty) 'User: $userName',
      if (userPhone != null && userPhone.isNotEmpty) 'Phone: $userPhone',
      if (userId != null && userId.isNotEmpty) 'User ID: $userId',
      if (_detailsText.isNotEmpty) ...[
        '',
        'Details:',
        _detailsText,
      ],
    ];
    return lines.join('\n');
  }

  Future<void> _sendViaEmail() async {
    final topicId = _selectedTopic?.id ?? 'Support';
    final subId = _selectedSubOption?.id ?? _selectedType?.id ?? 'Feedback';
    final subject = '[FG Tracker Support] $topicId - $subId';
    final body = _buildFormattedBody();
    final uri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );
    await _launchSupportUri(uri);
  }

  Future<void> _sendViaWhatsApp() async {
    final body = _buildFormattedBody();
    final encoded = Uri.encodeComponent(body);
    final waAppUri =
        Uri.parse('whatsapp://send?phone=$_supportWhatsApp&text=$encoded');
    final waWebUri = Uri.parse('https://wa.me/$_supportWhatsApp?text=$encoded');
    try {
      if (await canLaunchUrl(waAppUri)) {
        await launchUrl(waAppUri, mode: LaunchMode.externalApplication);
        _markSentConfirmed();
        return;
      }
      if (await launchUrl(waWebUri, mode: LaunchMode.externalApplication)) {
        _markSentConfirmed();
        return;
      }
      if (mounted) {
        Utils().fluttertoast(context.l10n.chatList_whatsappOpenFailed);
      }
    } catch (e) {
      log('SupportFeedback WhatsApp error: $e');
      try {
        await launchUrl(waWebUri, mode: LaunchMode.externalApplication);
        _markSentConfirmed();
      } catch (_) {
        if (mounted) {
          Utils().fluttertoast(context.l10n.chatList_whatsappOpenFailed);
        }
      }
    }
  }

  Future<void> _launchSupportUri(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _markSentConfirmed();
      } else if (mounted) {
        Utils().fluttertoast(context.l10n.chat_unableToOpen);
      }
    } catch (e) {
      log('SupportFeedback launch error: $e');
      if (mounted) {
        Utils().fluttertoast(context.l10n.chat_unableToOpen);
      }
    }
  }

  void _markSentConfirmed() {
    if (!mounted || _hasSentConfirmation) return;
    setState(() {
      _hasSentConfirmation = true;
      _addMsg(
        _SupportChatMsg(
          kind: _SupportMsgKind.bot,
          text: context.l10n.support_sentConfirmed,
        ),
      );
    });
  }

  List<KycQuickReplyItem> _quickReplies(AppLocalizations l10n) {
    if (_step == _SupportStep.chooseTopic) {
      return _topicOptions
          .map(
            (opt) => KycQuickReplyItem(
              label: opt.label(l10n),
              onTap: () => _onTopicSelected(opt),
            ),
          )
          .toList();
    }
    if (_step == _SupportStep.chooseType) {
      return _typeOptions
          .map(
            (opt) => KycQuickReplyItem(
              label: opt.label(l10n),
              onTap: () => _onTypeSelected(opt),
            ),
          )
          .toList();
    }
    if (_step == _SupportStep.chooseSubOption) {
      final list = _subOptionsByTopic[_selectedTopic?.id] ??
          _subOptionsByTopic['Other']!;
      return list
          .map(
            (opt) => KycQuickReplyItem(
              label: opt.label(l10n),
              onTap: () => _onSubOptionSelected(opt),
            ),
          )
          .toList();
    }
    if (_step == _SupportStep.enterDetails &&
        _selectedSubOption != null &&
        _selectedSubOption!.id != 'Other') {
      return [
        KycQuickReplyItem(
          label: l10n.support_skipDetails,
          onTap: _onSkipDetails,
        ),
      ];
    }
    if (_step == _SupportStep.done) {
      return [
        KycQuickReplyItem(
          label: l10n.support_startOver,
          onTap: _resetChat,
        ),
      ];
    }
    return const [];
  }

  String _composerHint(AppLocalizations l10n) {
    switch (_step) {
      case _SupportStep.chooseTopic:
        return l10n.support_hintChooseTopic;
      case _SupportStep.chooseType:
        return l10n.support_hintChooseType;
      case _SupportStep.chooseSubOption:
        return l10n.support_hintChooseRelated;
      case _SupportStep.enterDetails:
        return l10n.support_composerHint;
      case _SupportStep.done:
        return l10n.support_hintCompleted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final replies = _quickReplies(l10n);
    final bool stackedReplies =
        _step == _SupportStep.chooseType || _step == _SupportStep.chooseSubOption;
    final bool composerEnabled = _step == _SupportStep.enterDetails;
    final bool canSend =
        composerEnabled && _composerCtrl.text.trim().isNotEmpty;

    final Widget body = Column(
      children: [
        if (widget.isPopup)
          _buildPopupHeader(context, l10n)
        else
          KycChatHeader(
            onBack: () => Navigator.of(context).maybePop(),
            title: l10n.support_headerTitle,
            subtitle: l10n.support_headerSubtitle,
          ),
        Expanded(
          child: ListView.separated(
            controller: _scrollCtrl,
            padding: EdgeInsets.fromLTRB(
              widget.isPopup ? 12.w : 16.w,
              12.h,
              widget.isPopup ? 12.w : 16.w,
              14.h,
            ),
            physics: const BouncingScrollPhysics(),
            itemCount: _messages.length + (replies.isNotEmpty ? 1 : 0),
            separatorBuilder: (_, __) => SizedBox(height: 10.h),
            itemBuilder: (context, index) {
              if (index == _messages.length && replies.isNotEmpty) {
                return _buildCompactQuickReplies(
                  replies,
                  stacked: stackedReplies,
                );
              }
              final m = _messages[index];
              switch (m.kind) {
                case _SupportMsgKind.bot:
                  return KycBotBubble(text: m.text);
                case _SupportMsgKind.user:
                  return KycUserBubble(
                    text: m.text,
                    onChangeType: m.canChangeType ? _resetChat : null,
                  );
                case _SupportMsgKind.error:
                  return KycErrorBotBubble(
                    title: m.title ?? context.l10n.common_error,
                    message: m.text,
                  );
                case _SupportMsgKind.statusCard:
                  return _buildSummaryCard(l10n);
              }
            },
          ),
        ),
        MediaQuery.removePadding(
          context: context,
          removeBottom: widget.isPopup,
          child: KycChatComposer(
            controller: _composerCtrl,
            focusNode: _composerFocus,
            hintText: _composerHint(l10n),
            enabled: composerEnabled,
            isAttachMode: false,
            canSend: canSend,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.sentences,
            onSendOrAttach: _onSendPressed,
          ),
        ),
      ],
    );

    if (widget.isPopup) {
      return body;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Get.back();
      },
      child: Scaffold(
        backgroundColor: KycChatPalette.lavenderBg,
        body: body,
      ),
    );
  }

  Widget _buildCompactQuickReplies(
    List<KycQuickReplyItem> items, {
    required bool stacked,
  }) {
    Widget buildPill(KycQuickReplyItem item, {required bool fullWidth}) {
      return SizedBox(
        width: fullWidth ? double.infinity : null,
        child: OutlinedButton(
          onPressed: item.onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: KycChatPalette.primary,
            side: const BorderSide(
              color: KycChatPalette.primary,
              width: 1.25,
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            minimumSize: Size(0, fullWidth ? 38 : 34),
            padding: EdgeInsets.symmetric(
              horizontal: fullWidth ? 14.w : 12.w,
              vertical: fullWidth ? 9.h : 7.h,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
            ),
          ),
          child: Text(
            item.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: (fullWidth ? 12.5 : 12.0).sp.clamp(11.5, 14.0),
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
        ),
      );
    }

    if (stacked) {
      return Padding(
        padding: EdgeInsets.only(top: 2.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) SizedBox(height: 6.h),
              buildPill(items[i], fullWidth: true),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: 2.h),
      child: Wrap(
        spacing: 7.w,
        runSpacing: 7.h,
        children: items.map((item) => buildPill(item, fullWidth: false)).toList(),
      ),
    );
  }

  Widget _buildPopupHeader(BuildContext context, AppLocalizations l10n) {
    return Container(
      decoration: const BoxDecoration(gradient: KycChatPalette.headerGradient),
      padding: EdgeInsets.symmetric(
        horizontal: 14.w.clamp(12.0, 18.0),
        vertical: 12.h.clamp(10.0, 14.0),
      ),
      child: Row(
        children: [
          Container(
            width: 36.w.clamp(32.0, 40.0),
            height: 36.w.clamp(32.0, 40.0),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              'FG',
              style: TextStyle(
                fontSize: 12.5.sp.clamp(11.5, 14.5),
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w800,
                color: KycChatPalette.primary,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.support_headerTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5.sp.clamp(14.5, 17.5),
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  l10n.support_headerSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.sp.clamp(10.0, 12.5),
                    fontFamily: FontFamily.interRegular,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          if (_step != _SupportStep.chooseTopic) ...[
            Material(
              color: Colors.white.withValues(alpha: 0.18),
              shape: const CircleBorder(),
              child: InkWell(
                onTap: _resetChat,
                customBorder: const CircleBorder(),
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.refresh_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ),
            ),
            SizedBox(width: 6.w),
          ],
          Material(
            color: Colors.white.withValues(alpha: 0.18),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(AppLocalizations l10n) {
    final maxW = MediaQuery.sizeOf(context).width * 0.84;
    final topicLabel = _selectedTopic?.label(l10n) ?? l10n.support_topicOther;
    final typeLabel = _selectedType?.label(l10n) ?? l10n.support_typeOther;
    final subLabel =
        _selectedSubOption?.label(l10n) ?? l10n.support_topicOther;

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW.clamp(240.0, 480.0)),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: KycChatPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 26.w.clamp(24.0, 28.0),
                    height: 26.w.clamp(24.0, 28.0),
                    decoration: const BoxDecoration(
                      color: KycChatPalette.successText,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      l10n.support_summaryTitle,
                      style: TextStyle(
                        fontSize: 14.sp.clamp(13.0, 15.5),
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: KycChatPalette.darkInk,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              _summaryRow(l10n.support_summaryModuleLabel, topicLabel),
              SizedBox(height: 4.h),
              _summaryRow(l10n.support_summaryTypeLabel, typeLabel),
              SizedBox(height: 4.h),
              _summaryRow(l10n.support_summaryRelatedLabel, subLabel),
              if (_detailsText.isNotEmpty) ...[
                SizedBox(height: 4.h),
                _summaryRow(l10n.support_summaryMessageLabel, _detailsText),
              ],
              SizedBox(height: 12.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _sendViaEmail,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KycChatPalette.primary,
                        side: const BorderSide(
                          color: KycChatPalette.primary,
                          width: 1.5,
                        ),
                        padding: EdgeInsets.symmetric(
                          vertical: 10.h,
                          horizontal: 8.w,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.mail_outline_rounded, size: 16),
                          SizedBox(width: 5.w),
                          Flexible(
                            child: Text(
                              l10n.support_sendEmail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.sp.clamp(11.0, 13.5),
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _sendViaWhatsApp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KycChatPalette.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          vertical: 10.h,
                          horizontal: 8.w,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const FaIcon(FontAwesomeIcons.whatsapp, size: 15),
                          SizedBox(width: 5.w),
                          Flexible(
                            child: Text(
                              l10n.support_sendWhatsApp,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.sp.clamp(11.0, 13.5),
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 74.w.clamp(64.0, 90.0),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.sp.clamp(11.0, 13.0),
              fontFamily: FontFamily.interRegular,
              color: KycChatPalette.muted,
            ),
          ),
        ),
        SizedBox(width: 6.w),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5.sp.clamp(11.5, 13.5),
              fontFamily: FontFamily.interSemiBold,
              color: KycChatPalette.darkInk,
            ),
          ),
        ),
      ],
    );
  }
}

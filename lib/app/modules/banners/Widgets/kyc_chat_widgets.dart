import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class KycChatPalette {
  KycChatPalette._();

  static const Color primary = AppColors.primaryDarkblue;
  static const Color headerStart = Color(0xFF3420C9);
  static const Color headerEnd = ToggleThemeData.darkPurple;
  static const Color lavenderBg = Color(0xFFF4F1FA);
  static const Color cardBorder = Color(0xFFE7E2F4);
  static const Color selectedPlanBg = Color(0xFFEFEAFD);
  static const Color darkInk = Color(0xFF121026);
  static const Color muted = Color(0xFF5B5873);
  static const Color successText = Color(0xFF0F7B4A);
  static const Color successBg = Color(0xFFE3F4EB);
  static const Color warningText = Color(0xFF8A5A00);
  static const Color warningBg = Color(0xFFFFF3D6);
  static const Color errorText = Color(0xFFB42318);
  static const Color errorBg = Color(0xFFFFF6F5);
  static const Color errorBorder = Color(0xFFF5C2C0);

  static const LinearGradient headerGradient = LinearGradient(
    colors: [headerStart, headerEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [headerStart, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class KycChatHeader extends StatelessWidget {
  final VoidCallback onBack;
  final String? title;
  final String? subtitle;

  const KycChatHeader({
    super.key,
    required this.onBack,
    this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: KycChatPalette.headerGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 12.w.clamp(10.0, 18.0),
            vertical: 10.h.clamp(8.0, 14.0),
          ),
          child: Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.16),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onBack,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.chevron_left_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Container(
                width: 38.w.clamp(34.0, 42.0),
                height: 38.w.clamp(34.0, 42.0),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  'FG',
                  style: TextStyle(
                    fontSize: 13.sp.clamp(12.0, 15.0),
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
                      title ?? context.l10n.banner_kycHeaderTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.sp.clamp(15.0, 18.0),
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 1.h),
                    Text(
                      subtitle ?? context.l10n.banner_kycHeaderSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp.clamp(10.5, 13.0),
                        fontFamily: FontFamily.interRegular,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KycBotBubble extends StatelessWidget {
  final String text;
  final Widget? child;

  const KycBotBubble({super.key, required this.text, this.child});

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width * 0.78;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(4.r),
              topRight: Radius.circular(14.r),
              bottomLeft: Radius.circular(14.r),
              bottomRight: Radius.circular(14.r),
            ),
            border: Border.all(color: KycChatPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (text.isNotEmpty)
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 13.5.sp.clamp(12.5, 15.0),
                    height: 1.38,
                    fontFamily: FontFamily.interRegular,
                    color: KycChatPalette.darkInk,
                  ),
                ),
              if (child != null) ...[
                if (text.isNotEmpty) SizedBox(height: 10.h),
                child!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class KycErrorBotBubble extends StatelessWidget {
  final String title;
  final String message;

  const KycErrorBotBubble({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width * 0.80;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
          decoration: BoxDecoration(
            color: KycChatPalette.errorBg,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(4.r),
              topRight: Radius.circular(14.r),
              bottomLeft: Radius.circular(14.r),
              bottomRight: Radius.circular(14.r),
            ),
            border: Border.all(color: KycChatPalette.errorBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5.sp.clamp(12.5, 15.0),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: KycChatPalette.errorText,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                message,
                style: TextStyle(
                  fontSize: 12.5.sp.clamp(11.5, 14.0),
                  height: 1.38,
                  fontFamily: FontFamily.interRegular,
                  color: KycChatPalette.errorText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KycUserBubble extends StatelessWidget {
  final String text;
  final VoidCallback? onChangeType;

  const KycUserBubble({super.key, required this.text, this.onChangeType});

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width * 0.75;
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: KycChatPalette.primary,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(14.r),
                  topRight: Radius.circular(4.r),
                  bottomLeft: Radius.circular(14.r),
                  bottomRight: Radius.circular(14.r),
                ),
              ),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13.5.sp.clamp(12.5, 15.0),
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          if (onChangeType != null)
            TextButton(
              onPressed: onChangeType,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 36),
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                context.l10n.banner_changeType,
                style: TextStyle(
                  fontSize: 11.5.sp.clamp(11.0, 13.0),
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: KycChatPalette.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class KycTypingBubble extends StatefulWidget {
  const KycTypingBubble({super.key});

  @override
  State<KycTypingBubble> createState() => _KycTypingBubbleState();
}

class _KycTypingBubbleState extends State<KycTypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(4.r),
            topRight: Radius.circular(14.r),
            bottomLeft: Radius.circular(14.r),
            bottomRight: Radius.circular(14.r),
          ),
          border: Border.all(color: KycChatPalette.cardBorder),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final phase = (_ctrl.value * 3 - i).clamp(0.0, 1.0);
                final alpha = 0.3 + 0.7 * (1 - (phase - 0.5).abs() * 2).clamp(0.0, 1.0);
                return Container(
                  width: 7,
                  height: 7,
                  margin: EdgeInsets.only(right: i == 2 ? 0 : 5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: KycChatPalette.muted.withValues(alpha: alpha),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

class KycSystemChip extends StatelessWidget {
  final String text;
  final bool isWarning;

  const KycSystemChip({
    super.key,
    required this.text,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isWarning ? KycChatPalette.warningBg : KycChatPalette.successBg,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11.5.sp.clamp(11.0, 13.0),
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
            color:
                isWarning ? KycChatPalette.warningText : KycChatPalette.successText,
          ),
        ),
      ),
    );
  }
}

class KycOtpBoxesPreview extends StatelessWidget {
  final String otpText;
  final int length;

  const KycOtpBoxesPreview({
    super.key,
    required this.otpText,
    this.length = 6,
  });

  @override
  Widget build(BuildContext context) {
    final digits = otpText.replaceAll(RegExp(r'\D'), '');
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxW = ((constraints.maxWidth - (length - 1) * 6) / length)
            .clamp(30.0, 40.0);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(length, (i) {
            final hasChar = i < digits.length;
            final isCurrent = i == digits.length;
            return Container(
              width: boxW,
              height: 42.h.clamp(38.0, 46.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: hasChar ? KycChatPalette.lavenderBg : Colors.white,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: (hasChar || isCurrent)
                      ? KycChatPalette.primary
                      : KycChatPalette.cardBorder,
                  width: (hasChar || isCurrent) ? 1.5 : 1,
                ),
              ),
              child: Text(
                hasChar ? digits[i] : '',
                style: TextStyle(
                  fontSize: 16.sp.clamp(14.0, 18.0),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: KycChatPalette.darkInk,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class KycFileCardBubble extends StatelessWidget {
  final String fileName;
  final bool uploading;

  const KycFileCardBubble({
    super.key,
    required this.fileName,
    required this.uploading,
  });

  bool get _isPdf => fileName.toLowerCase().endsWith('.pdf');

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width * 0.78;
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: Container(
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: KycChatPalette.primary,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(14.r),
              topRight: Radius.circular(4.r),
              bottomLeft: Radius.circular(14.r),
              bottomRight: Radius.circular(14.r),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.w.clamp(32.0, 40.0),
                height: 36.w.clamp(32.0, 40.0),
                decoration: BoxDecoration(
                  color: _isPdf ? KycChatPalette.errorBg : Colors.white,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                alignment: Alignment.center,
                child: Text(
                  _isPdf ? 'PDF' : 'IMG',
                  style: TextStyle(
                    fontSize: 10.5.sp.clamp(10.0, 12.0),
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: _isPdf ? KycChatPalette.errorText : KycChatPalette.primary,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5.sp.clamp(11.5, 14.0),
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4.r),
                      child: LinearProgressIndicator(
                        value: uploading ? null : 1.0,
                        minHeight: 4,
                        backgroundColor: Colors.white.withValues(alpha: 0.25),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KycStatusCardBubble extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isPending;
  final String buttonLabel;
  final VoidCallback onButtonTap;

  const KycStatusCardBubble({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isPending,
    required this.buttonLabel,
    required this.onButtonTap,
  });

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width * 0.82;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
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
                    decoration: BoxDecoration(
                      color: isPending
                          ? KycChatPalette.warningBg
                          : KycChatPalette.successText,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isPending ? Icons.hourglass_top_rounded : Icons.check_rounded,
                      size: 15,
                      color: isPending ? KycChatPalette.warningText : Colors.white,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      title,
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
              if (subtitle.isNotEmpty) ...[
                SizedBox(height: 8.h),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5.sp.clamp(11.5, 13.5),
                    height: 1.35,
                    fontFamily: FontFamily.interRegular,
                    color: KycChatPalette.muted,
                  ),
                ),
              ],
              if (isPending) ...[
                SizedBox(height: 8.h),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: KycChatPalette.warningBg,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    context.l10n.banner_reviewPending,
                    style: TextStyle(
                      fontSize: 11.5.sp.clamp(10.5, 12.5),
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: KycChatPalette.warningText,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton(
                  onPressed: onButtonTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: KycChatPalette.primary,
                    side: const BorderSide(
                      color: KycChatPalette.primary,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24.r),
                    ),
                  ),
                  child: Text(
                    buttonLabel,
                    style: TextStyle(
                      fontSize: 13.sp.clamp(12.0, 14.5),
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KycQuickReplyItem {
  final String label;
  final VoidCallback onTap;

  const KycQuickReplyItem({required this.label, required this.onTap});
}

class KycQuickReplyList extends StatelessWidget {
  final List<KycQuickReplyItem> items;
  final bool stacked;

  const KycQuickReplyList({
    super.key,
    required this.items,
    this.stacked = true,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    if (!stacked) {
      return Wrap(
        spacing: 8.w,
        runSpacing: 8.h,
        children: items.map((item) => _pill(item, fullWidth: false)).toList(),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: items
          .map(
            (item) => Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: _pill(item, fullWidth: true),
            ),
          )
          .toList(),
    );
  }

  Widget _pill(KycQuickReplyItem item, {required bool fullWidth}) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: OutlinedButton(
        onPressed: item.onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: KycChatPalette.primary,
          side: const BorderSide(color: KycChatPalette.primary, width: 1.5),
          minimumSize: const Size(44, 42),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
        ),
        child: Text(
          item.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.sp.clamp(12.0, 14.5),
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class KycChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final bool enabled;
  final bool isAttachMode;
  final bool canSend;
  final TextInputType keyboardType;
  final TextCapitalization textCapitalization;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final VoidCallback onSendOrAttach;

  const KycChatComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.enabled,
    required this.isAttachMode,
    required this.canSend,
    required this.keyboardType,
    required this.textCapitalization,
    this.maxLength,
    this.inputFormatters,
    required this.onSendOrAttach,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KycChatPalette.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 10.h),
          child: Row(
            children: [
              Expanded(
                child: isAttachMode
                    ? OutlinedButton.icon(
                        onPressed: enabled ? onSendOrAttach : null,
                        icon: const Icon(Icons.attach_file_rounded, size: 18),
                        label: Text(
                          hintText,
                          style: TextStyle(
                            fontSize: 13.5.sp.clamp(12.5, 14.5),
                            fontFamily: FontFamily.interSemiBold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: KycChatPalette.primary,
                          side: const BorderSide(
                            color: KycChatPalette.cardBorder,
                          ),
                          backgroundColor: KycChatPalette.lavenderBg,
                          minimumSize: const Size(44, 44),
                          alignment: Alignment.centerLeft,
                          padding: EdgeInsets.symmetric(horizontal: 14.w),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24.r),
                          ),
                        ),
                      )
                    : TextField(
                        controller: controller,
                        focusNode: focusNode,
                        enabled: enabled,
                        keyboardType: keyboardType,
                        textCapitalization: textCapitalization,
                        maxLength: maxLength,
                        inputFormatters: inputFormatters,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) {
                          if (enabled && canSend) onSendOrAttach();
                        },
                        style: TextStyle(
                          fontSize: 14.sp.clamp(13.0, 15.5),
                          fontFamily: FontFamily.interMedium,
                          color: KycChatPalette.darkInk,
                        ),
                        decoration: InputDecoration(
                          hintText: hintText,
                          hintStyle: TextStyle(
                            fontSize: 13.5.sp.clamp(12.5, 14.5),
                            fontFamily: FontFamily.interRegular,
                            color: KycChatPalette.muted,
                          ),
                          counterText: '',
                          filled: true,
                          fillColor: enabled
                              ? KycChatPalette.lavenderBg
                              : const Color(0xFFF1EFF7),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 12.h,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.r),
                            borderSide: const BorderSide(
                              color: KycChatPalette.cardBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.r),
                            borderSide: const BorderSide(
                              color: KycChatPalette.cardBorder,
                            ),
                          ),
                          disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.r),
                            borderSide: const BorderSide(
                              color: KycChatPalette.cardBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.r),
                            borderSide: const BorderSide(
                              color: KycChatPalette.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
              ),
              SizedBox(width: 8.w),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: (enabled && canSend)
                      ? KycChatPalette.primaryGradient
                      : null,
                  color: (enabled && canSend)
                      ? null
                      : KycChatPalette.cardBorder,
                ),
                child: IconButton(
                  onPressed: (enabled && canSend) ? onSendOrAttach : null,
                  icon: const Icon(Icons.send_rounded, size: 19),
                  color: (enabled && canSend)
                      ? Colors.white
                      : KycChatPalette.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Screen 1 top card: "FG" avatar + "Pehle verify karo" + bot preview bubble.
class BannerVerifyPromptCard extends StatelessWidget {
  const BannerVerifyPromptCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: KycChatPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40.w.clamp(36.0, 44.0),
                height: 40.w.clamp(36.0, 44.0),
                decoration: const BoxDecoration(
                  gradient: KycChatPalette.primaryGradient,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  'FG',
                  style: TextStyle(
                    fontSize: 13.sp.clamp(12.0, 15.0),
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.banner_verifyFirst,
                      style: TextStyle(
                        fontSize: 15.sp.clamp(14.0, 16.5),
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: KycChatPalette.darkInk,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.l10n.banner_takesAboutOneMin,
                      style: TextStyle(
                        fontSize: 12.sp.clamp(11.0, 13.0),
                        fontFamily: FontFamily.interRegular,
                        color: KycChatPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: KycChatPalette.lavenderBg,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4.r),
                topRight: Radius.circular(12.r),
                bottomLeft: Radius.circular(12.r),
                bottomRight: Radius.circular(12.r),
              ),
              border: Border.all(color: KycChatPalette.cardBorder),
            ),
            child: Text(
              context.l10n.banner_verifyPromptIntro,
              style: TextStyle(
                fontSize: 12.5.sp.clamp(11.5, 13.5),
                height: 1.35,
                fontFamily: FontFamily.interRegular,
                color: KycChatPalette.darkInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

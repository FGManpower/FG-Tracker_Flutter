import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Services/disappearing_messages_service.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// WhatsApp-style bottom sheet for configuring Disappearing Messages
/// (`24 hours`, `7 days`, `90 days`, `Off`) for a specific private or group chat.
class DisappearingMessagesSheet {
  DisappearingMessagesSheet._();

  static const Color _purple = Color(0xFF5045B9);
  static const Color _purpleSoft = Color(0xFFF3F1FC);

  static Future<void> show(
    BuildContext context, {
    required String chatKey,
    String? chatTitle,
  }) async {
    await DisappearingMessagesService.instance.ensureLoaded();
    DisappearingMessagesService.instance.syncFromServer(chatKey);
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 18.h),
            child: Obx(() {
              final activeSecs =
                  DisappearingMessagesService.instance.durationFor(chatKey);
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Center(
                    child: Container(
                      width: 56.w,
                      height: 56.w,
                      decoration: const BoxDecoration(
                        color: _purpleSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.av_timer_rounded,
                        color: _purple,
                        size: 30.sp,
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Center(
                    child: Text(
                      sheetCtx.l10n.chat_disappearingMessages,
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 17.sp.clamp(15.5, 19.0),
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  if ((chatTitle ?? '').trim().isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Center(
                      child: Text(
                        chatTitle!.trim(),
                        style: TextStyle(
                          fontFamily: FontFamily.interMedium,
                          fontSize: 12.sp,
                          color: _purple,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  SizedBox(height: 8.h),
                  Text(
                    sheetCtx.l10n.chat_disappearingMessagesDesc,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 12.5.sp.clamp(11.5, 13.5),
                      color: Colors.grey.shade600,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 18.h),
                  Text(
                    sheetCtx.l10n.chat_messageTimer,
                    style: TextStyle(
                      fontFamily: FontFamily.interSemiBold,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  ...DisappearingMessagesService.options.map((opt) {
                    final selected = opt.seconds == activeSecs;
                    return Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: InkWell(
                        onTap: () async {
                          await DisappearingMessagesService.instance
                              .setDuration(chatKey, opt.seconds);
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                          Utils().fluttertoast(
                            opt.seconds == 0
                                ? appL10n.chat_disappearingOff
                                : appL10n.chat_disappearingSetTo(opt.label),
                          );
                        },
                        borderRadius: BorderRadius.circular(14.r),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 12.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? _purpleSoft
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color:
                                  selected ? _purple : Colors.grey.shade200,
                              width: selected ? 1.4 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontFamily: selected
                                        ? FontFamily.interBold
                                        : FontFamily.interMedium,
                                    fontSize: 14.sp.clamp(13.0, 15.0),
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected ? _purple : Colors.black87,
                                  ),
                                ),
                              ),
                              Container(
                                width: 20.w,
                                height: 20.w,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? _purple
                                        : Colors.grey.shade400,
                                    width: selected ? 5.5 : 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              );
            }),
          ),
        );
      },
    );
  }
}

/// WhatsApp-style inline notice banner shown at the top of a chat when
/// Disappearing Messages is active. Tapping opens [DisappearingMessagesSheet].
class DisappearingMessagesBanner extends StatelessWidget {
  final String chatKey;
  final String? chatTitle;

  const DisappearingMessagesBanner({
    super.key,
    required this.chatKey,
    this.chatTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final secs = DisappearingMessagesService.instance.durationFor(chatKey);
      if (secs <= 0) return const SizedBox.shrink();
      final label = DisappearingMessagesService.labelFor(secs);
      return GestureDetector(
        onTap: () => DisappearingMessagesSheet.show(
          context,
          chatKey: chatKey,
          chatTitle: chatTitle,
        ),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 4.h),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F1FC),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: const Color(0xFF5045B9).withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.av_timer_rounded,
                size: 16.sp,
                color: const Color(0xFF5045B9),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  context.l10n.chat_disappearingBanner(label),
                  style: TextStyle(
                    fontFamily: FontFamily.interMedium,
                    fontSize: 11.5.sp,
                    color: const Color(0xFF3E3496),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

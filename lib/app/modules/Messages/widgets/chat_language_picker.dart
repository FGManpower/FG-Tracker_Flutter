import 'package:fgtracker/app/Data/Services/chat_translation_service.dart';
import 'package:fgtracker/features/language/language_options.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// Bottom-sheet picker for the **chat-only** translation language.
///
/// Completely independent of the global app language (`app_language`).
/// Defaults to English (`'en'`), where left-swipe translates English messages
/// to Hindi; selecting any other language translates left-swiped messages to
/// that language.
class ChatTranslationLanguageSheet extends StatefulWidget {
  final String? chatKey;
  const ChatTranslationLanguageSheet({super.key, this.chatKey});

  static Future<void> show(BuildContext context, {String? chatKey}) {
    ChatTranslationService.instance.loadSelectedLanguage();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChatTranslationLanguageSheet(chatKey: chatKey),
    );
  }

  @override
  State<ChatTranslationLanguageSheet> createState() =>
      _ChatTranslationLanguageSheetState();
}

class _ChatTranslationLanguageSheetState
    extends State<ChatTranslationLanguageSheet> {
  static const Color _purple = Color(0xFF5045B9);
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? kAppLanguages
        : kAppLanguages.where((l) => l.matches(_query)).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 8.h),
                child: Row(
                  children: [
                    Container(
                      width: 38.w,
                      height: 38.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F1FB),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        Icons.translate_rounded,
                        color: _purple,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctx.l10n.chat_translationLanguageTitle,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontFamily: FontFamily.interSemiBold,
                              color: const Color(0xFF1E1A2E),
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            ctx.l10n.chat_translationLanguageSubtitle,
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontFamily: FontFamily.interRegular,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 6.h),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: ctx.l10n.chat_searchLanguageHint,
                    hintStyle: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.grey.shade500,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: Colors.grey.shade500,
                      size: 20.sp,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF5F3FB),
                    contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          ctx.l10n.chat_noLanguageFound,
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      )
                    : Obx(() {
                        final selectedCode = ChatTranslationService
                            .instance
                            .languageForChat(widget.chatKey);
                        return ListView.separated(
                          controller: scrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 8.h,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: Colors.grey.shade100,
                          ),
                          itemBuilder: (_, index) {
                            final lang = filtered[index];
                            final isSelected = lang.code == selectedCode;
                            final isEnglishDefault = lang.code == 'en';
                            return ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              tileColor: isSelected
                                  ? const Color(0xFFF3F1FB)
                                  : Colors.transparent,
                              leading: Container(
                                width: 38.w,
                                height: 38.w,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? _purple
                                      : const Color(0xFFF5F3FB),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Text(
                                  lang.glyph,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected ? Colors.white : _purple,
                                  ),
                                ),
                              ),
                              title: Text(
                                isEnglishDefault
                                    ? ctx.l10n.chat_languageDefaultToHindi(
                                        lang.englishName,
                                      )
                                    : lang.englishName,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: isSelected
                                      ? FontFamily.interSemiBold
                                      : FontFamily.interMedium,
                                  color: const Color(0xFF1E1A2E),
                                ),
                              ),
                              subtitle: Text(
                                lang.nativeName,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              trailing: isSelected
                                  ? Icon(
                                      Icons.check_circle_rounded,
                                      color: _purple,
                                      size: 22.sp,
                                    )
                                  : null,
                              onTap: () async {
                                await ChatTranslationService.instance
                                    .setChatTranslationLanguage(
                                  lang.code,
                                  chatKey: widget.chatKey,
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                            );
                          },
                        );
                      }),
              ),
            ],
          ),
        );
      },
    );
  }
}


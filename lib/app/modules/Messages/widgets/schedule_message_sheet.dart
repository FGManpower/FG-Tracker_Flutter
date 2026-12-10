import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:fgtracker/l10n/l10n.dart';
import '../../../../gen/fonts.gen.dart';
import '../../../Data/Services/scheduled_message_service.dart';
import '../Controller/GroupChatController.dart';
import '../Controller/MessageController.dart';

/// WhatsApp-style bottom sheet triggered on Send button long-press in 1-to-1 chat.
class ScheduleMessageSheet {
  static const Color _purple = Color(0xFF5045B9);

  static Future<DateTime?> showPicker({
    required BuildContext context,
    required String messageText,
    required String receiverName,
  }) {
    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SchedulePickerBody(
        messageText: messageText,
        receiverName: receiverName,
      ),
    );
  }

  static Future<void> showPendingList({
    required BuildContext context,
    String receiverId = '',
    int? groupId,
    required String receiverName,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PendingScheduledSheet(
        receiverId: receiverId,
        groupId: groupId,
        receiverName: receiverName,
      ),
    );
  }

  static String formatScheduleTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(dt.year, dt.month, dt.day);
    final timeStr = DateFormat('hh:mm a').format(dt);
    if (targetDay == today) return appL10n.common_todayAt(timeStr);
    if (targetDay == today.add(const Duration(days: 1))) {
      return appL10n.chat_tomorrowAt(timeStr);
    }
    return '${DateFormat('dd MMM').format(dt)}, $timeStr';
  }
}

class _SchedulePickerBody extends StatefulWidget {
  final String messageText;
  final String receiverName;

  const _SchedulePickerBody({
    required this.messageText,
    required this.receiverName,
  });

  @override
  State<_SchedulePickerBody> createState() => _SchedulePickerBodyState();
}

class _SchedulePickerBodyState extends State<_SchedulePickerBody> {
  late DateTime _wheelMinDate;
  late DateTime _selectedDateTime;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    // Keep a few prior days in the wheel so "Today" sits naturally in the
    // middle with past dates visible above (matching WhatsApp's wheel).
    _wheelMinDate = todayStart.subtract(const Duration(days: 7));
    _selectedDateTime =
        DateTime(now.year, now.month, now.day, now.hour, now.minute)
            .add(const Duration(minutes: 15));
  }

  void _confirm() {
    if (!_selectedDateTime.isAfter(DateTime.now())) {
      setState(() {
        _errorText = context.l10n.chat_chooseFutureTime;
      });
      return;
    }
    Navigator.of(context).pop(_selectedDateTime);
  }

  String _formatCtaTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(dt.year, dt.month, dt.day);
    final day = targetDay == today
        ? context.l10n.common_today
        : DateFormat('EEE MMM d').format(dt);
    final time = DateFormat('h:mm a').format(dt);
    return context.l10n.chat_sendAtTime(day, time);
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
    final pickerH =
        (MediaQuery.sizeOf(context).height * 0.26).clamp(165.0, 220.0);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 18.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 36.h),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 40.w),
                        child: Text(
                          context.l10n.chat_scheduleMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16.5.sp,
                            fontWeight: FontWeight.w700,
                            fontFamily: FontFamily.interSemiBold,
                            color: const Color(0xFF1E202B),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 32.r,
                            height: 32.r,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18.sp,
                              color: const Color(0xFF1E202B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 8.h),
                SizedBox(
                  height: pickerH,
              child: CupertinoTheme(
                data: const CupertinoThemeData(
                  brightness: Brightness.light,
                  textTheme: CupertinoTextThemeData(
                    dateTimePickerTextStyle: TextStyle(
                      color: Color(0xFF1E202B),
                      fontSize: 19,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.dateAndTime,
                  initialDateTime: _selectedDateTime,
                  minimumDate: _wheelMinDate,
                  maximumDate:
                      DateTime.now().add(const Duration(days: 365)),
                  use24hFormat: false,
                  onDateTimeChanged: (dt) {
                    setState(() {
                      _selectedDateTime = dt;
                      _errorText = dt.isAfter(DateTime.now())
                          ? null
                          : context.l10n.chat_chooseFutureTime;
                    });
                  },
                ),
              ),
            ),
            if (_errorText != null) ...[
              SizedBox(height: 4.h),
              Text(
                _errorText!,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                onPressed: _confirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ScheduleMessageSheet._purple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24.r),
                  ),
                ),
                child: Text(
                  _formatCtaTime(_selectedDateTime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

class _PendingScheduledSheet extends StatelessWidget {
  final String receiverId;
  final int? groupId;
  final String receiverName;

  const _PendingScheduledSheet({
    required this.receiverId,
    this.groupId,
    required this.receiverName,
  });

  List<ScheduledMessageItem> _items(ScheduledMessageService service) {
    final list = groupId != null
        ? service.allForGroup(groupId!)
        : service.allForPeer(receiverId);
    list.sort((a, b) {
      if (a.isPending != b.isPending) return a.isPending ? -1 : 1;
      return b.scheduledAt.compareTo(a.scheduledAt);
    });
    return list;
  }

  Future<void> _deleteSentFromOpenChat(
    ScheduledMessageItem item,
    String deleteType,
  ) async {
    try {
      if (groupId != null && Get.isRegistered<GroupMessageController>()) {
        final gc = Get.find<GroupMessageController>();
        final msg = gc.messageData.firstWhereOrNull((m) =>
            m.clientMessageId == item.id ||
            (m.content?.toString().trim() == item.content && m.id != null));
        if (msg?.id != null) {
          await gc.deleteMessage(messageId: msg!.id!, deleteType: deleteType);
        }
      } else if (groupId == null && Get.isRegistered<MessageController>()) {
        final mc = Get.find<MessageController>();
        final msg = mc.messageData.firstWhereOrNull((m) =>
            m.clientMessageId == item.id ||
            (m.content?.toString().trim() == item.content && m.id != null));
        if (msg?.id != null) {
          await mc.deleteMessage(messageId: msg!.id!, deleteType: deleteType);
        }
      }
    } catch (_) {}
  }

  Future<void> _showWhatsAppDeleteSheet(
    BuildContext context,
    ScheduledMessageService service,
    ScheduledMessageItem item,
  ) async {
    final destructiveStyle = TextStyle(
      fontSize: 15.5.sp,
      fontWeight: FontWeight.w600,
      color: Colors.redAccent,
    );

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetCtx) => CupertinoTheme(
        data: const CupertinoThemeData(brightness: Brightness.light),
        child: CupertinoActionSheet(
          title: Text(
            item.isPending
                ? sheetCtx.l10n.chat_deleteScheduledMessageTitle
                : sheetCtx.l10n.chat_deleteMessageTitle,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          message: Text(
            item.content,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5.sp,
              color: const Color(0xFF1E202B),
            ),
          ),
          actions: [
            if (item.isPending)
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () async {
                  Navigator.of(sheetCtx).pop();
                  await service.cancelMessage(item.id);
                  if (context.mounted && _items(service).isEmpty) {
                    Navigator.of(context).pop();
                  }
                },
                child: Text(sheetCtx.l10n.common_delete, style: destructiveStyle),
              )
            else ...[
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () async {
                  Navigator.of(sheetCtx).pop();
                  await _deleteSentFromOpenChat(item, 'for_everyone');
                  await service.cancelMessage(item.id);
                  if (context.mounted && _items(service).isEmpty) {
                    Navigator.of(context).pop();
                  }
                },
                child: Text(
                  sheetCtx.l10n.chat_deleteForEveryone,
                  style: destructiveStyle,
                ),
              ),
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                onPressed: () async {
                  Navigator.of(sheetCtx).pop();
                  await _deleteSentFromOpenChat(item, 'for_me');
                  await service.cancelMessage(item.id);
                  if (context.mounted && _items(service).isEmpty) {
                    Navigator.of(context).pop();
                  }
                },
                child: Text(
                  sheetCtx.l10n.chat_deleteForMe,
                  style: destructiveStyle,
                ),
              ),
            ],
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(sheetCtx).pop(),
            child: Text(
              sheetCtx.l10n.common_cancel,
              style: TextStyle(
                fontSize: 15.5.sp,
                fontWeight: FontWeight.w600,
                color: ScheduleMessageSheet._purple,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = ScheduledMessageService.instance;
    final sheetHeight =
        (MediaQuery.sizeOf(context).height * 0.85).clamp(360.0, 760.0);

    return SafeArea(
      child: Container(
        height: sheetHeight,
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7FC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: Obx(() {
          final list = _items(service);
          final pending = list.where((e) => e.isPending).toList();
          final sent = list.where((e) => !e.isPending).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: 40.h),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 40.w),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.l10n.chat_scheduledMessages,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17.sp,
                              fontWeight: FontWeight.w700,
                              fontFamily: FontFamily.interSemiBold,
                              color: const Color(0xFF1E202B),
                            ),
                          ),
                          if (receiverName.trim().isNotEmpty)
                            Text(
                              receiverName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: Colors.grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 32.r,
                          height: 32.r,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18.sp,
                            color: const Color(0xFF1E202B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10.h),
              const Divider(height: 1),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text(
                          context.l10n
                              .chat_noScheduledMessagesFor(receiverName),
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        children: [
                          if (pending.isNotEmpty) ...[
                            _sectionHeader(
                              context.l10n.chat_scheduledHeader(pending.length),
                            ),
                            SizedBox(height: 8.h),
                            for (final item in pending)
                              _buildBubbleCard(context, service, item),
                          ],
                          if (sent.isNotEmpty) ...[
                            if (pending.isNotEmpty) SizedBox(height: 14.h),
                            _sectionHeader(
                              context.l10n.chat_sentHeader(sent.length),
                            ),
                            SizedBox(height: 8.h),
                            for (final item in sent)
                              _buildBubbleCard(context, service, item),
                          ],
                        ],
                      ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.only(left: 4.w),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildBubbleCard(
    BuildContext context,
    ScheduledMessageService service,
    ScheduledMessageItem item,
  ) {
    final leftIndent =
        (MediaQuery.sizeOf(context).width * 0.06).clamp(14.0, 32.0);
    return GestureDetector(
      onLongPress: () => _showWhatsAppDeleteSheet(context, service, item),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 12.h, left: leftIndent),
          padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 10.h),
          decoration: BoxDecoration(
            color: item.isPending ? const Color(0xFFEDEBFB) : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16.r),
              topRight: Radius.circular(16.r),
              bottomLeft: Radius.circular(16.r),
              bottomRight: Radius.circular(4.r),
            ),
            border: Border.all(
              color: item.isPending
                  ? ScheduleMessageSheet._purple.withValues(alpha: 0.22)
                  : Colors.grey.shade200,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.content,
                style: TextStyle(
                  fontSize: 15.sp,
                  height: 1.38,
                  color: const Color(0xFF1E202B),
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Icon(
                    item.isPending
                        ? Icons.access_time_rounded
                        : Icons.done_all_rounded,
                    size: 14.sp,
                    color: item.isPending
                        ? ScheduleMessageSheet._purple
                        : const Color(0xFF34B7F1),
                  ),
                  SizedBox(width: 5.w),
                  Expanded(
                    child: Text(
                      item.isPending
                          ? ScheduleMessageSheet.formatScheduleTime(
                              item.scheduledAt)
                          : context.l10n.chat_sentAtTime(
                              ScheduleMessageSheet.formatScheduleTime(
                                item.sentAt ?? item.scheduledAt,
                              ),
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: item.isPending
                            ? ScheduleMessageSheet._purple
                            : Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (item.isPending)
                    GestureDetector(
                      onTap: () => service.sendNow(item.id),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 4.h),
                        child: Text(
                          context.l10n.chat_sendNow,
                          style: TextStyle(
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w700,
                            color: ScheduleMessageSheet._purple,
                          ),
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: () =>
                        _showWhatsAppDeleteSheet(context, service, item),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: 6.w, vertical: 4.h),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                            size: 17.sp,
                          ),
                          SizedBox(width: 3.w),
                          Text(
                            context.l10n.common_delete,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.redAccent,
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
}

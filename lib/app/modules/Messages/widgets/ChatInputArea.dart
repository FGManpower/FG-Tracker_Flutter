import 'package:fgtracker/l10n/l10n.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:fgtracker/app/Core/constant/BottomSheet/ChatBottomSheet.dart';
import 'package:fgtracker/app/Core/util/file_helper.dart';
import 'package:fgtracker/app/Data/Services/file_services.dart';
import 'package:fgtracker/app/Model/LocationDataRes.dart';
import 'package:fgtracker/app/modules/Messages/Controller/GroupChatController.dart';
import 'package:fgtracker/app/modules/Messages/Controller/VoiceRecordController.dart';
import 'package:fgtracker/app/modules/Messages/widgets/mentionList_item.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:waveform_flutter/waveform_flutter.dart';
import '../../../Model/GetMessage.dart';
import '../Controller/MessageController.dart';
import 'message_Widgets.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/features/voice_input/voice_input_controller.dart';
import 'package:fgtracker/features/voice_input/voice_input_sheet.dart';
import 'package:fgtracker/app/modules/Messages/Controller/chat_screen_logic.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/modules/scan_text/services/scan_text_service.dart';
import 'package:fgtracker/app/Data/Services/scheduled_message_service.dart';
import 'package:fgtracker/app/modules/Messages/Views/whatsapp_media_picker_screen.dart';
import 'package:fgtracker/app/modules/Messages/Views/whatsapp_media_preview_screen.dart';
import 'package:fgtracker/app/modules/Messages/widgets/schedule_message_sheet.dart';

class ChatInputArea extends StatefulWidget {
  final RxString messageText;
  final RxList<File> imagePath;
  final RxList<String> videoPaths;
  final RxString documentPath;
  final RxBool isSending;
  final TextEditingController textController;
  final VoidCallback onSend;
  void Function(String)? onVoiceSend;
  final VoidCallback onContactSelected;
  final Function(List<File> path) onImageSelected;
  final Function(List<String> paths) onVideosSelected;
  final Function(String path) onDocumentSelected;
  final RxList<Uint8List?> videoThumbnails;
  final RxList<String> videoDurations;
  final RxBool isUploadingVideo;
  final RxDouble uploadProgress;
  final VoidCallback onLocationSelected;
  final MessageController? messageController;
  final GroupMessageController? groupMessageController;
  RxList<LocationData>? groupMembers;
  final RxSet<int> uploadingVideoIndexes;
  final RxMap<int, double> videoUploadProgress;

  ChatInputArea({
    super.key,
    required this.messageText,
    required this.imagePath,
    required this.videoPaths,
    required this.uploadingVideoIndexes,
    required this.videoUploadProgress,
    required this.isSending,
    required this.textController,
    required this.onSend,
    required this.onImageSelected,
    required this.onVideosSelected,
    required this.onVoiceSend,
    required this.videoDurations,
    required this.videoThumbnails,
    required this.onDocumentSelected,
    required this.documentPath,
    required this.isUploadingVideo,
    required this.uploadProgress,
    this.groupMembers,
    required this.onContactSelected,
    required this.onLocationSelected,
    this.groupMessageController,
    this.messageController,
  });

  @override
  State<ChatInputArea> createState() => _ChatInputAreaState();
}

class _ChatInputAreaState extends State<ChatInputArea> {
  final voiceController = Get.put(VoiceRecordController());
  final voiceInputController = Get.put(VoiceInputController());
  MessageData? _lastEditingMessage;
  late final FocusNode focusNode;

  static const Color _purple = Color(0xFF5045B9);
  static const Color _inputBg = Color(0xFFF5F3FB);

  @override
  void initState() {
    super.initState();
    focusNode = FocusNode();

    focusNode.addListener(() {
      if (focusNode.hasFocus) {
        widget.messageController?.showEmoji.value = false;
        widget.groupMessageController?.showEmoji.value = false;
        if (voiceInputController.isInlinePanelActive) {
          voiceInputController.closeInlinePanel();
        }
      } else {
        widget.messageController?.onInputFocusLost();
        widget.groupMessageController?.onInputFocusLost();
      }
    });
  }

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
  }

  String get _safeInputText {
    try {
      return widget.textController.text;
    } catch (_) {
      return widget.messageText.value;
    }
  }

  /// Sends a recorded voice note together with what else is pending, in one
  /// action. The voice sheet says "Your voice will be sent with the file as
  /// audio", but the file used to be left behind (or sent on a second tap).
  /// The file (with its caption) goes first, then the voice note.
  void _sendVoiceWithPending(String path, {bool includeText = false}) {
    final hasAttachment = widget.imagePath.isNotEmpty ||
        widget.videoPaths.isNotEmpty ||
        widget.documentPath.value.isNotEmpty;
    final hasText = _safeInputText.trim().isNotEmpty;
    if (hasAttachment || (includeText && hasText)) {
      widget.onSend();
    }
    if (path.isNotEmpty) widget.onVoiceSend?.call(path);
  }

  /// No attachments / camera while the mic is recording or dictating: the
  /// camera also needs the mic (iOS audio session conflict) and the two
  /// were then sent as unrelated messages.
  bool _blockWhileVoiceBusy() {
    if (!voiceInputController.isBusyListeningOrRecording) return false;
    Utils().fluttertoast(appL10n.chat_finishVoiceRecordingFirst);
    return true;
  }

  void _toggleEmoji() {
    final isShowingEmoji = widget.messageController?.showEmoji.value ??
        widget.groupMessageController?.showEmoji.value ??
        false;

    if (isShowingEmoji) {
      widget.messageController?.showEmoji.value = false;
      widget.groupMessageController?.showEmoji.value = false;
      focusNode.requestFocus();
    } else {
      focusNode.unfocus();
      // Also close the keyboard of whichever OTHER field has focus (e.g. the
      // search field in the app bar): unfocusing only the message box left
      // the search keyboard open under the emoji panel.
      FocusManager.instance.primaryFocus?.unfocus();

      Future.delayed(const Duration(milliseconds: 100), () {
        if (!mounted) return;
        widget.messageController?.showEmoji.value = true;
        widget.groupMessageController?.showEmoji.value = true;
      });
    }
  }

  Future<void> _openMediaPreviewAndSend(
    List<WhatsAppMediaPreviewItem> items,
  ) async {
    if (items.isEmpty || !mounted) return;
    final recipientName =
        widget.messageController?.memberData.name?.toString() ??
            widget.groupMessageController?.groupName.value;
    final result = await Navigator.of(context).push<WhatsAppMediaPreviewResult>(
      MaterialPageRoute(
        builder: (_) => WhatsAppMediaPreviewScreen(
          initialItems: items,
          recipientName: recipientName,
          initialCaption: widget.textController.text.trim(),
        ),
      ),
    );
    if (result == null || !mounted) return;

    widget.textController.clear();
    widget.messageText.value = '';

    if (widget.messageController != null) {
      widget.messageController!.sendMediaFromPreview(
        images: result.images,
        videos: result.videos,
        videoThumbnails: result.videoThumbnails,
        videoDurations: result.videoDurations,
        caption: result.caption,
      );
    } else if (widget.groupMessageController != null) {
      widget.groupMessageController!.sendMediaFromPreview(
        images: result.images,
        videos: result.videos,
        videoThumbnails: result.videoThumbnails,
        videoDurations: result.videoDurations,
        caption: result.caption,
      );
    } else {
      if (result.images.isNotEmpty) widget.onImageSelected(result.images);
      if (result.videos.isNotEmpty) widget.onVideosSelected(result.videos);
      if (result.caption.isNotEmpty) {
        widget.textController.text = result.caption;
      }
      widget.onSend();
    }
  }

  /// Last real keyboard height (logical px). Read from the View because the
  /// Scaffold removes the keyboard inset from this widget's MediaQuery.
  double? _lastKeyboardHeight;

  double _emojiHeight(BuildContext context) =>
      ChatScreenRules.emojiPanelHeight(
        screenHeight: MediaQuery.sizeOf(context).height,
        lastKeyboardHeight: _lastKeyboardHeight,
        fallback: 300.h,
      );

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final keyboard = view.viewInsets.bottom / view.devicePixelRatio;
    if (keyboard > 120) _lastKeyboardHeight = keyboard;

    return SafeArea(
      top: false,
      child: Obx(() {
        final isMessageNotEmpty = widget.messageText.value.trim().isNotEmpty ||
            _safeInputText.trim().isNotEmpty;
        final editingMessage = widget.messageController?.editingMessage.value ??
            widget.groupMessageController?.editingMessage.value;

        final isEditing = editingMessage != null;
        if (editingMessage != null &&
            _lastEditingMessage?.id != editingMessage.id) {
          _lastEditingMessage = editingMessage;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;

            final isAttachment =
                ChatScreenRules.isAttachment(editingMessage.messageType, editingMessage);
            final String text = isAttachment
                ? (editingMessage.caption?.toString() ?? "")
                : (editingMessage.content?.toString() ?? "");

            widget.textController.text = text;

            widget.textController.selection = TextSelection.fromPosition(
              TextPosition(
                offset: text.length,
              ),
            );

            widget.messageText.value = text;

            focusNode.requestFocus();
          });
        }
        final isImageSelected = widget.imagePath.value.isNotEmpty;
        final isVideoSelected = widget.videoPaths.value.isNotEmpty;
        final isDocumentSelected = widget.documentPath.value.isNotEmpty;
        final hasAttachment =
            isImageSelected || isVideoSelected || isDocumentSelected;
        final isReplying = widget.messageController?.replyMessage.value != null;
        final currentVoiceContextType = hasAttachment
            ? VoiceContextType.caption
            : (isReplying ? VoiceContextType.reply : VoiceContextType.normal);

        final hasRecordedAudio =
            voiceInputController.recordedAudioPath.value.isNotEmpty;
        final shouldShowSend = isEditing ||
            isMessageNotEmpty ||
            isImageSelected ||
            isVideoSelected ||
            isDocumentSelected ||
            hasRecordedAudio;

        final showSideBySideMic =
            hasAttachment && !isMessageNotEmpty && !hasRecordedAudio;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      offset: const Offset(0, -2),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isEditing)
                      _buildEditingBanner(editingMessage, context),
                    if (widget.messageController != null ||
                        widget.groupMessageController != null)
                      _buildScheduledBanner(context),
                    if (isImageSelected || isVideoSelected)
                      _buildMediaSelectionHeader(),
                    if (isImageSelected)
                      SizedBox(
                        height: 110.h,
                        child: _buildLargeImagePreview(),
                      ),
                    if (isVideoSelected)
                      SizedBox(
                        height: 110.h,
                        child: _buildLargeVideoPreview(),
                      ),
                    if (isDocumentSelected) _buildLargeDocumentPreview(),
                    if (voiceController.isRecording.value)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: _inputBg,
                          borderRadius: BorderRadius.circular(28.r),
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                voiceController.deleteRecording();
                              },
                              child: CircleAvatar(
                                radius: 18.r,
                                backgroundColor: Colors.red.shade50,
                                child: Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 20.sp,
                                ),
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8.w,
                                  height: 8.w,
                                  decoration: const BoxDecoration(
                                    color: Colors.redAccent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Obx(() {
                                  final sec = voiceController.duration.value;
                                  final m = (sec ~/ 60).toString().padLeft(2, '0');
                                  final s = (sec % 60).toString().padLeft(2, '0');
                                  return Text(
                                    "$m:$s",
                                    style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w600,
                                      color: _purple,
                                    ),
                                  );
                                }),
                              ],
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: SizedBox(
                                height: 28.h,
                                child: AnimatedWaveList(
                                  stream: voiceController.amplitudeStream,
                                  barBuilder: (animation, amplitude) =>
                                      WaveFormBar(
                                    animation: animation,
                                    amplitude: amplitude,
                                    color: _purple,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Obx(() => GestureDetector(
                              onTap: () {
                                if (voiceController.isPaused.value) {
                                  voiceController.resumeRecording();
                                } else {
                                  voiceController.pauseRecording();
                                }
                              },
                              child: CircleAvatar(
                                radius: 18.r,
                                backgroundColor: Colors.amber.shade100,
                                child: Icon(
                                  voiceController.isPaused.value
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                  color: Colors.amber.shade900,
                                  size: 20.sp,
                                ),
                              ),
                            )),
                            SizedBox(width: 8.w),
                            GestureDetector(
                              onTap: () async {
                                final path =
                                    await voiceController.stopRecording();
                                if (path != null) {
                                  widget.onVoiceSend!(path);
                                }
                              },
                              child: CircleAvatar(
                                radius: 20.r,
                                backgroundColor: _purple,
                                child: Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                  size: 18.sp,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.groupMessageController != null &&
                                  widget.groupMessageController!.showMentionList
                                      .value &&
                                  widget.groupMessageController!.filteredMembers
                                      .isNotEmpty)
                                MentionlistItem(
                                  filteredMembers: widget
                                      .groupMessageController!.filteredMembers,
                                  onTap: (member) {
                                    widget.groupMessageController!
                                        .insertMention(
                                      member: member,
                                      textController: widget.textController,
                                    );
                                  },
                                ),
                              TextField(
                                controller: widget.textController,
                                focusNode: focusNode,
                                onChanged: (val) {
                                  widget.messageText.value = val;
                                  widget.messageController?.onInputTextChanged(val);
                                  widget.groupMessageController?.onInputTextChanged(val);
                                  if (widget.groupMembers?.isNotEmpty == true) {
                                    widget.groupMessageController
                                        ?.onTextChanged(
                                      textController: widget.textController,
                                    );
                                  }
                                },
                                onTap: () {
                                  if (voiceInputController
                                      .isInlinePanelActive) {
                                    voiceInputController.closeInlinePanel();
                                  }
                                },
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontFamily: FontFamily.interMedium,
                                  fontSize: 15.sp,
                                ),
                                maxLines: 5,
                                minLines: 1,
                                decoration: InputDecoration(
                                  hintText: hasAttachment
                                      ? context.l10n.chat_addCaptionHint
                                      : (isReplying
                                          ? context.l10n.chat_replyHint
                                          : context.l10n.chat_typeMessageHint),
                                  hintStyle: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  prefixIcon: GestureDetector(
                                    onTap: _toggleEmoji,
                                    child: Padding(
                                      padding: EdgeInsets.only(left: 4.w),
                                      child: Icon(
                                        Icons.sentiment_satisfied_alt_rounded,
                                        color: const Color(0xFF5045B9),
                                        size: 24.sp,
                                      ),
                                    ),
                                  ),
                                  suffixIcon: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          if (_blockWhileVoiceBusy()) return;
                                          focusNode.unfocus();
                                          final isGroupAdmin = widget
                                                  .groupMessageController
                                                  ?.isCreator
                                                  .value ==
                                              true;
                                          ChatBottomSheet.showFileOptions(
                                            context,
                                            showAttendance: isGroupAdmin,
                                            onGallery: () async {
                                              final navContext = this.context;
                                              Navigator.pop(context);
                                              if (!navContext.mounted) return;
                                              final List<XFile> mediaFiles =
                                                  await WhatsAppMediaPickerScreen
                                                      .pick(navContext);
                                              if (mediaFiles.isEmpty) return;
                                              final items =
                                                  WhatsAppMediaPreviewScreen
                                                      .itemsFromXFiles(
                                                          mediaFiles);
                                              await _openMediaPreviewAndSend(
                                                  items);
                                            },
                                            onDocument: () async {
                                              Navigator.pop(context);
                                              final file = await FileServices()
                                                  .pickDocument();
                                              if (file != null) {
                                                widget.onDocumentSelected(
                                                    file.path ?? "");
                                              }
                                            },
                                            onCamera: () {
                                              Navigator.pop(context);
                                              WidgetsBinding.instance
                                                  .addPostFrameCallback(
                                                      (_) async {
                                                final result =
                                                    await Get.toNamed(
                                                        Routes.cameraScreen);
                                                if (result != null &&
                                                    result is String &&
                                                    result.isNotEmpty) {
                                                  await _openMediaPreviewAndSend(
                                                    [
                                                      WhatsAppMediaPreviewItem(
                                                        path: result,
                                                        isVideo:
                                                            isVideoFilePath(
                                                                result),
                                                      ),
                                                    ],
                                                  );
                                                }
                                              });
                                            },
                                            onLocation: () async {
                                              Navigator.pop(context);
                                              widget.onLocationSelected();
                                            },
                                            onContact: () async {
                                              Navigator.pop(context);
                                              widget.onContactSelected();
                                            },
                                            onScanText: () async {
                                              final scannedText =
                                                  await ScanTextService.instance
                                                      .startChatScanFlow(
                                                context,
                                              );
                                              if (scannedText != null &&
                                                  scannedText.trim().isNotEmpty) {
                                                final textToSend =
                                                    scannedText.trim();
                                                widget.textController.text =
                                                    textToSend;
                                                widget.textController.selection =
                                                    TextSelection.fromPosition(
                                                  TextPosition(
                                                      offset: textToSend.length),
                                                );
                                                widget.messageText.value =
                                                    textToSend;
                                                widget.messageController
                                                    ?.onInputTextChanged(
                                                        textToSend);
                                                widget.groupMessageController
                                                    ?.onInputTextChanged(
                                                        textToSend);
                                                if (widget.groupMembers
                                                        ?.isNotEmpty ==
                                                    true) {
                                                  widget.groupMessageController
                                                      ?.onTextChanged(
                                                    textController:
                                                        widget.textController,
                                                  );
                                                }
                                                // Automatically send as message in chat
                                                widget.onSend();
                                              }
                                            },
                                            onAttendance: isGroupAdmin
                                                ? () {
                                                    // The attach menu already closed itself;
                                                    // popping again would close the chat screen.
                                                    final groupController =
                                                        widget.groupMessageController!;
                                                    ChatBottomSheet
                                                        .showCreateAttendance(
                                                      context,
                                                      groupId:
                                                          groupController.groupId,
                                                      groupMembers:
                                                          widget.groupMembers,
                                                      onCreated: groupController
                                                          .addCreatedAttendanceMessage,
                                                    );
                                                  }
                                                : null,
                                          );
                                        },
                                        child: Padding(
                                          padding: EdgeInsets.only(right: 6.w),
                                          child: Icon(
                                            Icons.attach_file_rounded,
                                            color: const Color(0xFF5045B9),
                                            size: 24.sp,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  fillColor: _inputBg,
                                  filled: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16.w,
                                    vertical: 12.h,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(30.r),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        if (showSideBySideMic &&
                            !voiceController.isRecording.value)
                          Padding(
                            padding: EdgeInsets.only(bottom: 2.h, right: 8.w),
                            child: GestureDetector(
                              onTap: () {
                                focusNode.unfocus();
                                VoiceInputSheet.show(
                                  context: context,
                                  textController: widget.textController,
                                  focusNode: focusNode,
                                  messageText: widget.messageText,
                                  onSend: widget.onSend,
                                  onVoiceSend: _sendVoiceWithPending,
                                  type: currentVoiceContextType,
                                );
                              },
                              child: CircleAvatar(
                                radius: 24.r,
                                backgroundColor: AppColors.primaryDarkblue,
                                child: Icon(
                                  Icons.mic_none_rounded,
                                  color: Colors.white,
                                  size: 24.sp,
                                ),
                              ),
                            ),
                          ),
                        if (!voiceController.isRecording.value)
                          Padding(
                            padding: EdgeInsets.only(bottom: 2.h),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(scale: animation, child: child),
                              child: shouldShowSend
                                  ? GestureDetector(
                                      key: const ValueKey("chat_send_button"),
                                      onLongPress: ((widget.messageController !=
                                                      null ||
                                                  widget.groupMessageController !=
                                                      null) &&
                                              !isEditing &&
                                              !hasRecordedAudio &&
                                              !widget.isSending.value &&
                                              !voiceInputController
                                                  .isBusyListeningOrRecording)
                                          ? () => _onScheduleLongPress(context)
                                          : null,
                                      onTap: (widget.isSending.value ||
                                              voiceInputController
                                                  .isBusyListeningOrRecording)
                                          ? null
                                          : () {
                                              if (hasRecordedAudio &&
                                                  widget.onVoiceSend != null) {
                                                final audioPath =
                                                    voiceInputController
                                                        .consumeRecordedAudio();
                                                // One tap sends everything shown:
                                                // it used to send only the voice
                                                // note and leave the file/text.
                                                _sendVoiceWithPending(
                                                  audioPath,
                                                  includeText: true,
                                                );
                                                return;
                                              }
                                              if (voiceInputController
                                                  .isInlinePanelActive) {
                                                voiceInputController
                                                    .closeInlinePanel();
                                              }
                                              if (isEditing) {
                                                final newText =
                                                    _safeInputText.trim();
                                                if (newText.isEmpty) return;
                                                if (widget.messageController !=
                                                    null) {
                                                  widget.messageController!
                                                      .updateEditedMessage(
                                                    newText: newText,
                                                  );
                                                } else if (widget
                                                        .groupMessageController !=
                                                    null) {
                                                  widget.groupMessageController!
                                                      .updateEditedMessage(
                                                    newText: newText,
                                                  );
                                                }
                                                widget.textController.clear();
                                                widget.messageText.value = "";
                                                _lastEditingMessage = null;
                                              } else {
                                                widget.onSend();
                                              }
                                            },
                                      child: CircleAvatar(
                                        radius: 24.r,
                                        backgroundColor: voiceInputController
                                                .isBusyListeningOrRecording
                                            ? AppColors.authIconBar
                                            : AppColors.primaryDarkblue,
                                        child: Icon(
                                          isEditing
                                              ? Icons.check
                                              : Icons.send_rounded,
                                          color: Colors.white,
                                          size: 20.sp,
                                        ),
                                      ),
                                    )
                                  : GestureDetector(
                                      key: const ValueKey("chat_mic_button"),
                                      onTap: () {
                                        focusNode.unfocus();
                                        VoiceInputSheet.show(
                                          context: context,
                                          textController: widget.textController,
                                          focusNode: focusNode,
                                          messageText: widget.messageText,
                                          onSend: widget.onSend,
                                          onVoiceSend: _sendVoiceWithPending,
                                          type: currentVoiceContextType,
                                        );
                                      },
                                      child: CircleAvatar(
                                        radius: 24.r,
                                        backgroundColor:
                                            AppColors.primaryDarkblue,
                                        child: Icon(
                                          Icons.mic_none_rounded,
                                          color: Colors.white,
                                          size: 24.sp,
                                        ),
                                      ),
                                    ),
                            ),
                          )
                        else
                          const SizedBox(),
                      ],
                    ),
                    if (voiceInputController.isInlinePanelActive)
                      VoiceInputInlinePanel(
                        controller: voiceInputController,
                        textController: widget.textController,
                        focusNode: focusNode,
                        onSend: widget.onSend,
                        onVoiceSend: _sendVoiceWithPending,
                      )
                    else if (!voiceController.isRecording.value &&
                        (widget.messageController?.showEmoji.value ??
                            widget.groupMessageController?.showEmoji.value ??
                            false))
                      Container(
                        color: Colors.white,
                        height: _emojiHeight(context),
                        child: EmojiPicker(
                          textEditingController: widget.textController,
                          onEmojiSelected: (category, emoji) {
                            widget.messageText.value =
                                widget.textController.text;
                          },
                          config: Config(
                            height: _emojiHeight(context),
                            checkPlatformCompatibility: true,
                            emojiViewConfig: EmojiViewConfig(
                              columns: 8,
                              backgroundColor: Colors.white,
                              emojiSizeMax: 10 *
                                  (ui.PlatformDispatcher.instance.views.first
                                      .devicePixelRatio),
                            ),
                            categoryViewConfig: const CategoryViewConfig(
                                backgroundColor: Colors.white),
                            bottomActionBarConfig: const BottomActionBarConfig(
                                backgroundColor: Colors.white,
                                showSearchViewButton: false,
                                enabled: false),
                            searchViewConfig: const SearchViewConfig(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildMediaSelectionHeader() {
    final imgCount = widget.imagePath.length;
    final vidCount = widget.videoPaths.length;
    final parts = <String>[
      if (imgCount > 0) '$imgCount ${imgCount == 1 ? 'photo' : 'photos'}',
      if (vidCount > 0) '$vidCount ${vidCount == 1 ? 'video' : 'videos'}',
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(10.w, 6.h, 10.w, 0),
      child: Row(
        children: [
          Icon(
            Icons.perm_media_outlined,
            size: 15.sp,
            color: _purple,
          ),
          SizedBox(width: 6.w),
          Expanded(
            child: Text(
              '${parts.join(', ')} ready to send',
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: _purple,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: () {
              widget.imagePath.clear();
              widget.videoPaths.clear();
              widget.videoThumbnails.clear();
              widget.videoDurations.clear();
            },
            borderRadius: BorderRadius.circular(10.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
              child: Text(
                'Clear',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.red.shade600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLargeImagePreview() {
    return Obx(() {
      final totalImages = widget.imagePath.length;
      if (totalImages == 0) return const SizedBox();

      final displayCount = totalImages > 3 ? 3 : totalImages;
      final remainingCount = totalImages - 3;

      return Padding(
        padding: EdgeInsets.all(8.w),
        child: Row(
          children: List.generate(displayCount, (index) {
            final isLast = index == 2 && remainingCount > 0;
            return Expanded(
              child: Padding(
                padding:
                    EdgeInsets.only(right: index < displayCount - 1 ? 8.w : 0),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.r),
                        child: ImageViewerWidget(
                          imageProvider: FileImage(widget.imagePath[index]),
                          width: double.infinity,
                          height: double.infinity,
                          borderRadius: 12,
                        ),
                      ),
                      if (widget.isSending.value)
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.4),
                              child: Center(
                                child: SizedBox(
                                  width: 35.w,
                                  height: 35.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (isLast)
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.55),
                              alignment: Alignment.center,
                              child: Text(
                                "+$remainingCount",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (!widget.isSending.value)
                        Positioned(
                          top: 4.h,
                          right: 4.w,
                          child: InkWell(
                            onTap: () {
                              if (isLast && remainingCount > 0) {
                                widget.imagePath
                                    .removeRange(2, widget.imagePath.length);
                              } else {
                                widget.imagePath.removeAt(index);
                              }
                            },
                            child: CircleAvatar(
                              radius: 12.r,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.close,
                                size: 14.sp,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      );
    });
  }

  Widget _buildLargeVideoPreview() {
    return Obx(() {
      final totalVideos = widget.videoPaths.length;
      if (totalVideos == 0) return const SizedBox();

      final displayCount = totalVideos > 3 ? 3 : totalVideos;
      final remainingCount = totalVideos - 3;

      return Padding(
        padding: EdgeInsets.all(8.w),
        child: Row(
          children: List.generate(displayCount, (index) {
            final isLast = index == 2 && remainingCount > 0;

            return Expanded(
              child: Padding(
                padding:
                    EdgeInsets.only(right: index < displayCount - 1 ? 8.w : 0),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.r),
                        child: Container(
                          color: Colors.black87,
                          child: Obx(() {
                            final thumb = index < widget.videoThumbnails.length
                                ? widget.videoThumbnails[index]
                                : null;
                            if (thumb != null) {
                              return Image.memory(
                                thumb,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              );
                            }
                            return const SizedBox();
                          }),
                        ),
                      ),
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.play_circle_fill,
                              color: Colors.white.withValues(alpha: 0.85),
                              size: 34.sp,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 6.w,
                        bottom: 6.h,
                        child: Obx(() {
                          final duration = index < widget.videoDurations.length
                              ? widget.videoDurations[index]
                              : '';
                          if (duration.isEmpty) return const SizedBox();
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              duration,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }),
                      ),
                      Obx(() {
                        final isUploading =
                            widget.uploadingVideoIndexes.contains(index);
                        if (!isUploading) return const SizedBox();

                        final progress =
                            widget.videoUploadProgress[index] ?? 0.0;

                        return Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.55),
                              child: Center(
                                child: SizedBox(
                                  width: 45.w,
                                  height: 45.w,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      CircularProgressIndicator(
                                        value: progress > 0 ? progress : null,
                                        strokeWidth: 3,
                                        backgroundColor: Colors.white24,
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                      if (progress > 0)
                                        Text(
                                          "${(progress * 100).toInt()}%",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (isLast)
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.55),
                              alignment: Alignment.center,
                              child: Text(
                                "+$remainingCount",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Obx(() {
                        final isUploading =
                            widget.uploadingVideoIndexes.contains(index);
                        if (isUploading) return const SizedBox();

                        return Positioned(
                          top: 4.h,
                          right: 4.w,
                          child: InkWell(
                            onTap: () {
                              if (isLast && remainingCount > 0) {
                                widget.videoPaths
                                    .removeRange(2, widget.videoPaths.length);
                                if (widget.videoThumbnails.length > 2) {
                                  widget.videoThumbnails.removeRange(
                                      2, widget.videoThumbnails.length);
                                }
                                if (widget.videoDurations.length > 2) {
                                  widget.videoDurations.removeRange(
                                      2, widget.videoDurations.length);
                                }
                              } else {
                                widget.videoPaths.removeAt(index);
                                if (index < widget.videoThumbnails.length) {
                                  widget.videoThumbnails.removeAt(index);
                                }
                                if (index < widget.videoDurations.length) {
                                  widget.videoDurations.removeAt(index);
                                }
                              }
                            },
                            child: CircleAvatar(
                              radius: 12.r,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.close,
                                size: 14.sp,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      );
    });
  }

  Widget _buildLargeDocumentPreview() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 6.h),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: Colors.grey.shade200,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48.w,
                  height: 48.w,
                  decoration: BoxDecoration(
                    color: _purple.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    getFileIcon(widget.documentPath.value),
                    color: _purple,
                    size: 26.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.documentPath.value.split('/').last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        getFileExtension(widget.documentPath.value)
                            .toUpperCase(),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.isSending.value)
                  Padding(
                    padding: EdgeInsets.only(left: 8.w, right: 4.w),
                    child: SizedBox(
                      width: 22.w,
                      height: 22.w,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(_purple),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (widget.isSending.value)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ),
          if (!widget.isSending.value)
            Positioned(
              right: 8.w,
              top: 8.h,
              child: GestureDetector(
                onTap: () => widget.documentPath.value = '',
                child: CircleAvatar(
                  radius: 12.r,
                  backgroundColor: Colors.black12,
                  child: Icon(
                    Icons.close,
                    size: 14.sp,
                    color: Colors.black54,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEditingBanner(MessageData message, BuildContext context) {
    final isAttachment = ChatScreenRules.isAttachment(message.messageType, message);
    final String preview = isAttachment
        ? ((message.caption?.toString().trim().isNotEmpty ?? false)
            ? message.caption.toString()
            : (message.messageType?.toString().toUpperCase() ?? 'Attachment'))
        : (message.content?.toString() ?? '');

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: _inputBg,
        borderRadius: BorderRadius.circular(10.r),
        border: Border(
          left: BorderSide(color: _purple, width: 3.5.w),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.edit_rounded,
            color: _purple,
            size: 18.sp,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.common_edit,
                  style: TextStyle(
                    color: _purple,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              widget.messageController?.cancelEditingMessage();
              widget.groupMessageController?.cancelEditingMessage();
              widget.textController.clear();
              widget.messageText.value = '';
              _lastEditingMessage = null;
            },
            child: Padding(
              padding: EdgeInsets.all(4.w),
              child: Icon(
                Icons.close_rounded,
                color: Colors.grey.shade600,
                size: 18.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onScheduleLongPress(BuildContext context) async {
    final msgController = widget.messageController;
    final grpController = widget.groupMessageController;
    if (msgController == null && grpController == null) return;
    final text = _safeInputText.trim();
    if (text.isEmpty) return;

    focusNode.unfocus();
    final receiverName = msgController != null
        ? (msgController.memberData.name?.toString() ?? '')
        : grpController!.groupName.value;
    final scheduledAt = await ScheduleMessageSheet.showPicker(
      context: context,
      messageText: text,
      receiverName: receiverName,
    );
    if (scheduledAt == null) return;

    if (msgController != null) {
      await msgController.scheduleTextMessage(
        text: text,
        scheduledAt: scheduledAt,
      );
    } else {
      await grpController!.scheduleTextMessage(
        text: text,
        scheduledAt: scheduledAt,
      );
    }
    widget.textController.clear();
    widget.messageText.value = '';
    Utils().fluttertoast(
      'Scheduled for ${ScheduleMessageSheet.formatScheduleTime(scheduledAt)}',
    );
  }

  Widget _buildScheduledBanner(BuildContext context) {
    final msgController = widget.messageController;
    final grpController = widget.groupMessageController;
    if (msgController == null && grpController == null) {
      return const SizedBox.shrink();
    }
    final isGroup = grpController != null;
    final peerId = msgController?.memberData.userId?.toString() ?? '';
    final groupId = grpController?.groupId;
    if (!isGroup && peerId.isEmpty) return const SizedBox.shrink();
    if (isGroup && groupId == null) return const SizedBox.shrink();

    final service = ScheduledMessageService.instance;
    return Obx(() {
      final pendingList =
          isGroup ? service.forGroup(groupId!) : service.forPeer(peerId);
      if (pendingList.isEmpty) return const SizedBox.shrink();
      final pendingCount = pendingList.length;

      final receiverName = isGroup
          ? grpController.groupName.value
          : (msgController!.memberData.name?.toString() ?? '');
      return Center(
        child: GestureDetector(
          onTap: () => ScheduleMessageSheet.showPendingList(
            context: context,
            receiverId: peerId,
            groupId: isGroup ? groupId : null,
            receiverName: receiverName,
          ),
          child: Container(
            margin: EdgeInsets.only(bottom: 8.h),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EFFD),
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: const Color(0xFF5045B9).withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 15.sp,
                  color: const Color(0xFF5045B9),
                ),
                SizedBox(width: 7.w),
                Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      color: const Color(0xFF1E202B),
                    ),
                    children: [
                      TextSpan(
                        text: pendingCount == 1
                            ? 'You scheduled a message. '
                            : 'You scheduled $pendingCount messages. ',
                      ),
                      const TextSpan(
                        text: 'View',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5045B9),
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
    });
  }
}

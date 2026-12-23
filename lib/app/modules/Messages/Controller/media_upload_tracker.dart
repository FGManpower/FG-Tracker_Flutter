import 'dart:async';
import 'dart:io';

import 'package:fgtracker/app/Data/Repositories/GetMessageRepo.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Message_Services.dart';
import 'package:fgtracker/app/Model/GetMessage.dart';
import 'package:fgtracker/app/modules/Messages/Controller/chat_list_controller.dart';
import 'package:fgtracker/app/modules/Messages/widgets/videoThumbnailWidget.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Tracks live WhatsApp-style upload state for an optimistic media message.
class MediaUploadState {
  final String clientMessageId;
  final String? chatKey;
  final MessageData? optimisticMessage;
  final int totalFiles;
  final int completedFiles;
  final int currentFileIndex;
  final double overallProgress;
  final bool isUploading;
  final bool isFailed;
  final String? errorMessage;
  final List<File> localImages;
  final List<String> localVideoPaths;
  final List<Uint8List?> localVideoThumbnails;
  final VoidCallback? onRetry;

  const MediaUploadState({
    required this.clientMessageId,
    this.chatKey,
    this.optimisticMessage,
    required this.totalFiles,
    required this.completedFiles,
    required this.currentFileIndex,
    required this.overallProgress,
    required this.isUploading,
    this.isFailed = false,
    this.errorMessage,
    this.localImages = const [],
    this.localVideoPaths = const [],
    this.localVideoThumbnails = const [],
    this.onRetry,
  });

  MediaUploadState copyWith({
    int? completedFiles,
    int? currentFileIndex,
    double? overallProgress,
    bool? isUploading,
    bool? isFailed,
    String? errorMessage,
    VoidCallback? onRetry,
  }) {
    return MediaUploadState(
      clientMessageId: clientMessageId,
      chatKey: chatKey,
      optimisticMessage: optimisticMessage,
      totalFiles: totalFiles,
      completedFiles: completedFiles ?? this.completedFiles,
      currentFileIndex: currentFileIndex ?? this.currentFileIndex,
      overallProgress: overallProgress ?? this.overallProgress,
      isUploading: isUploading ?? this.isUploading,
      isFailed: isFailed ?? this.isFailed,
      errorMessage: errorMessage ?? this.errorMessage,
      localImages: localImages,
      localVideoPaths: localVideoPaths,
      localVideoThumbnails: localVideoThumbnails,
      onRetry: onRetry ?? this.onRetry,
    );
  }
}

/// Global reactive registry & background uploader for chat media, keyed by `clientMessageId`.
///
/// Uploads run independently of any chat screen controller so the user can press Back
/// immediately after sending bulk media and the upload finishes seamlessly in the background.
class MediaUploadTracker {
  MediaUploadTracker._();
  static final MediaUploadTracker instance = MediaUploadTracker._();

  static const int _maxConcurrentUploads = 3;

  final RxMap<String, MediaUploadState> _uploads =
      <String, MediaUploadState>{}.obs;

  MediaUploadState? stateFor(String? clientMessageId) {
    if (clientMessageId == null || clientMessageId.isEmpty) return null;
    return _uploads[clientMessageId];
  }

  /// Returns active or failed optimistic messages for [chatKey] so re-opening
  /// a chat while a bulk upload is still running shows the pending bubble.
  List<MessageData> pendingMessagesForChat(String chatKey) {
    if (chatKey.isEmpty) return const [];
    final pending = <MessageData>[];
    for (final state in _uploads.values) {
      if (state.chatKey == chatKey &&
          state.optimisticMessage != null &&
          (state.isUploading || state.isFailed)) {
        pending.add(state.optimisticMessage!);
      }
    }
    return pending;
  }

  void startUpload({
    required String clientMessageId,
    String? chatKey,
    MessageData? optimisticMessage,
    required int totalFiles,
    List<File> localImages = const [],
    List<String> localVideoPaths = const [],
    List<Uint8List?> localVideoThumbnails = const [],
    VoidCallback? onRetry,
  }) {
    _uploads[clientMessageId] = MediaUploadState(
      clientMessageId: clientMessageId,
      chatKey: chatKey,
      optimisticMessage: optimisticMessage,
      totalFiles: totalFiles,
      completedFiles: 0,
      currentFileIndex: totalFiles > 0 ? 1 : 0,
      overallProgress: 0.0,
      isUploading: true,
      isFailed: false,
      localImages: localImages,
      localVideoPaths: localVideoPaths,
      localVideoThumbnails: localVideoThumbnails,
      onRetry: onRetry,
    );
  }

  void updateProgress({
    required String clientMessageId,
    required int completedFiles,
    required int currentFileIndex,
    required double currentFileProgress,
  }) {
    final existing = _uploads[clientMessageId];
    if (existing == null) return;
    final total = existing.totalFiles <= 0 ? 1 : existing.totalFiles;
    final clampedFile = currentFileProgress.clamp(0.0, 1.0);
    final overall = ((completedFiles + clampedFile) / total).clamp(0.0, 1.0);
    _uploads[clientMessageId] = existing.copyWith(
      completedFiles: completedFiles,
      currentFileIndex: currentFileIndex.clamp(1, total),
      overallProgress: overall,
      isUploading: true,
      isFailed: false,
    );
  }

  void _setOverallProgress({
    required String clientMessageId,
    required int completedFiles,
    required int activeFileIndex,
    required double overallProgress,
  }) {
    final existing = _uploads[clientMessageId];
    if (existing == null) return;
    final total = existing.totalFiles <= 0 ? 1 : existing.totalFiles;
    _uploads[clientMessageId] = existing.copyWith(
      completedFiles: completedFiles,
      currentFileIndex: activeFileIndex.clamp(1, total),
      overallProgress: overallProgress.clamp(0.0, 1.0),
      isUploading: true,
      isFailed: false,
    );
  }

  void markCompleted(String clientMessageId) {
    _uploads.remove(clientMessageId);
  }

  void markFailed(
    String clientMessageId, {
    String? errorMessage,
    VoidCallback? onRetry,
  }) {
    final existing = _uploads[clientMessageId];
    if (existing == null) return;
    _uploads[clientMessageId] = existing.copyWith(
      isUploading: false,
      isFailed: true,
      errorMessage: errorMessage ?? 'Upload failed',
      onRetry: onRetry,
    );
  }

  /// Enqueues a 1-to-1 bulk media upload that runs in the background even if
  /// the user navigates away from the chat screen.
  void enqueuePrivateBulkUpload({
    required String chatKey,
    required String clientMsgId,
    required String receiverId,
    dynamic chatId,
    required MessageData optimisticMessage,
    required List<File> imagesCopy,
    required List<String> videosCopy,
    required List<Uint8List?> thumbsCopy,
    required String caption,
    MessageData? replySnap,
  }) {
    unawaited(
      _runBulkUpload(
        chatKey: chatKey,
        clientMsgId: clientMsgId,
        optimisticMessage: optimisticMessage,
        imagesCopy: imagesCopy,
        videosCopy: videosCopy,
        thumbsCopy: thumbsCopy,
        onComplete: (uploadedImages, uploadedVideos) {
          final isMixedOrMultiVideo =
              (uploadedImages.isNotEmpty && uploadedVideos.isNotEmpty) ||
                  uploadedVideos.length > 1;

          if (isMixedOrMultiVideo) {
            SocketMessageService.instance.sendPrivateMessage(
              messageType: "media",
              receiverId: receiverId,
              content: "",
              images: uploadedImages,
              videos: uploadedVideos,
              caption: caption,
              clientMessageId: clientMsgId,
              replyId: replySnap?.id,
              replyMessage: replySnap?.content,
              replyType: replySnap?.messageType,
              replySender: replySnap?.senderName,
            );
          } else if (uploadedImages.isNotEmpty) {
            SocketMessageService.instance.sendPrivateMessage(
              messageType: "image",
              receiverId: receiverId,
              content: uploadedImages.first,
              images: uploadedImages,
              caption: caption,
              clientMessageId: clientMsgId,
              replyId: replySnap?.id,
              replyMessage: replySnap?.content,
              replyType: replySnap?.messageType,
              replySender: replySnap?.senderName,
            );
          } else if (uploadedVideos.isNotEmpty) {
            final v = uploadedVideos.first;
            SocketMessageService.instance.sendPrivateMessage(
              messageType: "video",
              receiverId: receiverId,
              content: v['videoUrl']?.toString() ?? '',
              videos: uploadedVideos,
              caption: caption,
              clientMessageId: clientMsgId,
              replyId: replySnap?.id,
              replyMessage: replySnap?.content,
              replyType: replySnap?.messageType,
              replySender: replySnap?.senderName,
            );
          }

          if (Get.isRegistered<ChatListController>()) {
            Get.find<ChatListController>().syncLastMessageFromChat(
              chatId: chatId,
              peerUserId: receiverId,
              last: optimisticMessage,
            );
          }
        },
      ),
    );
  }

  /// Enqueues a group bulk media upload that runs in the background even if
  /// the user navigates away from the group chat screen.
  void enqueueGroupBulkUpload({
    required String chatKey,
    required String clientMsgId,
    required int groupId,
    required MessageData optimisticMessage,
    required List<File> imagesCopy,
    required List<String> videosCopy,
    required List<Uint8List?> thumbsCopy,
    required String caption,
    MessageData? replySnap,
  }) {
    unawaited(
      _runBulkUpload(
        chatKey: chatKey,
        clientMsgId: clientMsgId,
        optimisticMessage: optimisticMessage,
        imagesCopy: imagesCopy,
        videosCopy: videosCopy,
        thumbsCopy: thumbsCopy,
        onComplete: (uploadedImages, uploadedVideos) {
          final isMixedOrMultiVideo =
              (uploadedImages.isNotEmpty && uploadedVideos.isNotEmpty) ||
                  uploadedVideos.length > 1;

          if (isMixedOrMultiVideo) {
            SocketMessageService.instance.sendGroupMessage(
              groupId: groupId,
              content: "",
              messageType: "media",
              clientMessageId: clientMsgId,
              images: uploadedImages,
              videos: uploadedVideos,
              caption: caption,
              replyId: replySnap?.id,
              replyMessage: replySnap?.content,
              replyType: replySnap?.messageType,
              replySender: replySnap?.senderName,
            );
          } else if (uploadedImages.isNotEmpty) {
            SocketMessageService.instance.sendGroupMessage(
              groupId: groupId,
              content: "",
              messageType: "image",
              clientMessageId: clientMsgId,
              images: uploadedImages,
              caption: caption,
              replyId: replySnap?.id,
              replyMessage: replySnap?.content,
              replyType: replySnap?.messageType,
              replySender: replySnap?.senderName,
            );
          } else if (uploadedVideos.isNotEmpty) {
            final v = uploadedVideos.first;
            final vidUrl = v['videoUrl']?.toString() ?? '';
            final thumb = v['thumbnail']?.toString() ?? '';
            final dur = v['duration']?.toString() ?? '';
            SocketMessageService.instance.sendGroupMessage(
              groupId: groupId,
              content: "$vidUrl||$thumb||$dur",
              messageType: "video",
              clientMessageId: clientMsgId,
              videos: uploadedVideos,
              caption: caption,
              replyId: replySnap?.id,
              replyMessage: replySnap?.content,
              replyType: replySnap?.messageType,
              replySender: replySnap?.senderName,
            );
          }

          if (Get.isRegistered<ChatListController>()) {
            Get.find<ChatListController>().syncLastMessageFromChat(
              isGroup: true,
              groupId: groupId,
              last: optimisticMessage,
            );
          }
        },
      ),
    );
  }

  Future<void> _runBulkUpload({
    required String chatKey,
    required String clientMsgId,
    required MessageData optimisticMessage,
    required List<File> imagesCopy,
    required List<String> videosCopy,
    required List<Uint8List?> thumbsCopy,
    required void Function(
      List<String> uploadedImages,
      List<Map<String, dynamic>> uploadedVideos,
    ) onComplete,
  }) async {
    final totalFiles = imagesCopy.length + videosCopy.length;
    if (totalFiles == 0) return;

    void retry() {
      unawaited(
        _runBulkUpload(
          chatKey: chatKey,
          clientMsgId: clientMsgId,
          optimisticMessage: optimisticMessage,
          imagesCopy: imagesCopy,
          videosCopy: videosCopy,
          thumbsCopy: thumbsCopy,
          onComplete: onComplete,
        ),
      );
    }

    startUpload(
      clientMessageId: clientMsgId,
      chatKey: chatKey,
      optimisticMessage: optimisticMessage,
      totalFiles: totalFiles,
      localImages: imagesCopy,
      localVideoPaths: videosCopy,
      localVideoThumbnails: thumbsCopy,
      onRetry: retry,
    );

    final imageSlots = List<String?>.filled(imagesCopy.length, null);
    final videoSlots =
        List<Map<String, dynamic>?>.filled(videosCopy.length, null);
    final progressList = List<double>.filled(totalFiles, 0.0);
    int completedCount = 0;

    void reportSlotProgress(int slotIdx, double value) {
      progressList[slotIdx] = value.clamp(0.0, 1.0);
      final sum = progressList.fold<double>(0.0, (a, b) => a + b);
      _setOverallProgress(
        clientMessageId: clientMsgId,
        completedFiles: completedCount,
        activeFileIndex: (completedCount + 1).clamp(1, totalFiles),
        overallProgress: sum / totalFiles,
      );
    }

    final tasks = <Future<void> Function()>[
      for (int i = 0; i < imagesCopy.length; i++)
        () async {
          final slotIdx = i;
          final image = imagesCopy[i];
          try {
            final result = await MessageRepo.uploadChatImage(
              image,
              onSendProgress: (sent, total) {
                if (total > 0) {
                  reportSlotProgress(slotIdx, sent / total);
                }
              },
            );
            if (result.status == true && result.filename != null) {
              imageSlots[i] = result.filename!;
            }
          } catch (e) {
            debugPrint("Bulk image upload error [$i]: $e");
          } finally {
            completedCount++;
            reportSlotProgress(slotIdx, 1.0);
          }
        },
      for (int i = 0; i < videosCopy.length; i++)
        () async {
          final slotIdx = imagesCopy.length + i;
          final path = videosCopy[i];
          try {
            final thumbnailPath = await generateThumbnailFile(path);
            if (thumbnailPath != null) {
              final result = await MessageRepo.uploadChatVideo(
                videoPath: path,
                thumbnailPath: thumbnailPath,
                onSendProgress: (sent, total) {
                  if (total > 0) {
                    reportSlotProgress(slotIdx, sent / total);
                  }
                },
              );
              if (result.status == true &&
                  result.videoUrl != null &&
                  result.videoUrl.toString().isNotEmpty) {
                videoSlots[i] = {
                  "videoUrl": result.videoUrl,
                  "thumbnail": result.thumbnail,
                  "duration": result.duration,
                };
              }
            }
          } catch (e) {
            debugPrint("Bulk video upload error [$i]: $e");
          } finally {
            completedCount++;
            reportSlotProgress(slotIdx, 1.0);
          }
        },
    ];

    int nextTask = 0;
    final workerCount =
        tasks.length < _maxConcurrentUploads ? tasks.length : _maxConcurrentUploads;
    await Future.wait(
      List.generate(workerCount, (_) async {
        while (nextTask < tasks.length) {
          final idx = nextTask++;
          await tasks[idx]();
        }
      }),
    );

    final uploadedImages = imageSlots.whereType<String>().toList();
    final uploadedVideos = videoSlots.whereType<Map<String, dynamic>>().toList();

    if (uploadedImages.isEmpty && uploadedVideos.isEmpty) {
      markFailed(
        clientMsgId,
        errorMessage: 'Upload failed',
        onRetry: retry,
      );
      return;
    }

    onComplete(uploadedImages, uploadedVideos);
    markCompleted(clientMsgId);
  }
}

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Tracks live WhatsApp-style upload state for an optimistic media message.
class MediaUploadState {
  final String clientMessageId;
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

/// Global reactive registry for in-flight chat media uploads, keyed by `clientMessageId`.
class MediaUploadTracker {
  MediaUploadTracker._();
  static final MediaUploadTracker instance = MediaUploadTracker._();

  final RxMap<String, MediaUploadState> _uploads =
      <String, MediaUploadState>{}.obs;

  MediaUploadState? stateFor(String? clientMessageId) {
    if (clientMessageId == null || clientMessageId.isEmpty) return null;
    return _uploads[clientMessageId];
  }

  void startUpload({
    required String clientMessageId,
    required int totalFiles,
    List<File> localImages = const [],
    List<String> localVideoPaths = const [],
    List<Uint8List?> localVideoThumbnails = const [],
    VoidCallback? onRetry,
  }) {
    _uploads[clientMessageId] = MediaUploadState(
      clientMessageId: clientMessageId,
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
}

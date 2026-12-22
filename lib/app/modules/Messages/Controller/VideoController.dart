import 'dart:async';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:open_file/open_file.dart';
import 'package:video_compress/video_compress.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:dio/dio.dart';

class VideoControllerX extends GetxController {
  late VideoPlayerController videoController;

  final showControls = true.obs;

  final position = Duration.zero.obs;
  final duration = Duration.zero.obs;
  final hasError = false.obs;
  final errorMessage = "".obs;
  final isOpeningExternal = false.obs;
  final isOptimizing = false.obs;
  bool _triedLocalTranscode = false;
  bool _lastIsPlaying = false;

  String videoUrl = "";

  Timer? hideTimer;

  @override
  @override
  void onInit() {
    super.onInit();

    final args = Get.arguments ?? {};
    videoUrl = _normalizeVideoSource(args["videoUrl"]?.toString());
    videoController = _createController(videoUrl);

    initializeVideo();
  }

  String _normalizeVideoSource(String? raw) {
    final value = raw?.trim() ?? "";
    if (value.isEmpty || value == "null") return "";
    if (value.startsWith("http://") || value.startsWith("https://")) {
      return value;
    }
    if (File(value).existsSync()) {
      return value;
    }
    final clean = value.startsWith("/") ? value.substring(1) : value;
    return "${ConstRes.aImageBaseUrl}$clean";
  }

  VideoPlayerController _createController(String source) {
    if (source.isNotEmpty && File(source).existsSync()) {
      return VideoPlayerController.file(File(source));
    }
    final uri = Uri.tryParse(source) ?? Uri.parse(Uri.encodeFull(source));
    return VideoPlayerController.networkUrl(uri);
  }

  Future<void> initializeVideo() async {
    hasError.value = false;
    errorMessage.value = "";
    if (videoUrl.isEmpty) {
      dev.log("[VideoControllerX] Empty videoUrl, cannot play");
      errorMessage.value = "Unable to play video";
      hasError.value = true;
      return;
    }
    try {
      dev.log("[VideoControllerX] Initializing video: $videoUrl");
      await videoController.initialize();
      if (isClosed) return;

      duration.value = videoController.value.duration;
      _lastIsPlaying = true;
      await videoController.play();

      videoController.removeListener(videoListener);
      videoController.addListener(videoListener);

      startHideTimer();
      update();
    } catch (e) {
      dev.log("[VideoControllerX] Video init error for $videoUrl => $e");
      if (isClosed) return;
      final msg = e.toString();
      final isCodecLimit = msg.contains("NO_EXCEEDS_CAPABILITIES") ||
          msg.contains("DecoderInitializationException") ||
          msg.contains("MediaCodecVideoRenderer");

      if (isCodecLimit && !_triedLocalTranscode && videoUrl.isNotEmpty) {
        _triedLocalTranscode = true;
        final transcoded = await _downloadAndTranscode(videoUrl);
        if (!isClosed && transcoded != null) {
          try {
            videoController.removeListener(videoListener);
            await videoController.dispose();
          } catch (_) {}
          videoController = VideoPlayerController.file(transcoded);
          await initializeVideo();
          return;
        }
      }

      if (!isClosed) {
        errorMessage.value = isCodecLimit
            ? "Video format/resolution isn't supported in-app"
            : "Unable to play video";
        hasError.value = true;
        update();
      }
    }
  }

  Future<File?> _downloadAndTranscode(String source) async {
    isOptimizing.value = true;
    try {
      String localPath = source;
      bool downloaded = false;
      if (!File(source).existsSync()) {
        final dir = await getTemporaryDirectory();
        final rawPath =
            "${dir.path}/fg_raw_${DateTime.now().millisecondsSinceEpoch}.mp4";
        await Dio().download(source, rawPath);
        localPath = rawPath;
        downloaded = true;
      }
      final info = await VideoCompress.compressVideo(
        localPath,
        quality: VideoQuality.MediumQuality,
        deleteOrigin: downloaded,
        includeAudio: true,
        frameRate: 30,
      );
      if (info?.file != null && await info!.file!.exists()) {
        return info.file!;
      }
    } catch (e) {
      dev.log("[VideoControllerX] Local transcode fallback failed: $e");
    } finally {
      if (!isClosed) {
        isOptimizing.value = false;
      }
    }
    return null;
  }

  Future<void> openInExternalPlayer() async {
    if (videoUrl.isEmpty || isOpeningExternal.value) return;
    isOpeningExternal.value = true;
    try {
      if (File(videoUrl).existsSync()) {
        await OpenFile.open(videoUrl);
        return;
      }
      final dir = await getTemporaryDirectory();
      final uri = Uri.tryParse(videoUrl);
      final rawName = uri?.pathSegments.isNotEmpty == true
          ? uri!.pathSegments.last
          : "video_${DateTime.now().millisecondsSinceEpoch}.mp4";
      final safeName = rawName.contains('.') ? rawName : "$rawName.mp4";
      final localPath = "${dir.path}/$safeName";
      final file = File(localPath);
      if (!await file.exists() || await file.length() == 0) {
        await Dio().download(videoUrl, localPath);
      }
      await OpenFile.open(localPath);
    } catch (e) {
      dev.log("[VideoControllerX] External player error: $e");
    } finally {
      if (!isClosed) {
        isOpeningExternal.value = false;
      }
    }
  }

  Future<void> retry() async {
    try {
      videoController.removeListener(videoListener);
      await videoController.dispose();
    } catch (_) {}
    if (videoUrl.isNotEmpty) {
      videoController = _createController(videoUrl);
    }
    await initializeVideo();
  }

  void videoListener() {
    final val = videoController.value;
    position.value = val.position;
    duration.value = val.duration;
    if (val.isPlaying != _lastIsPlaying) {
      _lastIsPlaying = val.isPlaying;
      update();
    }
  }

  void toggleControls() {
    showControls.toggle();

    if (showControls.value) {
      startHideTimer();
    }
  }

  void togglePlayPause() {
    if (videoController.value.isPlaying) {
      videoController.pause();
    } else {
      videoController.play();
      startHideTimer();
    }

    update();
  }

  void seekForward() {
    videoController.seekTo(
      position.value + const Duration(seconds: 10),
    );
  }

  void seekBackward() {
    final newPosition = position.value - const Duration(seconds: 10);

    videoController.seekTo(
      newPosition.isNegative ? Duration.zero : newPosition,
    );
  }

  void startHideTimer() {
    hideTimer?.cancel();

    hideTimer = Timer(
      const Duration(seconds: 3),
          () {
        if (videoController.value.isPlaying) {
          showControls.value = false;
        }
      },
    );
  }

  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');

    final hours = duration.inHours;

    final minutes = twoDigits(duration.inMinutes.remainder(60));

    final seconds = twoDigits(duration.inSeconds.remainder(60));

    if (hours > 0) {
      return "$hours:$minutes:$seconds";
    }

    return "$minutes:$seconds";
  }

  Future<void> shareVideo() async {
    try {
      final tempDir = await getTemporaryDirectory();

      final filePath =
          "${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.mp4";

      await Dio().download(
        videoUrl,
        filePath,
      );

      await Share.shareXFiles(
        [
          XFile(filePath),
        ],
        text: appL10n.chat_sharedFromApp,
      );
    } catch (e) {
      Get.snackbar(
        appL10n.common_error,
        appL10n.chat_shareVideoFailed,
      );
    }
  }

  Future<void> downloadVideo() async {
    try {
      final dir = await getApplicationDocumentsDirectory();

      final filePath =
          "${dir.path}/${DateTime.now().millisecondsSinceEpoch}.mp4";

      await Dio().download(
        videoUrl,
        filePath,
      );

      Get.snackbar(
        appL10n.common_success,
        appL10n.chat_videoDownloaded,
      );
    } catch (e) {
      Get.snackbar(
        appL10n.common_error,
        appL10n.chat_downloadFailed,
      );
    }
  }

  @override
  void onClose() {
    hideTimer?.cancel();

    videoController.removeListener(
      videoListener,
    );

    videoController.dispose();

    super.onClose();
  }
}

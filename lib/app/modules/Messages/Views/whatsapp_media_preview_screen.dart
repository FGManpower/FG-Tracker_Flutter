import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Services/file_services.dart';
import 'package:fgtracker/app/modules/Messages/Views/whatsapp_media_picker_screen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

const List<String> _kVideoExtensions = [
  'mp4',
  'mov',
  'avi',
  'mkv',
  '3gp',
  'webm',
  'm4v',
];

bool isVideoFilePath(String path) {
  final ext = path.split('.').last.toLowerCase();
  return _kVideoExtensions.contains(ext);
}

String _normalizeLocalPath(String path) {
  final trimmed = path.trim();
  if (trimmed.startsWith('file://')) {
    try {
      return Uri.parse(trimmed).toFilePath();
    } catch (_) {
      return trimmed.substring(7);
    }
  }
  return trimmed;
}

class MediaDrawStroke {
  final List<Offset> points;
  final Color color;
  final double width = 4.5;

  MediaDrawStroke({
    required this.points,
    required this.color,
  });
}

class MediaOverlayItem {
  String text;
  Color color;
  bool hasBackground;
  Offset offset;
  final bool isEmoji;

  MediaOverlayItem({
    required this.text,
    required this.color,
    required this.hasBackground,
    required this.offset,
    this.isEmoji = false,
  });
}

class WhatsAppMediaPreviewItem {
  String path;
  final bool isVideo;
  Uint8List? videoThumb;
  String videoDuration;
  final List<MediaDrawStroke> strokes = [];
  final List<MediaOverlayItem> overlays = [];
  final GlobalKey repaintKey = GlobalKey();

  WhatsAppMediaPreviewItem({
    required this.path,
    required this.isVideo,
    this.videoThumb,
    this.videoDuration = '',
  });

  bool get hasEdits => strokes.isNotEmpty || overlays.isNotEmpty;
}

class WhatsAppMediaPreviewResult {
  final List<File> images;
  final List<String> videos;
  final List<Uint8List?> videoThumbnails;
  final List<String> videoDurations;
  final String caption;

  const WhatsAppMediaPreviewResult({
    required this.images,
    required this.videos,
    required this.videoThumbnails,
    required this.videoDurations,
    required this.caption,
  });
}

/// Full-screen WhatsApp-style media preview, editor (Crop/Rotate, Draw, Text,
/// Emoji), multi-item strip, and caption composer.
class WhatsAppMediaPreviewScreen extends StatefulWidget {
  final List<WhatsAppMediaPreviewItem> initialItems;
  final String? recipientName;
  final String initialCaption;

  const WhatsAppMediaPreviewScreen({
    super.key,
    required this.initialItems,
    this.recipientName,
    this.initialCaption = '',
  });

  static List<WhatsAppMediaPreviewItem> itemsFromXFiles(List<XFile> files) {
    return files
        .where((f) => f.path.trim().isNotEmpty)
        .map(
          (f) {
            final cleanPath = _normalizeLocalPath(f.path);
            return WhatsAppMediaPreviewItem(
              path: cleanPath,
              isVideo: isVideoFilePath(cleanPath),
            );
          },
        )
        .toList();
  }

  @override
  State<WhatsAppMediaPreviewScreen> createState() =>
      _WhatsAppMediaPreviewScreenState();
}

class _WhatsAppMediaPreviewScreenState
    extends State<WhatsAppMediaPreviewScreen> {
  static const Color _accent = Color(0xFF5045B9);
  static const List<Color> _paletteColors = [
    Colors.white,
    Color(0xFFFF3B30),
    Color(0xFFFFCC00),
    Color(0xFF34C759),
    Color(0xFF0A84FF),
    Color(0xFFAF52DE),
    Colors.black,
  ];
  static const List<String> _quickEmojis = [
    '😀', '😂', '😍', '🥳', '😎', '🙏', '👍', '❤️',
    '🔥', '✨', '🎉', '💯', '✅', '📍', '🚀', '⚡',
  ];

  late final List<WhatsAppMediaPreviewItem> _items;
  late final PageController _pageController;
  late final TextEditingController _captionController;

  int _currentIndex = 0;
  bool _isDrawMode = false;
  Color _selectedColor = _paletteColors[1];
  bool _isBakingEdits = false;
  bool _isVideoMuted = false;

  WhatsAppMediaPreviewItem get _currentItem => _items[_currentIndex];

  @override
  void initState() {
    super.initState();
    _items = List<WhatsAppMediaPreviewItem>.from(widget.initialItems);
    _pageController = PageController();
    _captionController = TextEditingController(text: widget.initialCaption);
    _loadVideoMetadata(_items);
  }

  Future<void> _loadVideoMetadata(
      List<WhatsAppMediaPreviewItem> targets) async {
    for (final item in targets) {
      if (!item.isVideo) continue;
      if (item.videoThumb == null) {
        try {
          final thumb = await VideoThumbnail.thumbnailData(
            video: item.path,
            imageFormat: ImageFormat.JPEG,
            maxWidth: 320,
            quality: 70,
          );
          if (mounted && thumb != null) {
            setState(() => item.videoThumb = thumb);
          }
        } catch (_) {}
      }
      if (item.videoDuration.isEmpty) {
        VideoPlayerController? vpc;
        try {
          vpc = VideoPlayerController.file(File(item.path));
          await vpc.initialize();
          final d = vpc.value.duration;
          final mins = d.inMinutes.toString().padLeft(2, '0');
          final secs = (d.inSeconds % 60).toString().padLeft(2, '0');
          if (mounted) {
            setState(() => item.videoDuration = '$mins:$secs');
          }
        } catch (_) {
        } finally {
          await vpc?.dispose();
        }
      }
    }
  }

  Future<void> _cropCurrentImage() async {
    final item = _currentItem;
    if (item.isVideo) return;
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: item.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: context.l10n.chat_editPhoto,
            toolbarColor: Colors.black,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: _accent,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: context.l10n.chat_editPhoto,
            aspectRatioLockEnabled: false,
          ),
        ],
      );
      if (cropped != null && cropped.path.isNotEmpty && mounted) {
        setState(() {
          item.path = cropped.path;
        });
      }
    } catch (_) {}
  }

  Future<void> _openTextEditor({MediaOverlayItem? existing}) async {
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    Color chosenColor = existing?.color ?? Colors.white;
    bool withBg = existing?.hasBackground ?? true;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 10.h,
                      ),
                      child: Row(
                        children: [
                          _circleTopButton(
                            icon: Icons.close_rounded,
                            onTap: () => Navigator.of(ctx).pop(false),
                          ),
                          const Spacer(),
                          _circleTopButton(
                            icon: withBg
                                ? Icons.font_download_rounded
                                : Icons.font_download_outlined,
                            onTap: () =>
                                setDialogState(() => withBg = !withBg),
                          ),
                          SizedBox(width: 10.w),
                          GestureDetector(
                            onTap: () => Navigator.of(ctx).pop(true),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: _accent,
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                ctx.l10n.common_done,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 24.w),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 8.h,
                            ),
                            decoration: withBg
                                ? BoxDecoration(
                                    color: chosenColor == Colors.black
                                        ? Colors.white.withValues(alpha: 0.9)
                                        : Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(12.r),
                                  )
                                : null,
                            child: TextField(
                              controller: textCtrl,
                              autofocus: true,
                              textAlign: TextAlign.center,
                              maxLines: null,
                              style: TextStyle(
                                color: chosenColor,
                                fontSize: 22.sp,
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: InputDecoration(
                                hintText: ctx.l10n.chat_typeSomethingHint,
                                hintStyle: TextStyle(
                                  color: chosenColor.withValues(alpha: 0.5),
                                  fontSize: 22.sp,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: _paletteColors.map((c) {
                          final active = c == chosenColor;
                          return GestureDetector(
                            onTap: () =>
                                setDialogState(() => chosenColor = c),
                            child: Container(
                              margin: EdgeInsets.symmetric(horizontal: 5.w),
                              width: active ? 28.w : 22.w,
                              height: active ? 28.w : 22.w,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: active ? 2.5 : 1.2,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    final val = textCtrl.text.trim();
    textCtrl.dispose();
    if (confirmed != true || !mounted) return;

    setState(() {
      if (existing != null) {
        if (val.isEmpty) {
          _currentItem.overlays.remove(existing);
        } else {
          existing.text = val;
          existing.color = chosenColor;
          existing.hasBackground = withBg;
        }
      } else if (val.isNotEmpty) {
        final size = MediaQuery.sizeOf(context);
        _currentItem.overlays.add(
          MediaOverlayItem(
            text: val,
            color: chosenColor,
            hasBackground: withBg,
            offset: Offset(size.width * 0.25, size.height * 0.36),
          ),
        );
      }
    });
  }

  Future<void> _openEmojiPicker() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                SizedBox(height: 14.h),
                Wrap(
                  spacing: 14.w,
                  runSpacing: 12.h,
                  children: _quickEmojis.map((e) {
                    return GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(e),
                      child: Text(e, style: TextStyle(fontSize: 30.sp)),
                    );
                  }).toList(),
                ),
                SizedBox(height: 10.h),
              ],
            ),
          ),
        );
      },
    );
    if (chosen == null || !mounted) return;
    final size = MediaQuery.sizeOf(context);
    setState(() {
      _currentItem.overlays.add(
        MediaOverlayItem(
          text: chosen,
          color: Colors.white,
          hasBackground: false,
          offset: Offset(size.width * 0.42, size.height * 0.38),
          isEmoji: true,
        ),
      );
    });
  }

  Future<void> _addMoreMedia() async {
    final remaining = FileServices.maxMediaSelectionLimit - _items.length;
    if (remaining <= 0) {
      Utils().fluttertoast(
        context.l10n.chat_maxMediaLimit(
          FileServices.maxMediaSelectionLimit,
        ),
      );
      return;
    }
    final picked = await WhatsAppMediaPickerScreen.pick(
      context,
      maxSelection: remaining,
    );
    if (!mounted || picked.isEmpty) return;
    final added = WhatsAppMediaPreviewScreen.itemsFromXFiles(picked);
    if (added.isEmpty) return;
    final jumpTo = _items.length;
    setState(() {
      _items.addAll(added);
      _currentIndex = jumpTo;
    });
    _pageController.jumpToPage(jumpTo);
    _loadVideoMetadata(added);
  }

  void _removeCurrentItem() {
    if (_items.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _items.removeAt(_currentIndex);
      if (_items.isEmpty) {
        Navigator.of(context).pop();
        return;
      }
      if (_currentIndex >= _items.length) {
        _currentIndex = _items.length - 1;
      }
    });
    if (_items.isNotEmpty && _pageController.hasClients) {
      _pageController.jumpToPage(_currentIndex);
    }
  }

  Future<String> _bakeImageEditsIfNeeded(WhatsAppMediaPreviewItem item) async {
    if (item.isVideo || !item.hasEdits) return item.path;
    final boundary = item.repaintKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return item.path;
    try {
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return item.path;
      final dir = await getTemporaryDirectory();
      final outPath =
          '${dir.path}/wa_edit_${DateTime.now().microsecondsSinceEpoch}.png';
      final outFile = File(outPath);
      await outFile.writeAsBytes(byteData.buffer.asUint8List());
      return outFile.path;
    } catch (_) {
      return item.path;
    }
  }

  Future<void> _send() async {
    if (_isBakingEdits) return;
    if (_items.isEmpty) {
      Navigator.of(context).pop();
      return;
    }

    final anyHasEdits = _items.any((it) => !it.isVideo && it.hasEdits);
    if (anyHasEdits) {
      setState(() {
        _isDrawMode = false;
        _isBakingEdits = true;
      });
    }


    setState(() {
      _isDrawMode = false;
      _isBakingEdits = true;
    });

    final images = <File>[];
    final videos = <String>[];
    final thumbs = <Uint8List?>[];
    final durations = <String>[];

    for (int i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.isVideo) {
        videos.add(item.path);
        thumbs.add(item.videoThumb);
        durations.add(item.videoDuration);
      } else {
        if (item.hasEdits && i != _currentIndex && _pageController.hasClients) {
          _pageController.jumpToPage(i);
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        final finalPath = await _bakeImageEditsIfNeeded(item);
        images.add(File(finalPath));
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop(
      WhatsAppMediaPreviewResult(
        images: images,
        videos: videos,
        videoThumbnails: thumbs,
        videoDurations: durations,
        caption: _captionController.text.trim(),
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipient = widget.recipientName?.trim() ?? '';
    final curItem = _items.isNotEmpty ? _currentItem : null;
    final isCurrentImage = curItem != null && !curItem.isVideo;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              controller: _pageController,
              physics: _isDrawMode
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemCount: _items.length,
              onPageChanged: (idx) => setState(() => _currentIndex = idx),
              itemBuilder: (context, index) {
                final item = _items[index];
                if (item.isVideo) {
                  return _VideoPreviewPlayer(
                    key: ValueKey('vid_${item.path}_$index'),
                    path: item.path,
                    muted: _isVideoMuted,
                  );
                }
                return _EditableImageCanvas(
                  item: item,
                  isDrawMode: _isDrawMode && index == _currentIndex,
                  selectedColor: _selectedColor,
                  onChanged: () => setState(() {}),
                  onTapOverlay: (overlay) {
                    if (!overlay.isEmoji) {
                      _openTextEditor(existing: overlay);
                    }
                  },
                  onDeleteOverlay: (overlay) {
                    setState(() => item.overlays.remove(overlay));
                  },
                );
              },
            ),
          ),

          // Top WhatsApp toolbar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 16.h),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.72),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: _isDrawMode
                    ? Row(
                        children: [
                          _circleTopButton(
                            icon: Icons.undo_rounded,
                            onTap: () {
                              if (_currentItem.strokes.isNotEmpty) {
                                setState(
                                    () => _currentItem.strokes.removeLast());
                              }
                            },
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => setState(() => _isDrawMode = false),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: _accent,
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                context.l10n.common_done,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          _circleTopButton(
                            icon: Icons.close_rounded,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          SizedBox(width: 8.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 5.h,
                            ),
                            decoration: BoxDecoration(
                              color: _accent,
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: Text(
                              '${_currentIndex + 1} / ${_items.length}',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (isCurrentImage) ...[
                            _circleTopButton(
                              icon: Icons.crop_rotate_rounded,
                              onTap: _cropCurrentImage,
                            ),
                            SizedBox(width: 6.w),
                            _circleTopButton(
                              icon: Icons.emoji_emotions_outlined,
                              onTap: _openEmojiPicker,
                            ),
                            SizedBox(width: 6.w),
                            _circleTopButton(
                              icon: Icons.title_rounded,
                              onTap: () => _openTextEditor(),
                            ),
                            SizedBox(width: 6.w),
                            _circleTopButton(
                              icon: Icons.edit_rounded,
                              onTap: () => setState(() => _isDrawMode = true),
                            ),
                            SizedBox(width: 6.w),
                          ] else ...[
                            _circleTopButton(
                              icon: _isVideoMuted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              onTap: () => setState(
                                  () => _isVideoMuted = !_isVideoMuted),
                            ),
                            SizedBox(width: 6.w),
                          ],
                          _circleTopButton(
                            icon: Icons.delete_outline_rounded,
                            onTap: _removeCurrentItem,
                          ),
                        ],
                      ),
              ),
            ),
          ),

          // Bottom draw color bar OR normal thumbnail strip + caption + send
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.only(top: 18.h),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.90),
                    Colors.black.withValues(alpha: 0.65),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SafeArea(
                top: false,
                child: _isDrawMode
                    ? Padding(
                        padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 16.h),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: _paletteColors.map((c) {
                            final active = c == _selectedColor;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedColor = c),
                              child: Container(
                                margin: EdgeInsets.symmetric(horizontal: 6.w),
                                width: active ? 30.w : 24.w,
                                height: active ? 30.w : 24.w,
                                decoration: BoxDecoration(
                                  color: c,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: active ? 2.8 : 1.2,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 58.w,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(horizontal: 12.w),
                              itemCount: _items.length + 1,
                              separatorBuilder: (_, __) =>
                                  SizedBox(width: 8.w),
                              itemBuilder: (context, idx) {
                                if (idx == _items.length) {
                                  final atLimit = _items.length >=
                                      FileServices.maxMediaSelectionLimit;
                                  return GestureDetector(
                                    onTap: _addMoreMedia,
                                    child: Opacity(
                                      opacity: atLimit ? 0.45 : 1.0,
                                      child: Container(
                                        width: 54.w,
                                        height: 54.w,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(10.r),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.35),
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.add_photo_alternate_outlined,
                                          color: Colors.white,
                                          size: 24.sp,
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                final item = _items[idx];
                                final isSelected = idx == _currentIndex;
                                return GestureDetector(
                                  onTap: () {
                                    setState(() => _currentIndex = idx);
                                    _pageController.animateToPage(
                                      idx,
                                      duration:
                                          const Duration(milliseconds: 220),
                                      curve: Curves.easeOut,
                                    );
                                  },
                                  child: Container(
                                    width: 54.w,
                                    height: 54.w,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10.r),
                                      border: Border.all(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white
                                                .withValues(alpha: 0.25),
                                        width: isSelected ? 2.4 : 1.0,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8.r),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Positioned(
                                            left: 3.w,
                                            top: 3.h,
                                            child: Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 5.w,
                                                vertical: 1.5.h,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _accent,
                                                borderRadius:
                                                    BorderRadius.circular(9.r),
                                              ),
                                              child: Text(
                                                '${idx + 1}',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9.5.sp,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (item.isVideo)
                                            item.videoThumb != null
                                                ? Image.memory(
                                                    item.videoThumb!,
                                                    fit: BoxFit.cover,
                                                  )
                                                : Container(
                                                    color: Colors.grey[900])
                                          else
                                            Image.file(
                                              File(item.path),
                                              fit: BoxFit.cover,
                                              cacheWidth: 200,
                                            ),
                                          Positioned(
                                            left: 3.w,
                                            top: 3.h,
                                            child: Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 5.w,
                                                vertical: 1.5.h,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _accent,
                                                borderRadius:
                                                    BorderRadius.circular(9.r),
                                              ),
                                              child: Text(
                                                '${idx + 1}',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9.5.sp,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (item.isVideo)
                                            Positioned(
                                              left: 4.w,
                                              bottom: 3.h,
                                              child: Icon(
                                                Icons.videocam_rounded,
                                                color: Colors.white,
                                                size: 14.sp,
                                              ),
                                            ),
                                          if (item.hasEdits)
                                            Positioned(
                                              right: 3.w,
                                              top: 3.h,
                                              child: Container(
                                                width: 8.w,
                                                height: 8.w,
                                                decoration: const BoxDecoration(
                                                  color: _accent,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Padding(
                            padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(24.r),
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: TextField(
                                      controller: _captionController,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                      ),
                                      maxLines: 4,
                                      minLines: 1,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      decoration: InputDecoration(
                                        hintText:
                                            context.l10n.chat_addCaptionHint,
                                        hintStyle: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.65),
                                          fontSize: 14.sp,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 16.w,
                                          vertical: 11.h,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                GestureDetector(
                                  onTap: _send,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        width: 48.w,
                                        height: 48.w,
                                        decoration: const BoxDecoration(
                                          color: _accent,
                                          shape: BoxShape.circle,
                                        ),
                                        child: _isBakingEdits
                                            ? Padding(
                                                padding: EdgeInsets.all(13.w),
                                                child:
                                                    const CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Icon(
                                                Icons.send_rounded,
                                                color: Colors.white,
                                                size: 22.sp,
                                              ),
                                      ),
                                      if (_items.length > 1 && !_isBakingEdits)
                                        Positioned(
                                          right: -2,
                                          top: -4,
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6.w,
                                              vertical: 2.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(10.r),
                                            ),
                                            child: Text(
                                              '${_items.length}',
                                              style: TextStyle(
                                                color: _accent,
                                                fontSize: 10.5.sp,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (recipient.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(bottom: 8.h),
                              child: Text(
                                context.l10n.chat_sendingTo(recipient),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleTopButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38.w,
        height: 38.w,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20.sp),
      ),
    );
  }
}

class _EditableImageCanvas extends StatelessWidget {
  final WhatsAppMediaPreviewItem item;
  final bool isDrawMode;
  final Color selectedColor;
  final VoidCallback onChanged;
  final ValueChanged<MediaOverlayItem> onTapOverlay;
  final ValueChanged<MediaOverlayItem> onDeleteOverlay;

  const _EditableImageCanvas({
    required this.item,
    required this.isDrawMode,
    required this.selectedColor,
    required this.onChanged,
    required this.onTapOverlay,
    required this.onDeleteOverlay,
  });

  @override
  Widget build(BuildContext context) {
    final content = RepaintBoundary(
      key: item.repaintKey,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Image.file(
              File(item.path),
              fit: BoxFit.contain,
            ),
          ),
          IgnorePointer(
            child: CustomPaint(
              painter: _DoodlePainter(item.strokes),
            ),
          ),
          ...item.overlays.map((overlay) {
            return Positioned(
              left: overlay.offset.dx,
              top: overlay.offset.dy,
              child: GestureDetector(
                onPanUpdate: isDrawMode
                    ? null
                    : (d) {
                        overlay.offset += d.delta;
                        onChanged();
                      },
                onTap: isDrawMode ? null : () => onTapOverlay(overlay),
                onLongPress:
                    isDrawMode ? null : () => onDeleteOverlay(overlay),
                child: overlay.isEmoji
                    ? Text(overlay.text, style: TextStyle(fontSize: 42.sp))
                    : Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: overlay.hasBackground
                            ? BoxDecoration(
                                color: overlay.color == Colors.black
                                    ? Colors.white.withValues(alpha: 0.9)
                                    : Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(10.r),
                              )
                            : null,
                        child: Text(
                          overlay.text,
                          style: TextStyle(
                            color: overlay.color,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
            );
          }),
        ],
      ),
    );

    if (!isDrawMode) {
      return InteractiveViewer(
        minScale: 1.0,
        maxScale: 4.0,
        child: content,
      );
    }

    return GestureDetector(
      onPanStart: (details) {
        item.strokes.add(
          MediaDrawStroke(
            points: [details.localPosition],
            color: selectedColor,
          ),
        );
        onChanged();
      },
      onPanUpdate: (details) {
        if (item.strokes.isNotEmpty) {
          item.strokes.last.points.add(details.localPosition);
          onChanged();
        }
      },
      child: content,
    );
  }
}

class _DoodlePainter extends CustomPainter {
  final List<MediaDrawStroke> strokes;
  _DoodlePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, stroke.width / 2, paint);
        continue;
      }
      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (int i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DoodlePainter oldDelegate) => true;
}

class _VideoPreviewPlayer extends StatefulWidget {
  final String path;
  final bool muted;
  const _VideoPreviewPlayer({
    super.key,
    required this.path,
    this.muted = false,
  });

  @override
  State<_VideoPreviewPlayer> createState() => _VideoPreviewPlayerState();
}

class _VideoPreviewPlayerState extends State<_VideoPreviewPlayer> {
  late final VideoPlayerController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.path))
      ..initialize().then((_) {
        if (!mounted) return;
        _controller.setVolume(widget.muted ? 0.0 : 1.0);
        setState(() => _initialized = true);
      });
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant _VideoPreviewPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.muted != widget.muted && _initialized) {
      _controller.setVolume(widget.muted ? 0.0 : 1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlay() {
    if (!_initialized) return;
    if (_controller.value.isPlaying) {
      _controller.pause();
    } else {
      if (_controller.value.position >= _controller.value.duration) {
        _controller.seekTo(Duration.zero);
      }
      _controller.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: _controller.value.aspectRatio > 0
                  ? _controller.value.aspectRatio
                  : 16 / 9,
              child: VideoPlayer(_controller),
            ),
          ),
          if (!_controller.value.isPlaying)
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 40.sp,
              ),
            ),
        ],
      ),
    );
  }
}

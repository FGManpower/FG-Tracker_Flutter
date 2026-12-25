import 'dart:typed_data';

import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Services/file_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

/// WhatsApp-style in-app media gallery picker with numbered selection badges
/// (`1, 2, 3...`) in the app's primary `#5045B9` color on both iOS and Android.
class WhatsAppMediaPickerScreen extends StatefulWidget {
  final int maxSelection;

  const WhatsAppMediaPickerScreen({
    super.key,
    this.maxSelection = FileServices.maxMediaSelectionLimit,
  });

  static Future<List<XFile>> pick(
    BuildContext context, {
    int maxSelection = FileServices.maxMediaSelectionLimit,
  }) async {
    final result = await Navigator.of(context).push<List<XFile>>(
      MaterialPageRoute(
        builder: (_) => WhatsAppMediaPickerScreen(maxSelection: maxSelection),
      ),
    );
    return result ?? const [];
  }

  @override
  State<WhatsAppMediaPickerScreen> createState() =>
      _WhatsAppMediaPickerScreenState();
}

enum _MediaFilterTab { all, photos, videos }

class _WhatsAppMediaPickerScreenState extends State<WhatsAppMediaPickerScreen>
    with WidgetsBindingObserver {
  static const Color _accent = Color(0xFF5045B9);
  static const int _pageSize = 60;

  PermissionState? _permState;
  bool _isLoadingAlbums = true;
  bool _isLoadingMore = false;
  bool _isResolvingFiles = false;
  bool _hasMore = true;
  int _currentPage = 0;

  _MediaFilterTab _filterTab = _MediaFilterTab.all;
  List<AssetPathEntity> _albums = [];
  AssetPathEntity? _selectedAlbum;
  final List<AssetEntity> _assets = [];
  final List<AssetEntity> _selected = [];
  final Map<String, Uint8List> _thumbCache = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initGallery();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        (_permState == null || !_permState!.hasAccess)) {
      _initGallery();
    }
  }

  RequestType get _requestType {
    switch (_filterTab) {
      case _MediaFilterTab.photos:
        return RequestType.image;
      case _MediaFilterTab.videos:
        return RequestType.video;
      case _MediaFilterTab.all:
        return RequestType.common;
    }
  }

  Future<void> _initGallery() async {
    setState(() => _isLoadingAlbums = true);
    final ps = await PhotoManager.requestPermissionExtend(
      requestOption: const PermissionRequestOption(
        androidPermission: AndroidPermission(
          type: RequestType.common,
          mediaLocation: false,
        ),
      ),
    );
    if (!mounted) return;
    _permState = ps;

    if (!ps.hasAccess) {
      setState(() => _isLoadingAlbums = false);
      return;
    }

    await _loadAlbums();
  }

  Future<void> _loadAlbums() async {
    setState(() {
      _isLoadingAlbums = true;
      _assets.clear();
      _currentPage = 0;
      _hasMore = true;
    });

    final albums = await PhotoManager.getAssetPathList(
      type: _requestType,
      filterOption: FilterOptionGroup(
        orders: [
          const OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      ),
    );
    if (!mounted) return;

    AssetPathEntity? initial;
    if (albums.isNotEmpty) {
      initial = albums.firstWhere(
        (a) => a.isAll,
        orElse: () => albums.first,
      );
    }

    setState(() {
      _albums = albums;
      _selectedAlbum = initial;
      _isLoadingAlbums = false;
    });

    if (initial != null) {
      await _loadAssetsPage(reset: true);
    }
  }

  Future<void> _loadAssetsPage({bool reset = false}) async {
    final album = _selectedAlbum;
    if (album == null || _isLoadingMore) return;
    if (!reset && !_hasMore) return;

    setState(() => _isLoadingMore = true);
    final page = reset ? 0 : _currentPage;
    final items = await album.getAssetListPaged(page: page, size: _pageSize);
    if (!mounted) return;

    setState(() {
      if (reset) _assets.clear();
      _assets.addAll(items);
      _currentPage = page + 1;
      _hasMore = items.length >= _pageSize;
      _isLoadingMore = false;
    });
  }

  int _selectionIndexOf(AssetEntity entity) {
    return _selected.indexWhere((e) => e.id == entity.id);
  }

  void _toggleSelect(AssetEntity entity) {
    final idx = _selectionIndexOf(entity);
    if (idx != -1) {
      setState(() => _selected.removeAt(idx));
      return;
    }
    if (_selected.length >= widget.maxSelection) {
      Utils().fluttertoast(
        "Can't share more than ${widget.maxSelection} media items",
      );
      return;
    }
    setState(() => _selected.add(entity));
  }

  Future<void> _confirmSelection() async {
    if (_selected.isEmpty || _isResolvingFiles) return;
    setState(() => _isResolvingFiles = true);

    final files = <XFile>[];
    for (final entity in _selected) {
      try {
        final f = await entity.file;
        if (f != null && await f.exists()) {
          files.add(XFile(f.path));
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _isResolvingFiles = false);
    Navigator.of(context).pop(files);
  }

  Future<void> _openAlbumSheet() async {
    if (_albums.isEmpty) return;
    final chosen = await showModalBottomSheet<AssetPathEntity>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 10.h),
                Container(
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  child: Text(
                    'Select Album',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E1B4B),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _albums.length,
                    itemBuilder: (_, i) {
                      final album = _albums[i];
                      final isCurrent = album.id == _selectedAlbum?.id;
                      return ListTile(
                        leading: Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            Icons.photo_library_outlined,
                            color: _accent,
                            size: 20.sp,
                          ),
                        ),
                        title: Text(
                          album.isAll ? 'Recents' : album.name,
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            fontWeight:
                                isCurrent ? FontWeight.w700 : FontWeight.w500,
                            color: isCurrent ? _accent : Colors.black87,
                          ),
                        ),
                        trailing: FutureBuilder<int>(
                          future: album.assetCountAsync,
                          builder: (_, snap) {
                            final count = snap.data;
                            if (count == null) return const SizedBox.shrink();
                            return Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                        ),
                        onTap: () => Navigator.of(ctx).pop(album),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen != null && chosen.id != _selectedAlbum?.id) {
      setState(() => _selectedAlbum = chosen);
      await _loadAssetsPage(reset: true);
    }
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final albumTitle = _selectedAlbum == null
        ? 'Gallery'
        : (_selectedAlbum!.isAll ? 'Recents' : _selectedAlbum!.name);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: _accent, size: 24.sp),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: GestureDetector(
          onTap: _openAlbumSheet,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  albumTitle,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFF1E1B4B),
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 4.w),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _accent,
                size: 22.sp,
              ),
            ],
          ),
        ),
        actions: [
          if (_permState == PermissionState.limited)
            TextButton(
              onPressed: () async {
                await PhotoManager.presentLimited();
                await _loadAlbums();
              },
              child: Text(
                'Manage',
                style: TextStyle(
                  color: _accent,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips row (All / Photos / Videos)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            child: Row(
              children: [
                _buildFilterChip('All', _MediaFilterTab.all),
                SizedBox(width: 8.w),
                _buildFilterChip('Photos', _MediaFilterTab.photos),
                SizedBox(width: 8.w),
                _buildFilterChip('Videos', _MediaFilterTab.videos),
                const Spacer(),
                Text(
                  'Max ${widget.maxSelection}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, _MediaFilterTab tab) {
    final active = _filterTab == tab;
    return GestureDetector(
      onTap: () {
        if (_filterTab == tab) return;
        setState(() => _filterTab = tab);
        _loadAlbums();
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: active ? _accent : const Color(0xFFF3F2FA),
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF475569),
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoadingAlbums) {
      return const Center(
        child: CircularProgressIndicator(color: _accent),
      );
    }

    if (_permState != null && !_permState!.hasAccess) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.photo_library_outlined,
                  size: 52.sp, color: _accent.withValues(alpha: 0.7)),
              SizedBox(height: 12.h),
              Text(
                'Allow gallery access to select photos and videos',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E1B4B),
                ),
              ),
              SizedBox(height: 14.h),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                ),
                onPressed: () async {
                  final ps = await PhotoManager.requestPermissionExtend(
                    requestOption: const PermissionRequestOption(
                      androidPermission: AndroidPermission(
                        type: RequestType.common,
                        mediaLocation: false,
                      ),
                    ),
                  );
                  if (!mounted) return;
                  if (ps.hasAccess) {
                    _permState = ps;
                    await _loadAlbums();
                  } else {
                    await PhotoManager.openSetting();
                  }
                },
                child: const Text('Allow Access / Settings'),
              ),
            ],
          ),
        ),
      );
    }

    if (_assets.isEmpty) {
      return Center(
        child: Text(
          'No media found',
          style: TextStyle(
            fontSize: 14.sp,
            color: Colors.grey.shade600,
          ),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notif) {
        if (notif.metrics.pixels >= notif.metrics.maxScrollExtent - 400) {
          _loadAssetsPage();
        }
        return false;
      },
      child: GridView.builder(
        padding: EdgeInsets.all(2.w),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2.w,
          mainAxisSpacing: 2.w,
        ),
        itemCount: _assets.length,
        itemBuilder: (context, index) {
          final entity = _assets[index];
          final selIndex = _selectionIndexOf(entity);
          final isSelected = selIndex != -1;

          return GestureDetector(
            onTap: () => _toggleSelect(entity),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _AssetThumb(
                  entity: entity,
                  cache: _thumbCache,
                ),
                if (isSelected)
                  Container(
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.22),
                      border: Border.all(color: _accent, width: 2.5),
                    ),
                  ),
                if (entity.type == AssetType.video)
                  Positioned(
                    right: 5.w,
                    bottom: 5.h,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 5.w, vertical: 2.h),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_arrow_rounded,
                              color: Colors.white, size: 12.sp),
                          SizedBox(width: 2.w),
                          Text(
                            _formatDuration(entity.duration),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Top-right numbered badge (1, 2, 3...) with #5045B9 BG
                Positioned(
                  top: 6.h,
                  right: 6.w,
                  child: Container(
                    width: 24.w,
                    height: 24.w,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _accent
                          : Colors.black.withValues(alpha: 0.32),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 1.8,
                      ),
                    ),
                    child: isSelected
                        ? Text(
                            '${selIndex + 1}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        : null,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomBar() {
    final count = _selected.length;
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Text(
                '$count / ${widget.maxSelection} selected',
                style: TextStyle(
                  color: _accent,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    count > 0 ? _accent : _accent.withValues(alpha: 0.35),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24.r),
                ),
                elevation: 0,
              ),
              onPressed:
                  (count > 0 && !_isResolvingFiles) ? _confirmSelection : null,
              child: _isResolvingFiles
                  ? SizedBox(
                      width: 18.w,
                      height: 18.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          count > 0 ? 'Next ($count)' : 'Next',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Icon(Icons.arrow_forward_rounded, size: 18.sp),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssetThumb extends StatefulWidget {
  final AssetEntity entity;
  final Map<String, Uint8List> cache;

  const _AssetThumb({
    required this.entity,
    required this.cache,
  });

  @override
  State<_AssetThumb> createState() => _AssetThumbState();
}

class _AssetThumbState extends State<_AssetThumb> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _AssetThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entity.id != widget.entity.id) {
      _load();
    }
  }

  Future<void> _load() async {
    final cached = widget.cache[widget.entity.id];
    if (cached != null) {
      _bytes = cached;
      return;
    }
    final data = await widget.entity.thumbnailDataWithSize(
      const ThumbnailSize.square(260),
      quality: 80,
    );
    if (!mounted || data == null) return;
    widget.cache[widget.entity.id] = data;
    setState(() => _bytes = data);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes ?? widget.cache[widget.entity.id];
    if (bytes == null) {
      return Container(color: const Color(0xFFF1F5F9));
    }
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      gaplessPlayback: true,
    );
  }
}

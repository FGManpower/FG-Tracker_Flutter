import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;

import 'package:fgtracker/app/Model/group_call_participant.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

class GroupScreenShareFullScreen extends StatefulWidget {
  final GroupCallingController controller;
  final GroupCallParticipant participant;

  const GroupScreenShareFullScreen({
    super.key,
    required this.controller,
    required this.participant,
  });

  @override
  State<GroupScreenShareFullScreen> createState() =>
      _GroupScreenShareFullScreenState();
}

class _GroupScreenShareFullScreenState
    extends State<GroupScreenShareFullScreen> {
  final TransformationController _transformationController =
  TransformationController();

  static const double _minZoom = 1.0;
  static const double _maxZoom = 4.0;


  final RxDouble _currentZoom = 1.0.obs;
  Size _viewportSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_onTransformationChanged);
  }

  void _onTransformationChanged() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    final zoom = scale.clamp(_minZoom, _maxZoom).toDouble();

    if ((_currentZoom.value - zoom).abs() >= 0.01) {
      _currentZoom.value = zoom;
    }
  }

  void _setZoom(double requestedZoom) {
    final targetZoom = requestedZoom.clamp(_minZoom, _maxZoom).toDouble();
    final currentScale = _transformationController.value.getMaxScaleOnAxis();

    if (currentScale <= 0) return;

    if (_viewportSize == Size.zero) {
      _transformationController.value = Matrix4.identity()..scale(targetZoom);
      return;
    }

    final center = Offset(
      _viewportSize.width / 2,
      _viewportSize.height / 2,
    );

    final scaleFactor = targetZoom / currentScale;

    final matrix = Matrix4.identity()
      ..translate(center.dx, center.dy)
      ..scale(scaleFactor)
      ..translate(-center.dx, -center.dy)
      ..multiply(_transformationController.value);

    _transformationController.value = matrix;
  }

  void _zoomIn() => _setZoom(_currentZoom.value * 1.25);
  void _zoomOut() => _setZoom(_currentZoom.value / 1.25);
  void _resetZoom() => _transformationController.value = Matrix4.identity();

  rtc.RTCVideoRenderer? _getRenderer() {
    if (widget.participant.isLocal) {
      if (widget.controller.localRenderer.textureId != null) {
        return widget.controller.localRenderer;
      }
    }
    return Socket_GroupCallService.instance.remoteRenderers[widget.participant.userId] ??
        widget.participant.renderer;
  }

  Widget _buildScreenShareView() {
    return Obx(() {
      widget.controller.participantsUiTick.value;
      final isConnected = widget.participant.isConnected.value;
      final renderer = _getRenderer();
      final hasVideoTrack = renderer?.srcObject?.getVideoTracks().isNotEmpty ?? false;

      if (!isConnected ||
          renderer == null ||
          renderer.textureId == null ||
          renderer.srcObject == null ||
          !hasVideoTrack) {
        return Container(
          color: Colors.black,
          alignment: Alignment.center,
          child: Text(
            context.l10n.call_waitingForMedia,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14.sp,
            ),
          ),
        );
      }

      return rtc.RTCVideoView(
        renderer,
        key: ValueKey('screen_share_${widget.participant.userId}_${renderer.srcObject?.id}_${renderer.srcObject?.getVideoTracks().firstOrNull?.id}'),
        mirror: false,
        objectFit: rtc.RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
      );
    });
  }

  Widget _buildZoomControls() {
    return Obx(() {
      final zoomVal = _currentZoom.value;
      final canZoomIn = zoomVal < _maxZoom;
      final canZoomOut = zoomVal > _minZoom;

      return SafeArea(
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(right: 12.w),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 5.h),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.65),
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: context.l10n.call_zoomIn,
                    onPressed: canZoomIn ? _zoomIn : null,
                    icon: const Icon(Icons.add),
                    color: Colors.white,
                    disabledColor: Colors.white38,
                  ),
                  Text(
                    '${(zoomVal * 100).round()}%',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.call_zoomOut,
                    onPressed: canZoomOut ? _zoomOut : null,
                    icon: const Icon(Icons.remove),
                    color: Colors.white,
                    disabledColor: Colors.white38,
                  ),
                  IconButton(
                    tooltip: context.l10n.call_resetZoom,
                    onPressed: _resetZoom,
                    icon: const Icon(Icons.refresh),
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildTopPresenterBar() {
    final bool isLocal = widget.participant.isLocal;
    return SafeArea(
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: EdgeInsets.all(12.r),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.65),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: Colors.white24, width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.present_to_all_rounded,
                  color: const Color(0xFF7B61FF),
                  size: 16.sp,
                ),
                SizedBox(width: 8.w),
                Text(
                  isLocal
                      ? "You are presenting"
                      : "${widget.participant.name ?? 'Someone'}'s screen",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCloseButton() {
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: EdgeInsets.all(12.r),
          child: Material(
            color: Colors.black.withOpacity(0.65),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: context.l10n.call_closeFullScreen,
              onPressed: widget.controller.closeFullScreenShare,
              icon: const Icon(
                Icons.close,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              _viewportSize = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );

              return InteractiveViewer(
                transformationController: _transformationController,
                minScale: _minZoom,
                maxScale: _maxZoom,
                panEnabled: true,
                scaleEnabled: true,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  child: _buildScreenShareView(),
                ),
              );
            },
          ),
          _buildCloseButton(),
          _buildTopPresenterBar(),
          _buildZoomControls(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransformationChanged);
    _transformationController.dispose();
    super.dispose();
  }
}
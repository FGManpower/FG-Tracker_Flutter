import 'dart:async';

import 'package:fgtracker/app/modules/call/Controller/call_controller.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

class CallDialPad extends StatelessWidget {
  const CallDialPad({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CallController.instance;

    return Obx(() {
      if (!controller.isDialPadOpen.value) return const SizedBox.shrink();

      return AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(22.r),
            topRight: Radius.circular(22.r),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 10.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: const Color(0xFFDAD6EB),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 10.h),
            _buildDisplayBox(controller),
            SizedBox(height: 12.h),
            _buildKeypad(controller),
            SizedBox(height: 10.h),
            _buildActionControlRow(controller),
            SizedBox(height: 8.h),
          ],
        ),
      );
    });
  }

  Widget _buildDisplayBox(CallController controller) {
    final query = controller.dialNumber.value.trim();
    final matched = query.isNotEmpty && controller.dialSuggestions.isNotEmpty
        ? controller.dialSuggestions.first
        : null;
    final matchedName = (matched?.name ?? '').trim();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 14.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1FA),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFFECE9F4)),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller.dialTextController,
            focusNode: controller.dialFocusNode,
            keyboardType: TextInputType.none,
            showCursor: true,
            autofocus: false,
            textAlign: TextAlign.center,
            cursorColor: const Color(0xFF4A2EEA),
            cursorWidth: 2.0,
            cursorRadius: Radius.circular(2.r),
            style: TextStyle(
              fontSize: 24.sp,
              fontFamily: FontFamily.interBold,
              color: const Color(0xFF1E1B39),
              letterSpacing: 1.2,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 4.h),
              hintText: appL10n.call_enterNumber,
              hintStyle: TextStyle(
                fontSize: 13.5.sp,
                fontFamily: FontFamily.interSemiBold,
                color: const Color(0xFF6B6880),
                letterSpacing: 0,
              ),
            ),
            onTap: () {
              if (!controller.dialFocusNode.hasFocus) {
                controller.dialFocusNode.requestFocus();
              }
            },
          ),
          if (matchedName.isNotEmpty) ...[
            SizedBox(height: 2.h),
            Text(
              '$matchedName · saved contact',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                color: const Color(0xFF6B6880),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeypad(CallController controller) {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['*', '0', '#'],
    ];

    final labels = [
      ['', 'ABC', 'DEF'],
      ['GHI', 'JKL', 'MNO'],
      ['PQRS', 'TUV', 'WXYZ'],
      ['', '+', ''],
    ];

    return Column(
      children: List.generate(4, (rowIndex) {
        return Padding(
          padding: EdgeInsets.only(bottom: 5.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(3, (colIndex) {
              final val = keys[rowIndex][colIndex];
              final sub = labels[rowIndex][colIndex];

              return _DialPadButton(
                digit: val,
                subLabel: sub,
                onTap: () => controller.addDigit(val),
                onLongPress: val == '0'
                    ? () => controller.addDigit('+')
                    : null,
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildActionControlRow(CallController controller) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: controller.makeCall,
          child: Container(
            width: 54.w,
            height: 54.w,
            decoration: const BoxDecoration(
              color: Color(0xFFE3F4EB),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.call_rounded,
              size: 23.sp,
              color: const Color(0xFF0F7B4A),
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => controller.makeCall(isVideo: true),
          child: Container(
            width: 58.w,
            height: 58.w,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF5B3DF5), Color(0xFF3F25D8)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4A2EEA).withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              Icons.videocam_rounded,
              size: 24.sp,
              color: Colors.white,
            ),
          ),
        ),
        _DialPadBackspaceButton(controller: controller),
      ],
    );
  }
}

class _DialPadBackspaceButton extends StatefulWidget {
  const _DialPadBackspaceButton({required this.controller});

  final CallController controller;

  @override
  State<_DialPadBackspaceButton> createState() =>
      _DialPadBackspaceButtonState();
}

class _DialPadBackspaceButtonState extends State<_DialPadBackspaceButton> {
  Timer? _timer;

  void _startContinuousDelete() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 300), () {
      _timer = Timer.periodic(const Duration(milliseconds: 60), (t) {
        if (widget.controller.dialNumber.value.isEmpty) {
          _stopContinuousDelete();
        } else {
          widget.controller.removeLastDigit();
        }
      });
    });
  }

  void _stopContinuousDelete() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stopContinuousDelete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        widget.controller.removeLastDigit();
        _startContinuousDelete();
      },
      onTapUp: (_) => _stopContinuousDelete(),
      onTapCancel: () => _stopContinuousDelete(),
      child: Container(
        width: 52.w,
        height: 52.w,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: Icon(
          Icons.backspace_outlined,
          size: 21.sp,
          color: const Color(0xFF6B4DFF),
        ),
      ),
    );
  }
}

class _DialPadButton extends StatefulWidget {
  const _DialPadButton({
    required this.digit,
    required this.subLabel,
    required this.onTap,
    this.onLongPress,
  });

  final String digit;
  final String subLabel;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<_DialPadButton> createState() => _DialPadButtonState();
}

class _DialPadButtonState extends State<_DialPadButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      onLongPress: widget.onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 58.w,
        height: 58.w,
        decoration: BoxDecoration(
          color: _isPressed
              ? const Color(0xFF4A2EEA).withValues(alpha: 0.14)
              : const Color(0xFFF4F1FA),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFECE9F4)),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              widget.digit,
              style: TextStyle(
                fontSize: 21.sp,
                fontFamily: FontFamily.interBold,
                color: const Color(0xFF1E1B39),
                height: 1.0,
              ),
            ),
            if (widget.subLabel.isNotEmpty) ...[
              SizedBox(height: 1.h),
              Text(
                widget.subLabel,
                style: TextStyle(
                  fontSize: 7.5.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: const Color(0xFF6B6880),
                  letterSpacing: 1.1,
                  height: 0.9,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
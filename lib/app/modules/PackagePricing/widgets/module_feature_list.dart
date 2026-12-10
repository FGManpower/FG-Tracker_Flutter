import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Displays "WHAT YOU GET" and the active module's feature rows with
/// staggered fade + slide-up entrance when the active module changes.
class ModuleFeatureList extends StatelessWidget {
  final PackageItem activeItem;
  final Color accentColor;

  const ModuleFeatureList({
    super.key,
    required this.activeItem,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final highlights = activeItem.highlights;
    if (highlights.isEmpty) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.pkg_whatYouGet,
          style: TextStyle(
            fontSize: 11.sp.clamp(10.5, 12.0),
            letterSpacing: 0.48,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF5E5A73),
          ),
        ),
        SizedBox(height: 8.h),
        AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOut,
          child: Column(
            key: ValueKey(activeItem.moduleKey),
            children: List.generate(highlights.length, (i) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: i == highlights.length - 1 ? 0 : 6.h,
                ),
                child: _StaggeredFeatureRow(
                  text: highlights[i],
                  accentColor: accentColor,
                  delayMs: reduceMotion ? 0 : i * 70,
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _StaggeredFeatureRow extends StatefulWidget {
  final String text;
  final Color accentColor;
  final int delayMs;

  const _StaggeredFeatureRow({
    required this.text,
    required this.accentColor,
    required this.delayMs,
  });

  @override
  State<_StaggeredFeatureRow> createState() => _StaggeredFeatureRowState();
}

class _StaggeredFeatureRowState extends State<_StaggeredFeatureRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final Animation<double> _fade =
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
  late final Animation<double> _slide =
      Tween<double>(begin: 16, end: 0).animate(_fade);

  @override
  void initState() {
    super.initState();
    if (widget.delayMs == 0) {
      _ctrl.value = 1;
    } else {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return Opacity(
          opacity: _fade.value,
          child: Transform.translate(
            offset: Offset(0, _slide.value),
            child: child,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Container(
              width: 22.w.clamp(20.0, 24.0),
              height: 22.w.clamp(20.0, 24.0),
              decoration: BoxDecoration(
                color: widget.accentColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 13.sp.clamp(12.0, 15.0),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                widget.text,
                style: TextStyle(
                  fontSize: 12.5.sp.clamp(11.5, 14.0),
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF17142B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

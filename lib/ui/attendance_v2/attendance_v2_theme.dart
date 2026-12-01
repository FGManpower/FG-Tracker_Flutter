import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Visual theme tokens and reusable presentation widgets for Attendance v2 UI.
/// Contains zero business logic, state, or API calls.
class AttendanceV2Theme {
  AttendanceV2Theme._();

  static const Color primary = Color(0xFF7B52F7);
  static const Color darkPurple = Color(0xFF5B3FD9);
  static const Color gradientStart = Color(0xFF8A63FF);
  static const Color tint = Color(0xFFF3F0FF);
  static const Color tintDeep = Color(0xFFEEEAFE);
  static const Color pageBg = Color(0xFFF6F4FF);
  static const Color textPrimary = Color(0xFF15133D);
  static const Color textSecondary = Color(0xFF6B6D82);
  static const Color cardBorder = Color(0xFFEFEBFC);
  static const Color successHero = Color(0xFF1D9E75);
  static const Color successDark = Color(0xFF137A59);
  static const Color errorRed = Color(0xFFDC2626);
  static const Color errorBg = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFCA5A5);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [gradientStart, darkPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroPurpleGradient = LinearGradient(
    colors: [primary, darkPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroSuccessGradient = LinearGradient(
    colors: [successHero, successDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroExpiredGradient = LinearGradient(
    colors: [Color(0xFF525E75), Color(0xFF334155)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> get softCardShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.06),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get primaryButtonShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.30),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static BoxDecoration cardDecoration({
    Color color = Colors.white,
    Color? borderColor,
    double borderWidth = 1,
    double? radius,
    List<BoxShadow>? shadows,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular((radius ?? 22).r),
      border: Border.all(
        color: borderColor ?? cardBorder,
        width: borderWidth,
      ),
      boxShadow: shadows ?? softCardShadow,
    );
  }
}

/// Light v2 header with 42x42 rounded back button (radius 15), 20/600 title, 12 subtitle.
class AttendanceV2Header extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;

  const AttendanceV2Header({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
      child: Row(
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15.r),
            child: InkWell(
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(15.r),
              child: Container(
                width: 42.w,
                height: 42.w,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15.r),
                  border: Border.all(color: AttendanceV2Theme.cardBorder),
                  boxShadow: AttendanceV2Theme.softCardShadow,
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 17.sp,
                  color: AttendanceV2Theme.textPrimary,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w600,
                    color: AttendanceV2Theme.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w400,
                      color: AttendanceV2Theme.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Gradient primary button: #8A63FF -> #5B3FD9, radius 18, height 52, soft purple shadow.
class AttendanceV2PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;
  final IconData? leadingIcon;

  const AttendanceV2PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.leadingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: enabled ? 1.0 : 0.55,
      child: Container(
        height: 52.h,
        decoration: BoxDecoration(
          gradient: AttendanceV2Theme.primaryGradient,
          borderRadius: BorderRadius.circular(18.r),
          boxShadow: enabled ? AttendanceV2Theme.primaryButtonShadow : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18.r),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(18.r),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(leadingIcon, color: Colors.white, size: 18.sp),
                      SizedBox(width: 8.w),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.5.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      SizedBox(width: 8.w),
                      Icon(trailingIcon, color: Colors.white, size: 18.sp),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outline button: white, 1.5px #7B52F7 border, purple text, radius 18.
class AttendanceV2OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  const AttendanceV2OutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height.h,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AttendanceV2Theme.primary,
          side: const BorderSide(
            color: AttendanceV2Theme.primary,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18.r),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18.sp, color: AttendanceV2Theme.primary),
              SizedBox(width: 8.w),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: AttendanceV2Theme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White bottom action bar with top radius 26.
class AttendanceV2BottomBar extends StatelessWidget {
  final Widget child;

  const AttendanceV2BottomBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        boxShadow: [
          BoxShadow(
            color: AttendanceV2Theme.textPrimary.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: child,
      ),
    );
  }
}

/// Subtle slide + fade entrance animation respecting MediaQuery.disableAnimations.
class AttendanceV2Entrance extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const AttendanceV2Entrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  @override
  State<AttendanceV2Entrance> createState() => _AttendanceV2EntranceState();
}

class _AttendanceV2EntranceState extends State<AttendanceV2Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

    if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      Future.delayed(widget.delay, () {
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
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}

/// Animated circular ring showing remaining days inside hero cards.
class AttendanceV2RingIndicator extends StatelessWidget {
  final int days;
  final int maxDays;
  final String unitLabel;

  const AttendanceV2RingIndicator({
    super.key,
    required this.days,
    this.maxDays = 7,
    this.unitLabel = 'days',
  });

  @override
  Widget build(BuildContext context) {
    final targetProgress =
        maxDays > 0 ? (days / maxDays).clamp(0.0, 1.0) : 0.0;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: disableAnim ? targetProgress : 0.0,
        end: targetProgress,
      ),
      duration: disableAnim
          ? Duration.zero
          : const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          width: 70.w,
          height: 70.w,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 70.w,
                height: 70.w,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 5.5,
                  backgroundColor: Colors.white.withValues(alpha: 0.24),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$days',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w600,
                      height: 1.0,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    unitLabel,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

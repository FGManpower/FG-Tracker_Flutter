import 'dart:math' as math;
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ComingSoonFeatureItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;

  const ComingSoonFeatureItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.iconColor = const Color(0xFF704AFA),
  });
}

class ComingSoonTopBar extends StatelessWidget {
  final String title;

  const ComingSoonTopBar({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: context.l10n.common_back,
          child: AppBackButton(onTap: () => Navigator.maybePop(context)),
        ),
        SizedBox(width: 12.w),
        Container(
          height: 42.w,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13.r),
            boxShadow: [
              BoxShadow(
                color: const Color.fromRGBO(16, 16, 64, 0.10),
                blurRadius: 12.r,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w600,
              fontFamily: FontFamily.interSemiBold,
              color: AppColors.darkText,
            ),
          ),
        ),
      ],
    );
  }
}

class ComingSoonBottomCard extends StatelessWidget {
  final Animation<double>? chipPulseAnimation;
  final String description;
  final List<ComingSoonFeatureItem> features;

  const ComingSoonBottomCard({
    super.key,
    this.chipPulseAnimation,
    required this.description,
    required this.features,
  });

  static const Color _purple = Color(0xFF704AFA);
  static const Color _chipBg = AppColors.authIconBgCircle;
  static const Color _titleNavy = AppColors.darkText;
  static const Color _descGrey = AppColors.primarySecondaryElementText;
  static const Color _tileBg = AppColors.primarySecondaryBackground;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: const Color.fromRGBO(16, 16, 64, 0.14),
            blurRadius: 28.r,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 16.h,
        left: 14.w,
        right: 14.w,
        bottom: 14.h,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildComingSoonChip(context),
          SizedBox(height: 7.h),
          Text(
            context.l10n.common_comingSoon,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              fontFamily: FontFamily.interExtraBold,
              color: _titleNavy,
              height: 1.2,
            ),
          ),
          SizedBox(height: 6.h),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 270.w),
            child: Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w400,
                fontFamily: FontFamily.interRegular,
                color: _descGrey,
                height: 1.45,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              for (int i = 0; i < features.length; i++) ...[
                if (i > 0) SizedBox(width: 8.w),
                Expanded(child: _FeatureTile(item: features[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComingSoonChip(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.5.h),
      decoration: BoxDecoration(
        color: _chipBg,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildPulsingDot(),
          SizedBox(width: 6.w),
          Text(
            context.l10n.common_comingSoon.toUpperCase(),
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              fontFamily: FontFamily.interBold,
              letterSpacing: 1.0,
              color: _purple,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulsingDot() {
    if (chipPulseAnimation == null) {
      return Container(
        width: 6.w,
        height: 6.w,
        decoration: const BoxDecoration(
          color: _purple,
          shape: BoxShape.circle,
        ),
      );
    }

    return AnimatedBuilder(
      animation: chipPulseAnimation!,
      builder: (context, child) {
        final double t = chipPulseAnimation!.value;
        final double s = 0.5 - 0.5 * math.cos(t * 2 * math.pi);
        final double scale = 1.0 + s * 0.45;
        final double opacity = 1.0 - s * 0.55;

        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity,
            child: child,
          ),
        );
      },
      child: Container(
        width: 6.w,
        height: 6.w,
        decoration: const BoxDecoration(
          color: _purple,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final ComingSoonFeatureItem item;

  const _FeatureTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ComingSoonBottomCard._tileBg,
        borderRadius: BorderRadius.circular(14.r),
      ),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34.w,
            height: 34.w,
            decoration: BoxDecoration(
              color: ComingSoonBottomCard._chipBg,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Center(
              child: Icon(
                item.icon,
                size: 18.w,
                color: item.iconColor,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    fontFamily: FontFamily.interBold,
                    color: ComingSoonBottomCard._titleNavy,
                  ),
                ),
                SizedBox(height: 1.5.h),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w400,
                    fontFamily: FontFamily.interRegular,
                    color: ComingSoonBottomCard._descGrey,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

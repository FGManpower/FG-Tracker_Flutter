import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/app/modules/PackagePricing/widgets/package_common_widgets.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/l10n/l10n.dart';

/// One module on the Packages & Pricing screen.
/// Renders as a compact gradient Spotlight card when [isFeatured] is true,
/// or as a space-efficient 2-column Bento grid tile when [isFeatured] is false.
class PackageCard extends StatelessWidget {
  final PackageItem item;
  final VoidCallback? onTap;
  final bool isFeatured;

  const PackageCard({
    super.key,
    required this.item,
    this.onTap,
    this.isFeatured = false,
  });

  bool get _isEnabled =>
      item.isAvailable ||
      item.moduleKey == PackageModuleKey.attendance ||
      item.moduleKey == PackageModuleKey.bannerAds ||
      item.moduleKey == PackageModuleKey.safeZoneRoute;

  @override
  Widget build(BuildContext context) {
    final style =
        PackageModuleStyle.of(item.moduleKey, hexColor: item.themeColor);
    final semanticsLabel = [
      item.title,
      if (item.tagline != null) item.tagline!,
      _isEnabled
          ? context.l10n.package_viewPlans
          : context.l10n.common_comingSoon,
    ].join('. ');

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Opacity(
        opacity: _isEnabled ? 1 : 0.6,
        child: isFeatured
            ? _buildFeaturedHero(style)
            : _buildBentoTile(style),
      ),
    );
  }

  Widget _buildFeaturedHero(PackageModuleStyle style) {
    final deepAccent =
        Color.lerp(style.color, const Color(0xFF121026), 0.38) ?? style.color;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [deepAccent, style.color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: style.color.withValues(alpha: 0.24),
            offset: const Offset(0, 8),
            blurRadius: 18,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20.r),
          child: Stack(
            children: [
              Positioned(
                right: -24.w,
                top: -24.h,
                child: Container(
                  width: 96.w,
                  height: 96.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(14.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40.r,
                          height: 40.r,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Icon(
                            style.icon,
                            color: Colors.white,
                            size: 21.sp,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.5.sp,
                              height: 1.15,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 9.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            item.badge ?? 'Featured',
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.tagline != null) ...[
                      SizedBox(height: 8.h),
                      Text(
                        item.tagline!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          height: 1.3,
                          fontFamily: FontFamily.interRegular,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                    if (item.highlights.isNotEmpty) ...[
                      SizedBox(height: 8.h),
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.h,
                        children: item.highlights
                            .take(2)
                            .map(
                              (h) => Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Text(
                                  h,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontFamily: FontFamily.interMedium,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    SizedBox(height: 10.h),
                    Container(
                      width: double.infinity,
                      height: 36.h.clamp(34.0, 42.0),
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11.r),
                      ),
                      child: Row(
                        children: [
                          Text(
                            _isEnabled
                                ? appL10n.package_viewPlans
                                : appL10n.common_comingSoon,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: style.color,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16.sp,
                            color: style.color,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBentoTile(PackageModuleStyle style) {
    final activeColor = _isEnabled ? style.color : PackageUi.textSecondary;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: style.color.withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: style.color.withValues(alpha: 0.06),
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18.r),
          child: Stack(
            children: [
              Positioned(
                top: -18.h,
                right: -18.w,
                child: Container(
                  width: 64.w,
                  height: 64.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: style.color.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(12.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PackageModuleIcon(
                          style: style,
                          iconUrl: item.iconUrl,
                          size: 38.r,
                        ),
                        const Spacer(),
                        if (item.badge != null)
                          Flexible(
                            child: PackagePill(
                              text: item.badge!,
                              color: style.color,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        height: 1.18,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: PackageUi.text,
                      ),
                    ),
                    if (item.tagline != null) ...[
                      SizedBox(height: 4.h),
                      Expanded(
                        child: Text(
                          item.tagline!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.sp,
                            height: 1.28,
                            fontFamily: FontFamily.interRegular,
                            color: PackageUi.textSecondary,
                          ),
                        ),
                      ),
                    ] else
                      const Spacer(),
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isEnabled
                                ? appL10n.package_viewPlans
                                : appL10n.common_comingSoon,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: activeColor,
                            ),
                          ),
                        ),
                        Container(
                          width: 24.w,
                          height: 24.w,
                          decoration: BoxDecoration(
                            color: activeColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isEnabled
                                ? Icons.arrow_forward_rounded
                                : Icons.schedule_rounded,
                            size: 13.sp,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

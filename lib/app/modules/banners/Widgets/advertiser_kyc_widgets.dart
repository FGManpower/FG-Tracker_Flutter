import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Shared palette for the Advertiser Verification (KYC) flow,
/// combining the app's primary theme color with the high-contrast light surface.
class KycColors {
  KycColors._();

  static const Color primary = AppColors.primaryDarkblue;
  static const Color darkInk = Color(0xFF121026);
  static const Color muted = Color(0xFF5B5873);
  static const Color border = Color(0xFFE7E5F0);
  static const Color radioUnselected = Color(0xFFB9B5CC);
  static const Color selectedBg = Color(0xFFF5F3FF);
  static const Color chipBg = Color(0xFFF2F1F7);
  static const Color chipText = Color(0xFF4A4762);
  static const Color disabledBg = Color(0xFFECEAF4);
  static const Color upcomingText = Color(0xFF8A87A0);
  static const Color otpBorder = Color(0xFFDDDAEC);
  static const Color uploadDash = Color(0xFFA79BF2);
  static const Color uploadBg = Color(0xFFF7F5FF);
  static const Color fileCardBg = Color(0xFFFAFAFD);
  static const Color pdfBadgeBg = Color(0xFFFDECEC);
  static const Color successText = Color(0xFF0F7B4A);
  static const Color successBg = Color(0xFFE3F4EB);
  static const Color warningText = Color(0xFF8A5A00);
  static const Color warningBg = Color(0xFFFFF3D6);
  static const Color error = Color(0xFFB42318);
}

/// Static Indian GST state/UT code map for pure-UI preview chips.
const Map<String, String> kGstStateNames = {
  '01': 'Jammu & Kashmir',
  '02': 'Himachal Pradesh',
  '03': 'Punjab',
  '04': 'Chandigarh',
  '05': 'Uttarakhand',
  '06': 'Haryana',
  '07': 'Delhi',
  '08': 'Rajasthan',
  '09': 'Uttar Pradesh',
  '10': 'Bihar',
  '11': 'Sikkim',
  '12': 'Arunachal Pradesh',
  '13': 'Nagaland',
  '14': 'Manipur',
  '15': 'Mizoram',
  '16': 'Tripura',
  '17': 'Meghalaya',
  '18': 'Assam',
  '19': 'West Bengal',
  '20': 'Jharkhand',
  '21': 'Odisha',
  '22': 'Chhattisgarh',
  '23': 'Madhya Pradesh',
  '24': 'Gujarat',
  '25': 'Daman & Diu',
  '26': 'Dadra & Nagar Haveli',
  '27': 'Maharashtra',
  '28': 'Andhra Pradesh (Old)',
  '29': 'Karnataka',
  '30': 'Goa',
  '31': 'Lakshadweep',
  '32': 'Kerala',
  '33': 'Tamil Nadu',
  '34': 'Puducherry',
  '35': 'Andaman & Nicobar',
  '36': 'Telangana',
  '37': 'Andhra Pradesh',
  '38': 'Ladakh',
  '97': 'Other Territory',
  '99': 'Centre Jurisdiction',
};

/// Pure-UI GSTIN preview derived from the current text input.
class GstinPreviewData {
  final String? stateChip;
  final String? panChip;
  final int length;

  const GstinPreviewData({
    required this.stateChip,
    required this.panChip,
    required this.length,
  });

  factory GstinPreviewData.fromText(String raw) {
    final text = raw.trim().toUpperCase();
    String? stateChip;
    if (text.length >= 2) {
      final code = text.substring(0, 2);
      final name = kGstStateNames[code];
      stateChip = name != null ? '$code · $name' : 'Code $code';
    }
    String? panChip;
    if (text.length >= 12) {
      panChip = 'PAN ${text.substring(2, 12)}';
    }
    return GstinPreviewData(
      stateChip: stateChip,
      panChip: panChip,
      length: text.length,
    );
  }
}

/// Formats up to 12 Aadhaar digits visually as `XXXX XXXX XXXX`.
class AadhaarNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > 12 ? digits.substring(0, 12) : digits;
    final buffer = StringBuffer();
    for (int i = 0; i < clipped.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(clipped[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Bordered list card allowing switching between Business and Politician KYC.
class KycSourceSelectorCard extends StatelessWidget {
  final String selectedTab;
  final ValueChanged<String> onSelect;

  const KycSourceSelectorCard({
    super.key,
    required this.selectedTab,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: KycColors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SourceRow(
            selected: selectedTab == 'business',
            title: context.l10n.banner_businessOrBrand,
            subtitle: context.l10n.banner_instantCheckGstin,
            tagLabel: context.l10n.banner_approx5Sec,
            tagTextColor: KycColors.successText,
            tagBgColor: KycColors.successBg,
            onTap: () => onSelect('business'),
          ),
          const Divider(height: 1, thickness: 1, color: KycColors.border),
          _SourceRow(
            selected: selectedTab == 'politician',
            title: context.l10n.banner_politicianOrParty,
            subtitle: context.l10n.banner_aadhaarOtpMcmc,
            tagLabel: context.l10n.banner_reviewTag,
            tagTextColor: KycColors.warningText,
            tagBgColor: KycColors.warningBg,
            onTap: () => onSelect('politician'),
          ),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final String tagLabel;
  final Color tagTextColor;
  final Color tagBgColor;
  final VoidCallback onTap;

  const _SourceRow({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.tagLabel,
    required this.tagTextColor,
    required this.tagBgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radioSize = 20.w.clamp(18.0, 22.0);
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: BoxConstraints(minHeight: 58.h.clamp(54.0, 66.0)),
        color: selected ? KycColors.selectedBg : Colors.white,
        padding: EdgeInsets.symmetric(
          horizontal: 14.w.clamp(12.0, 18.0),
          vertical: 12.h.clamp(10.0, 14.0),
        ),
        child: Row(
          children: [
            Container(
              width: radioSize,
              height: radioSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(
                  color: selected
                      ? KycColors.primary
                      : KycColors.radioUnselected,
                  width: selected ? 6 : 2,
                ),
              ),
            ),
            SizedBox(width: 12.w.clamp(10.0, 16.0)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5.sp.clamp(13.5, 16.0),
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: KycColors.darkInk,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.sp.clamp(11.0, 13.0),
                      fontFamily: FontFamily.interRegular,
                      color: KycColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: tagBgColor,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                tagLabel,
                style: TextStyle(
                  fontSize: 11.sp.clamp(10.0, 12.0),
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: tagTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum KycTimelineStatus { done, current, upcoming }

/// Vertical timeline step row with 32px indicator circle and 2px connector.
class KycTimelineStep extends StatelessWidget {
  final int stepNumber;
  final KycTimelineStatus status;
  final String title;
  final String? description;
  final bool isLast;
  final Widget? child;

  const KycTimelineStep({
    super.key,
    required this.stepNumber,
    required this.status,
    required this.title,
    this.description,
    this.isLast = false,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isUpcoming = status == KycTimelineStatus.upcoming;
    final lineColor = status == KycTimelineStatus.done
        ? KycColors.successText
        : KycColors.border;
    final circleSize = 28.w.clamp(26.0, 32.0);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: circleSize,
            child: Column(
              children: [
                _buildCircle(circleSize),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: EdgeInsets.symmetric(vertical: 4.h),
                      color: lineColor,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 12.w.clamp(10.0, 14.0)),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 3.h),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5.sp.clamp(13.5, 16.0),
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: isUpcoming
                          ? KycColors.upcomingText
                          : KycColors.darkInk,
                    ),
                  ),
                  if (description != null && description!.isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Text(
                      description!,
                      style: TextStyle(
                        fontSize: 12.sp.clamp(11.0, 13.0),
                        height: 1.35,
                        fontFamily: FontFamily.interRegular,
                        color: isUpcoming
                            ? KycColors.upcomingText
                            : KycColors.muted,
                      ),
                    ),
                  ],
                  if (child != null) ...[
                    SizedBox(height: 12.h),
                    child!,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircle(double size) {
    switch (status) {
      case KycTimelineStatus.done:
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: KycColors.successText,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            color: Colors.white,
            size: 16.sp.clamp(14.0, 18.0),
          ),
        );
      case KycTimelineStatus.current:
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: KycColors.primary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '$stepNumber',
            style: TextStyle(
              fontSize: 13.sp.clamp(12.0, 14.0),
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        );
      case KycTimelineStatus.upcoming:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: KycColors.border, width: 2),
          ),
          alignment: Alignment.center,
          child: Text(
            '$stepNumber',
            style: TextStyle(
              fontSize: 13.sp.clamp(12.0, 14.0),
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: KycColors.upcomingText,
            ),
          ),
        );
    }
  }
}

/// Dashed upload container for picking the MCMC certificate.
class KycDashedUploadBox extends StatelessWidget {
  final VoidCallback? onTap;

  const KycDashedUploadBox({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: CustomPaint(
        painter: _DashedRRectPainter(
          color: KycColors.uploadDash,
          strokeWidth: 1.5,
          radius: 14.r,
        ),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: KycColors.uploadBg,
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_upload_outlined,
                size: 24.sp.clamp(22.0, 28.0),
                color: KycColors.primary,
              ),
              SizedBox(height: 6.h),
              Text(
                context.l10n.banner_uploadCertificate,
                style: TextStyle(
                  fontSize: 13.5.sp.clamp(12.5, 14.5),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: KycColors.primary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                context.l10n.banner_allowedFileTypes,
                style: TextStyle(
                  fontSize: 11.5.sp.clamp(10.5, 12.5),
                  fontFamily: FontFamily.interRegular,
                  color: KycColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;

  _DashedRRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashWidth = 6.0;
    const dashGap = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radius != radius;
}

/// Selected MCMC file card with type badge, filename, indeterminate upload bar,
/// and tap-to-replace trigger.
class KycSelectedFileCard extends StatelessWidget {
  final String fileName;
  final bool uploading;
  final VoidCallback? onReplaceTap;

  const KycSelectedFileCard({
    super.key,
    required this.fileName,
    required this.uploading,
    this.onReplaceTap,
  });

  bool get _isPdf => fileName.toLowerCase().endsWith('.pdf');

  @override
  Widget build(BuildContext context) {
    final badgeSize = 38.w.clamp(34.0, 42.0);
    return InkWell(
      onTap: uploading ? null : onReplaceTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: KycColors.fileCardBg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: KycColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: _isPdf ? KycColors.pdfBadgeBg : KycColors.selectedBg,
                borderRadius: BorderRadius.circular(10.r),
              ),
              alignment: Alignment.center,
              child: Text(
                _isPdf ? 'PDF' : 'IMG',
                style: TextStyle(
                  fontSize: 10.5.sp.clamp(10.0, 12.0),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: _isPdf ? KycColors.error : KycColors.primary,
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
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.sp.clamp(12.0, 14.0),
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: KycColors.darkInk,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4.r),
                    child: uploading
                        ? const LinearProgressIndicator(
                            minHeight: 4,
                            backgroundColor: KycColors.border,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              KycColors.primary,
                            ),
                          )
                        : const LinearProgressIndicator(
                            value: 1,
                            minHeight: 4,
                            backgroundColor: KycColors.border,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              KycColors.primary,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pinned bottom pill CTA button (height 58, radius 29).
class KycBottomPillButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final bool loading;
  final VoidCallback? onPressed;

  const KycBottomPillButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isInteractive = enabled && !loading && onPressed != null;
    final showCircle = enabled || loading;
    final btnHeight = 52.h.clamp(48.0, 58.0);
    final circleSize = 38.w.clamp(34.0, 44.0);

    return SizedBox(
      width: double.infinity,
      height: btnHeight,
      child: Material(
        color: showCircle ? KycColors.darkInk : KycColors.disabledBg,
        borderRadius: BorderRadius.circular(29.r),
        child: InkWell(
          onTap: isInteractive ? onPressed : null,
          borderRadius: BorderRadius.circular(29.r),
          child: Padding(
            padding: EdgeInsets.only(left: 20.w, right: 7.w),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    textAlign: showCircle ? TextAlign.left : TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5.sp.clamp(13.5, 16.0),
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: showCircle ? Colors.white : KycColors.muted,
                    ),
                  ),
                ),
                if (showCircle)
                  Container(
                    width: circleSize,
                    height: circleSize,
                    decoration: const BoxDecoration(
                      color: KycColors.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: loading
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 18.sp.clamp(17.0, 20.0),
                          ),
                  )
                else
                  SizedBox(width: 13.w),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

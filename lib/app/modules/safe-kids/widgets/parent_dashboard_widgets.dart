import 'package:flutter/material.dart';

class KsColors {
  KsColors._();

  static const Color primary = Color(0xFF6C4CE0);
  static const Color primaryDeep = Color(0xFF5734D2);
  static const Color primaryTint = Color(0xFFF0EBFF);

  static const Color dark = Color(0xFF1B1A33);
  static const Color body = Color(0xFF4A4862);
  static const Color muted = Color(0xFF85839B);
  static const Color faint = Color(0xFFA9A7BC);

  static const Color background = Color(0xFFF5F4FA);
  static const Color card = Colors.white;
  static const Color border = Color(0xFFEDEBF4);
  static const Color fieldBg = Color(0xFFF6F5FB);

  static const Color green = Color(0xFF12A66C);
  static const Color greenSoft = Color(0xFFE8F8F0);
  static const Color greenBorder = Color(0xFFCCEBDC);
  static const Color red = Color(0xFFE4403F);
  static const Color amber = Color(0xFFF0A32C);
  static const Color amberSoft = Color(0xFFFDF3E3);
  static const Color indigo = Color(0xFF5C5AD8);
  static const Color violet = Color(0xFF8B5CF6);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF8259F5), Color(0xFF5A34D4)],
  );

  static const LinearGradient tabTileGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8A6BF8), Color(0xFF6140E2)],
  );

  static const double rCard = 20;
  static const double rInner = 16;

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.03),
      blurRadius: 14,
      offset: const Offset(0, 5),
    ),
  ];
}

class KsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const KsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = KsColors.rCard,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: KsColors.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: KsColors.border),
        boxShadow: KsColors.cardShadow,
      ),
      child: child,
    );
  }
}

class KsPill extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;
  final Color? borderColor;
  final IconData? icon;
  final bool showDot;
  final double fontSize;

  const KsPill({
    super.key,
    required this.text,
    this.color = KsColors.green,
    this.background = KsColors.greenSoft,
    this.borderColor,
    this.icon,
    this.showDot = false,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              height: 6,
              width: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class KsSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final double fontSize;

  const KsSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    this.fontSize = 13.5,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: fontSize + 2, color: KsColors.dark),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: KsColors.dark,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class KsStatusRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData? valueIcon;
  final bool showDivider;

  const KsStatusRow({
    super.key,
    required this.label,
    required this.value,
    this.valueIcon,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: KsColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: KsColors.body,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                    if (valueIcon != null) ...[
                      const SizedBox(width: 6),
                      Icon(valueIcon, size: 14, color: KsColors.green),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: KsColors.border),
      ],
    );
  }
}

class KsNoticeStrip extends StatelessWidget {
  final String text;
  final double fontSize;

  const KsNoticeStrip({super.key, required this.text, this.fontSize = 10.5});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.warning_amber_rounded,
          size: fontSize + 3,
          color: KsColors.amber,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: KsColors.body,
              fontSize: fontSize,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

/// Chhota footnote text.
class KsFootnote extends StatelessWidget {
  final String text;
  final IconData? icon;

  const KsFootnote({super.key, required this.text, this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: KsColors.faint),
          const SizedBox(width: 5),
        ],
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: KsColors.body,
              fontSize: 10,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────── buttons
/// Filled brand button (Start / Stop Session etc).
class KsPrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  const KsPrimaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? KsColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

/// Outlined secondary button.
class KsGhostButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const KsGhostButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 15, color: KsColors.primary),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: KsColors.primary,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          side: const BorderSide(color: KsColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

/// Chhota circular icon button.
class KsCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color background;
  final Color? borderColor;

  const KsCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 32,
    this.background = Colors.white,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: CircleBorder(
        side: BorderSide(color: borderColor ?? KsColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: size,
          width: size,
          child: Icon(
            icon,
            size: size * 0.52,
            color: KsColors.primary,
          ),
        ),
      ),
    );
  }
}

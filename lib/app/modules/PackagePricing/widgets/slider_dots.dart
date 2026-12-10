import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Centered animated page dots for the Packages & Pricing slider.
class SliderDots extends StatelessWidget {
  final List<PackageItem> items;
  final int activeIndex;
  final Color activeColor;
  final ValueChanged<int> onDotTap;

  const SliderDots({
    super.key,
    required this.items,
    required this.activeIndex,
    required this.activeColor,
    required this.onDotTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(items.length, (i) {
          final isActive = i == activeIndex;
          return Semantics(
            button: true,
            label: context.l10n.pkg_goToModule(items[i].title),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onDotTap(i),
              child: SizedBox(
                width: isActive ? 36 : 28,
                height: 28,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: const Cubic(0.2, 0.8, 0.2, 1),
                    width: isActive ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isActive
                          ? activeColor
                          : const Color(0xFFD6D2E6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

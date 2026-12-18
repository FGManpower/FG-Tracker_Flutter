import 'package:flutter/material.dart';

import 'parent_dashboard_widgets.dart';

/// Placeholder layout used while the initial members request is in progress.
class KsDashboardSkeleton extends StatelessWidget {
  const KsDashboardSkeleton({super.key});

  Widget _block({
    required double width,
    required double height,
    double radius = 10,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFEAE8F0),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(18),
              ),
              boxShadow: KsColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _block(width: 32, height: 32, radius: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _block(width: 150, height: 14),
                          const SizedBox(height: 7),
                          _block(width: 120, height: 10),
                        ],
                      ),
                    ),
                    _block(width: 72, height: 24, radius: 20),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _block(width: 170, height: 38, radius: 20),
                    const Spacer(),
                    _block(width: 94, height: 38, radius: 20),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              color: Colors.white,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(
                  4,
                      (_) => Column(
                    children: [
                      _block(width: 40, height: 40, radius: 13),
                      const SizedBox(height: 7),
                      _block(width: 54, height: 9),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _block(
                    width: double.infinity,
                    height: 228,
                    radius: KsColors.rCard,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(KsColors.rCard),
                      border: Border.all(color: KsColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _block(width: 185, height: 14),
                        const SizedBox(height: 18),
                        _block(width: 105, height: 28, radius: 9),
                        const SizedBox(height: 20),
                        _block(width: double.infinity, height: 12),
                        const SizedBox(height: 14),
                        _block(width: double.infinity, height: 12),
                        const SizedBox(height: 14),
                        _block(width: 230, height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

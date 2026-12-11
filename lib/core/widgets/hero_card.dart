import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The vivid violet card from the reference, with two slimmer cards peeking out
/// above it to suggest a stack.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  static const double _peek = 16;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 30,
          right: 30,
          top: 0,
          height: 48,
          child: _layer(AppColors.violet.withValues(alpha: 0.28)),
        ),
        Positioned(
          left: 16,
          right: 16,
          top: _peek / 2,
          height: 48,
          child: _layer(AppColors.violet.withValues(alpha: 0.55)),
        ),
        Padding(
          padding: const EdgeInsets.only(top: _peek),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.violetDeep.withValues(alpha: 0.32),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                children: [
                  // Soft "shine" discs, as on the card in the reference.
                  Positioned(right: -40, top: -50, child: _disc(190, 0.10)),
                  Positioned(left: -60, bottom: -90, child: _disc(200, 0.07)),
                  Padding(
                    padding: padding,
                    // Always span the full width, even if the content is narrow.
                    child: SizedBox(width: double.infinity, child: child),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _layer(Color color) => DecoratedBox(
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(26)),
      );

  static Widget _disc(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );
}

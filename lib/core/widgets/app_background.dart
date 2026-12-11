import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The lavender canvas every screen sits on. Opaque on purpose, so page
/// transitions never show the previous screen through a transparent scaffold.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.canvasGradient),
      child: child,
    );
  }
}

/// Keeps content phone-width on tablets, desktop and web, and caps text
/// scaling so dense numeric columns can't overflow at extreme accessibility sizes.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  static const double maxWidth = 520;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: 0.9,
            maxScaleFactor: 1.25,
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}

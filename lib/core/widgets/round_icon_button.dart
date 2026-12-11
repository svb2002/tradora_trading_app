import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The soft white rounded-square icon button from the reference header.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 44,
    this.background = AppColors.surface,
    this.foreground = AppColors.ink,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(size * 0.34),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                borderRadius: BorderRadius.circular(size * 0.34),
                child: SizedBox.square(
                  dimension: size,
                  child: Icon(icon, size: size * 0.5, color: foreground),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

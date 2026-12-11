import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Text styles shared by the data-dense screens.
///
/// Every number that can change uses **tabular figures** so digits keep a fixed
/// width: a ticking price never makes its neighbours jitter sideways.
abstract final class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle number(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.ink,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.2,
        letterSpacing: -0.1,
        fontFeatures: _tabular,
      );

  static TextStyle label(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.inkSoft,
  }) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color, height: 1.25);

  static TextStyle title(
    double size, {
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w700,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.15,
        letterSpacing: -0.4,
      );
}

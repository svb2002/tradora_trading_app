import 'package:flutter/material.dart';

/// Palette sampled from the "Banking App" reference: lavender canvas, a vivid
/// violet hero card, a warm yellow call-to-action and a near-black pill nav.
/// Green / red are reserved for price direction and buy / sell semantics.
abstract final class AppColors {
  // Brand
  static const violet = Color(0xFF7B5CF5);
  static const violetDeep = Color(0xFF5A3ED8);
  static const violetTint = Color(0xFFEDE8FF);
  static const yellow = Color(0xFFFFC83D);
  static const yellowTint = Color(0xFFFFF1CC);

  // Canvas
  static const canvasTop = Color(0xFFE3D9FF);
  static const canvasMid = Color(0xFFF0EBFF);
  static const canvasBottom = Color(0xFFF8F6FF);
  static const surface = Colors.white;
  static const hairline = Color(0xFFEAE5F8);

  // Ink
  static const ink = Color(0xFF17151F);
  static const inkSoft = Color(0xFF6E6A80);
  static const inkFaint = Color(0xFFA29EB3);
  static const navDark = Color(0xFF1B1A26);

  // Market semantics (tuned for ≥4.5:1 text contrast on white)
  static const gain = Color(0xFF0B9A5F);
  static const gainTint = Color(0xFFE2F6EC);
  static const loss = Color(0xFFE0284F);
  static const lossTint = Color(0xFFFDE7EC);

  // Semantic colours for text on the violet hero card
  static const gainOnDark = Color(0xFF7CF2B8);
  static const lossOnDark = Color(0xFFFFA3B5);

  static const canvasGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [canvasTop, canvasMid, canvasBottom],
    stops: [0, 0.35, 1],
  );

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8A6DFA), violet, violetDeep],
    stops: [0, 0.45, 1],
  );
}

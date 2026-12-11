import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../domain/instrument.dart';

/// Round monogram for a stock, tinted per symbol so rows are easy to tell apart
/// at a glance in a dense list.
class StockAvatar extends StatelessWidget {
  const StockAvatar({super.key, required this.symbol, this.size = 42});

  final String symbol;
  final double size;

  static const List<({Color background, Color foreground})> _palette = [
    (background: Color(0xFFEDE8FF), foreground: Color(0xFF6B4DE6)),
    (background: Color(0xFFFFF1CC), foreground: Color(0xFF946400)),
    (background: Color(0xFFDDF6EA), foreground: Color(0xFF0B8A55)),
    (background: Color(0xFFFFE3E9), foreground: Color(0xFFC72C52)),
    (background: Color(0xFFDDEBFF), foreground: Color(0xFF2F6FDB)),
  ];

  @override
  Widget build(BuildContext context) {
    final index = Instruments.indexOf(symbol);
    final colors = _palette[(index < 0 ? 0 : index) % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.background, shape: BoxShape.circle),
      child: Text(
        symbol.substring(0, symbol.length < 2 ? symbol.length : 2),
        style: AppText.title(size * 0.31, color: colors.foreground, weight: FontWeight.w800),
      ),
    );
  }
}

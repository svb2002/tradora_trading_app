import 'package:flutter/material.dart';

import '../../../../core/money/formatting.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

/// "▲ +4.35 (+0.35%)". Direction is conveyed by arrow *and* colour so it
/// doesn't rely on red/green vision alone.
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({
    super.key,
    required this.change,
    required this.percent,
    this.fontSize = 12.5,
    this.onDark = false,
    this.showRupee = false,
  });

  final Money change;
  final Percent percent;
  final double fontSize;
  final bool onDark;
  final bool showRupee;

  @override
  Widget build(BuildContext context) {
    final color = colorFor(change, onDark: onDark);
    final icon = change.isPositive
        ? Icons.arrow_drop_up_rounded
        : change.isNegative
            ? Icons.arrow_drop_down_rounded
            : Icons.remove_rounded;
    final amount = change.format(signed: true, symbol: showRupee);
    final text = '$amount (${percent.format()})';

    return Semantics(
      label: '${change.isNegative ? 'Down' : change.isPositive ? 'Up' : 'Unchanged'} '
          '${change.abs().format(symbol: false)} rupees, ${percent.format(signed: false).replaceAll('-', '')}',
      child: ExcludeSemantics(
        // Long values + large accessibility text must shrink, never overflow.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: fontSize + 6, color: color),
              Text(text, style: AppText.number(fontSize, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  /// Gain / loss / neutral colour for a signed amount.
  static Color colorFor(Money value, {bool onDark = false}) {
    if (value.isPositive) return onDark ? AppColors.gainOnDark : AppColors.gain;
    if (value.isNegative) return onDark ? AppColors.lossOnDark : AppColors.loss;
    return onDark ? Colors.white70 : AppColors.inkSoft;
  }
}

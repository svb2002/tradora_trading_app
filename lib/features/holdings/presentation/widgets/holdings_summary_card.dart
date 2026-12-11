import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/money/formatting.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/hero_card.dart';
import '../../../market/application/market_providers.dart';
import '../../../portfolio/domain/holding.dart';
import '../../domain/holdings_view.dart';

/// Aggregate P&L across all holdings.
///
/// Totals are computed from the *same* per-row [Valuation]s the list shows,
/// using exact integer money, so they equal the sum of the visible rows at every
/// frame. Recomputed once per frame via `board.updates`.
class HoldingsSummaryCard extends ConsumerWidget {
  const HoldingsSummaryCard({super.key, required this.holdings});

  final Iterable<Holding> holdings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(quoteBoardProvider);
    return HeroCard(
      child: ListenableBuilder(
        listenable: board.updates,
        builder: (context, _) {
          final summary = PortfolioSummary.from(
            holdings.map((h) => Valuation(h, board.latest(h.symbol).ltp)),
          );
          final pnlColor = summary.pnl.isNegative
              ? AppColors.lossOnDark
              : summary.pnl.isPositive
                  ? AppColors.gainOnDark
                  : Colors.white;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current value', style: AppText.label(14, weight: FontWeight.w600, color: Colors.white70)),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  summary.currentValue.format(),
                  key: const ValueKey('summary-current-value'),
                  style: AppText.number(36, weight: FontWeight.w800, color: Colors.white),
                ),
              ),
              const SizedBox(height: 18),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Total invested',
                      value: summary.invested.format(),
                      valueKey: const ValueKey('summary-invested'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Stat(
                      label: 'Total P&L',
                      value: summary.pnl.format(signed: true),
                      detail: summary.pnlPercent.format(),
                      color: pnlColor,
                      alignEnd: true,
                      valueKey: const ValueKey('summary-pnl'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.detail,
    this.color = Colors.white,
    this.alignEnd = false,
    this.valueKey,
  });

  final String label;
  final String value;
  final String? detail;
  final Color color;
  final bool alignEnd;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label(12, color: Colors.white70)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, key: valueKey, style: AppText.number(17, weight: FontWeight.w800, color: color)),
        ),
        if (detail != null) ...[
          const SizedBox(height: 2),
          Text(detail!, style: AppText.number(13, weight: FontWeight.w700, color: color)),
        ],
      ],
    );
  }
}

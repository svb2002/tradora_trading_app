import 'package:flutter/material.dart';

import '../../../../core/money/formatting.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../market/presentation/widgets/change_badge.dart';
import '../../../market/presentation/widgets/live_quote_builder.dart';
import '../../../market/presentation/widgets/price_flash.dart';
import '../../../market/presentation/widgets/stock_avatar.dart';
import '../../../portfolio/domain/holding.dart';
import '../../domain/holdings_view.dart';

/// One position: symbol / quantity / average cost (static) and LTP / current
/// value / P&L (live). Only the live parts rebuild on a tick.
class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.holding, required this.onTap});

  /// Fixed so the list can animate rows between sort positions.
  static const double height = 120;

  final Holding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        radius: 22,
        onTap: onTap,
        child: LiveQuoteBuilder(
          symbol: holding.symbol,
          // The left-hand identity block never changes with price: built once.
          child: _Identity(holding: holding),
          builder: (context, quote, identity) {
            final valuation = Valuation(holding, quote.ltp);
            final pnlColor = ChangeBadge.colorFor(valuation.pnl);
            final band = valuation.pnl.isPositive
                ? AppColors.gainTint
                : valuation.pnl.isNegative
                    ? AppColors.lossTint
                    : AppColors.canvasBottom;
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: identity!),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Current value', style: AppText.label(11.5, color: AppColors.inkFaint)),
                        const SizedBox(height: 2),
                        Text(
                          valuation.currentValue.format(),
                          style: AppText.number(17, weight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: band, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Text('LTP', style: AppText.label(11.5, color: AppColors.inkSoft)),
                      const SizedBox(width: 6),
                      PriceFlash(
                        price: quote.ltp,
                        radius: 6,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          child: Text(quote.ltp.format(), style: AppText.number(13, weight: FontWeight.w700)),
                        ),
                      ),
                      const Spacer(),
                      Text('P&L ', style: AppText.label(11.5, color: AppColors.inkSoft)),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${valuation.pnl.format(signed: true)}  (${valuation.pnlPercent.format()})',
                            style: AppText.number(13, weight: FontWeight.w800, color: pnlColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.holding});

  final Holding holding;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StockAvatar(symbol: holding.symbol, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(holding.symbol, style: AppText.title(15.5, weight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(
                '${holding.quantity} qty • Avg ${holding.averageCost.format()}',
                style: AppText.number(12, weight: FontWeight.w500, color: AppColors.inkSoft),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

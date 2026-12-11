import 'package:flutter/material.dart';

import '../../../../core/money/formatting.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../domain/instrument.dart';
import 'change_badge.dart';
import 'live_quote_builder.dart';
import 'price_flash.dart';
import 'stock_avatar.dart';

/// One dense market row: symbol & name on the left, live LTP with a flash and
/// change / change % on the right. Shared by the Market and Watchlist screens.
///
/// Only [_LivePrice] is bound to the feed. The avatar, symbol and company name
/// are static, so a tick rebuilds one small column — not the row.
class QuoteRow extends StatelessWidget {
  const QuoteRow({
    super.key,
    required this.symbol,
    this.onTap,
    this.leading,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  /// Fixed width of the price column keeps the layout from shifting as digits change.
  static const double priceColumnWidth = 138;

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final instrument = Instruments.of(symbol);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            StockAvatar(symbol: symbol),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    symbol,
                    style: AppText.title(15.5, weight: FontWeight.w800),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    instrument.name,
                    style: AppText.label(12, color: AppColors.inkFaint),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _LivePrice(symbol: symbol),
            if (trailing != null) ...[const SizedBox(width: 6), trailing!],
          ],
        ),
      ),
    );
  }
}

class _LivePrice extends StatelessWidget {
  const _LivePrice({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return LiveQuoteBuilder(
      symbol: symbol,
      builder: (context, quote, _) {
        return SizedBox(
          width: QuoteRow.priceColumnWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              PriceFlash(
                price: quote.ltp,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(quote.ltp.format(), style: AppText.number(16.5, weight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(right: 2),
                child: ChangeBadge(change: quote.change, percent: quote.changePercent),
              ),
            ],
          ),
        );
      },
    );
  }
}

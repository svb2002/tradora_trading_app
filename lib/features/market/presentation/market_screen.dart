import 'package:flutter/material.dart';

import '../../../app/app_nav_bar.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/surface_card.dart';
import '../../ticket/presentation/ticket_screen.dart';
import '../domain/instrument.dart';
import 'widgets/feed_settings_sheet.dart';
import 'widgets/market_pulse_card.dart';
import 'widgets/quote_row.dart';

/// "Live prices": every stock, ticking. Rows are siblings in one card; each
/// row binds itself to its own symbol, so a tick repaints a single price cell.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stocks = Instruments.all;
    return ListView(
      padding: EdgeInsets.only(bottom: AppNavBar.reservedHeight(context)),
      children: [
        ScreenHeader(
          leading: const BrandAvatar(),
          title: 'Hello, Trader \u{1F44B}',
          subtitle: 'Ready to grow your money?',
          actions: [
            RoundIconButton(
              icon: Icons.tune_rounded,
              tooltip: 'Feed settings',
              onPressed: () => showFeedSettingsSheet(context),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: MarketPulseCard(),
        ),
        const SizedBox(height: 22),
        SectionLabel('Live prices', trailing: '${stocks.length} stocks'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < stocks.length; i++) ...[
                  QuoteRow(
                    key: ValueKey(stocks[i].symbol),
                    symbol: stocks[i].symbol,
                    onTap: () => TicketScreen.open(context, symbol: stocks[i].symbol),
                  ),
                  if (i < stocks.length - 1)
                    const Divider(indent: 70, endIndent: 16, color: AppColors.hairline),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

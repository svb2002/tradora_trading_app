import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/app_background.dart';
import '../features/holdings/presentation/holdings_screen.dart';
import '../features/market/presentation/market_screen.dart';
import '../features/orders/presentation/orders_screen.dart';
import '../features/watchlist/presentation/watchlist_screen.dart';
import 'app_nav_bar.dart';
import 'app_tab.dart';

/// Hosts the four tabs behind the floating navigation bar.
///
/// Only the visible tab is built. A hidden screen therefore holds no price
/// listeners and costs nothing per tick; when it is shown again it simply reads
/// the board's current prices, so it can never show data from "when you left".
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(selectedTabProvider);
    return AppBackground(
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                child: KeyedSubtree(
                  key: ValueKey(tab),
                  child: switch (tab) {
                    AppTab.market => const MarketScreen(),
                    AppTab.watchlist => const WatchlistScreen(),
                    AppTab.holdings => const HoldingsScreen(),
                    AppTab.orders => const OrdersScreen(),
                  },
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: AppNavBar.reservedHeight(context) + 8,
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00F8F6FF), Color(0xE6F8F6FF)],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppNavBar(
                selected: tab,
                onSelected: ref.read(selectedTabProvider.notifier).select,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

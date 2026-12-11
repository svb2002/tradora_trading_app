import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/market_feed.dart';
import '../data/mock_market_feed.dart';
import '../data/quote_board.dart';

/// The one and only price source. Starts ticking as soon as it is first read
/// and keeps running for the life of the app, independent of any screen.
final marketFeedProvider = Provider<MarketFeed>((ref) {
  final feed = MockMarketFeed()..start();
  ref.onDispose(feed.dispose);
  return feed;
});

/// What every widget reads prices from (see [QuoteBoard]).
final quoteBoardProvider = Provider<QuoteBoard>((ref) {
  final board = QuoteBoard(feed: ref.watch(marketFeedProvider))..startStats();
  ref.onDispose(board.dispose);
  return board;
});

/// Debug setting: current tick rate per stock.
final tickRateProvider = NotifierProvider<TickRateController, double>(TickRateController.new);

class TickRateController extends Notifier<double> {
  @override
  double build() => ref.read(marketFeedProvider).ticksPerSecondPerStock;

  void setRate(double ticksPerSecondPerStock) {
    final feed = ref.read(marketFeedProvider);
    feed.ticksPerSecondPerStock = ticksPerSecondPerStock;
    state = feed.ticksPerSecondPerStock;
  }
}

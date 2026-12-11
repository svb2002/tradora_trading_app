import 'dart:async';

import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/market_feed.dart';
import 'package:trading_app/features/market/domain/instrument.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// A feed the test drives by hand: `emit('TCS', Money.rupees(3100))`.
/// Ticks are delivered synchronously so assertions can follow immediately.
class FakeMarketFeed implements MarketFeed {
  FakeMarketFeed() {
    for (final instrument in Instruments.all) {
      _quotes[instrument.symbol] = instrument.openingQuote;
    }
  }

  final Map<String, Quote> _quotes = {};
  final StreamController<Tick> _controller = StreamController<Tick>.broadcast(sync: true);
  double _rate = 1;

  void emit(String symbol, Money price) {
    _quotes[symbol] = _quotes[symbol]!.withPrice(price);
    _controller.add(Tick(symbol, price));
  }

  @override
  List<Quote> get snapshot => List.unmodifiable(_quotes.values);

  @override
  Stream<Tick> get ticks => _controller.stream;

  @override
  double get ticksPerSecondPerStock => _rate;

  @override
  set ticksPerSecondPerStock(double value) => _rate = value;

  @override
  void start() {}

  @override
  void stop() {}

  @override
  void dispose() => _controller.close();
}

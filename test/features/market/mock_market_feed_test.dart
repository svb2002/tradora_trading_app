import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/domain/instrument.dart';
import 'package:trading_app/features/market/domain/quote.dart';

void main() {
  test('emits ticks at roughly the configured rate (Poisson average)', () async {
    final feed = MockMarketFeed(ticksPerSecondPerStock: 5, random: Random(42));
    var count = 0;
    feed.ticks.listen((_) => count++);

    // 60 simulated seconds in 25 ms pulses.
    for (var i = 0; i < 60 * 40; i++) {
      feed.advance(const Duration(milliseconds: 25));
    }
    await Future<void>.delayed(Duration.zero); // broadcast streams deliver on a microtask
    // Expected 5 × 10 stocks × 60 s = 3000; allow a generous statistical band.
    expect(count, inInclusiveRange(2800, 3200));
    feed.dispose();
  });

  test('every price stays on the ₹0.05 grid, positive, and inside the ±10% circuit band', () async {
    final feed = MockMarketFeed(ticksPerSecondPerStock: 50, random: Random(7));
    final ticks = <Tick>[];
    feed.ticks.listen(ticks.add);

    for (var i = 0; i < 4000; i++) {
      feed.advance(const Duration(milliseconds: 25));
    }
    await Future<void>.delayed(Duration.zero);

    // 50 ticks/s × 10 stocks × 100 simulated seconds ≈ 50,000.
    expect(ticks.length, inInclusiveRange(48000, 52000));
    for (final tick in ticks) {
      final instrument = Instruments.of(tick.symbol);
      expect(tick.price.paise % 5, 0, reason: '${tick.symbol} off the tick grid');
      expect(tick.price.paise, greaterThanOrEqualTo(instrument.previousClose.paise * 90 ~/ 100 - 5));
      expect(tick.price.paise, lessThanOrEqualTo(instrument.previousClose.paise * 110 ~/ 100));
    }
    feed.dispose();
  });

  test('every tick is a visible move (price differs from the one before it)', () async {
    final feed = MockMarketFeed(ticksPerSecondPerStock: 20, random: Random(3));
    final last = {for (final q in feed.snapshot) q.symbol: q.ltp};
    var repeats = 0;
    feed.ticks.listen((tick) {
      if (last[tick.symbol] == tick.price) repeats++;
      last[tick.symbol] = tick.price;
    });
    for (var i = 0; i < 1000; i++) {
      feed.advance(const Duration(milliseconds: 25));
    }
    await Future<void>.delayed(Duration.zero);
    expect(repeats, 0);
    feed.dispose();
  });

  test('rate is clamped and sanitised', () {
    final feed = MockMarketFeed(ticksPerSecondPerStock: 5);
    feed.ticksPerSecondPerStock = 10000;
    expect(feed.ticksPerSecondPerStock, 100);
    feed.ticksPerSecondPerStock = -3;
    expect(feed.ticksPerSecondPerStock, 0);
    feed.ticksPerSecondPerStock = double.nan;
    expect(feed.ticksPerSecondPerStock, 0);
    feed.dispose();
  });

  test('same seed, same prices (deterministic for tests)', () async {
    Future<List<int>> run() async {
      final feed = MockMarketFeed(ticksPerSecondPerStock: 10, random: Random(99));
      final prices = <int>[];
      feed.ticks.listen((t) => prices.add(t.price.paise));
      for (var i = 0; i < 200; i++) {
        feed.advance(const Duration(milliseconds: 25));
      }
      await Future<void>.delayed(Duration.zero);
      feed.dispose();
      return prices;
    }

    expect(await run(), await run());
  });

  test('snapshot reflects the latest prices', () {
    final feed = MockMarketFeed(ticksPerSecondPerStock: 50, random: Random(1));
    final before = feed.snapshot.map((q) => q.ltp).toList();
    for (var i = 0; i < 200; i++) {
      feed.advance(const Duration(milliseconds: 25));
    }
    expect(feed.snapshot.map((q) => q.ltp).toList(), isNot(before));
    feed.dispose();
  });
}

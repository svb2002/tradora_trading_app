import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/quote_board.dart';

import '../../support/fake_market_feed.dart';

void main() {
  late FakeMarketFeed feed;
  late QuoteBoard board;
  late List<VoidCallback> scheduled;

  setUp(() {
    feed = FakeMarketFeed();
    scheduled = [];
    board = QuoteBoard(feed: feed, scheduler: scheduled.add);
  });

  tearDown(() {
    board.dispose();
    feed.dispose();
  });

  void runFrame() {
    final pending = List.of(scheduled);
    scheduled.clear();
    for (final flush in pending) {
      flush();
    }
  }

  test('starts from the feed snapshot', () {
    expect(board.symbols.length, 10);
    expect(board.latest('TCS').ltp, Money.rupees(3127, 40));
  });

  test('latest() reflects a tick immediately, before any frame runs', () {
    board.quote('TCS').addListener(() {});
    feed.emit('TCS', Money.rupees(3130));
    expect(board.latest('TCS').ltp, Money.rupees(3130));
  });

  test('a burst of ticks costs one notification per frame, not one per tick', () {
    var notifications = 0;
    board.quote('TCS').addListener(() => notifications++);

    for (var i = 0; i < 500; i++) {
      feed.emit('TCS', Money(312740 + (i + 1) * 5));
    }
    expect(scheduled.length, 1, reason: 'one frame callback no matter how many ticks');
    expect(notifications, 0, reason: 'nothing is notified until the frame');

    runFrame();
    expect(notifications, 1);
    expect(board.latest('TCS').ltp, Money(312740 + 500 * 5), reason: 'the last tick wins');
  });

  test('only the symbol that ticked is notified', () {
    var tcs = 0, infy = 0, any = 0;
    board.quote('TCS').addListener(() => tcs++);
    board.quote('INFY').addListener(() => infy++);
    board.updates.addListener(() => any++);

    feed.emit('TCS', Money.rupees(3130));
    runFrame();

    expect((tcs, infy, any), (1, 0, 1));
  });

  test('schedules no frames while nothing is listening', () {
    feed.emit('TCS', Money.rupees(3130));
    feed.emit('INFY', Money.rupees(1500));
    expect(scheduled, isEmpty);
    // …yet the price is current the moment someone looks.
    expect(board.latest('INFY').ltp, Money.rupees(1500));
  });

  test('a stopped listener no longer receives updates (e.g. a removed watchlist row)', () {
    var calls = 0;
    void listener() => calls++;
    final quote = board.quote('SBIN')..addListener(listener);
    feed.emit('SBIN', Money.rupees(863));
    runFrame();
    quote.removeListener(listener);
    feed.emit('SBIN', Money.rupees(864));
    runFrame();
    expect(calls, 1);
  });

  test('day high / low follow every tick, including ones coalesced away', () {
    board.quote('ITC').addListener(() {});
    feed.emit('ITC', Money.rupees(430));
    feed.emit('ITC', Money.rupees(410));
    feed.emit('ITC', Money.rupees(420));
    final quote = board.latest('ITC');
    expect(quote.dayHigh, Money.rupees(430));
    expect(quote.dayLow, Money.rupees(410));
    expect(quote.ltp, Money.rupees(420));
  });

  test('unknown symbols: ticks are ignored, lookups throw', () {
    feed.emit('TCS', Money.rupees(3128));
    expect(() => board.quote('NOPE'), throwsArgumentError);
  });

  test('change and change% are exact integer maths', () {
    feed.emit('TCS', Money.rupees(3127, 40) + const Money(3127)); // +₹31.27 ≈ +1.00%
    final quote = board.latest('TCS');
    expect(quote.change, const Money(3127));
    expect(quote.changePercent, const Percent(100));
  });
}

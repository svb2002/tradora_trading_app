import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/features/market/application/market_providers.dart';
import 'package:trading_app/features/market/presentation/widgets/live_quote_builder.dart';
import 'package:trading_app/features/market/presentation/widgets/price_flash.dart';

import '../support/fake_market_feed.dart';

Widget _scope(FakeMarketFeed feed, Widget child) => ProviderScope(
      overrides: [marketFeedProvider.overrideWithValue(feed)],
      child: MaterialApp(home: Scaffold(body: child)),
    );

void main() {
  late FakeMarketFeed feed;

  setUp(() {
    feed = FakeMarketFeed();
    addTearDown(feed.dispose);
  });

  testWidgets('a tick rebuilds only the cells bound to that symbol', (tester) async {
    final builds = <String, int>{'TCS': 0, 'INFY': 0, 'SBIN': 0};
    Widget cell(String symbol) => LiveQuoteBuilder(
          symbol: symbol,
          builder: (context, quote, _) {
            builds[symbol] = builds[symbol]! + 1;
            return Text('$symbol ${quote.ltp.paise}');
          },
        );

    await tester.pumpWidget(_scope(feed, Column(children: [cell('TCS'), cell('INFY'), cell('SBIN')])));
    expect(builds, {'TCS': 1, 'INFY': 1, 'SBIN': 1});

    feed.emit('TCS', Money.rupees(3130));
    await tester.pump();

    expect(builds, {'TCS': 2, 'INFY': 1, 'SBIN': 1}, reason: 'INFY and SBIN must not rebuild');
    expect(find.text('TCS 313000'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a burst of 1,000 ticks costs one rebuild per frame, and shows the latest price', (tester) async {
    var builds = 0;
    await tester.pumpWidget(_scope(
      feed,
      LiveQuoteBuilder(
        symbol: 'ITC',
        builder: (context, quote, _) {
          builds++;
          return Text('${quote.ltp.paise}');
        },
      ),
    ));
    expect(builds, 1);

    for (var i = 1; i <= 1000; i++) {
      feed.emit('ITC', Money(41855 + i * 5));
    }
    await tester.pump();

    expect(builds, 2, reason: '1,000 ticks coalesced into a single frame');
    expect(find.text('${41855 + 1000 * 5}'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a widget built after ticks arrived (e.g. returning to a screen) shows the current price', (tester) async {
    await tester.pumpWidget(_scope(feed, const SizedBox())); // the "other" screen, no price widgets
    feed.emit('LT', Money.rupees(3700));
    feed.emit('LT', Money.rupees(3712, 35));
    await tester.pump();

    await tester.pumpWidget(_scope(
      feed,
      LiveQuoteBuilder(symbol: 'LT', builder: (_, quote, _) => Text('${quote.ltp.paise}')),
    ));

    expect(find.text('371235'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  group('PriceFlash', () {
    Color flashColor(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(PriceFlash), matching: find.byType(DecoratedBox)),
      );
      return (box.decoration as BoxDecoration).color!;
    }

    bool sameHue(Color a, Color b) =>
        (a.r - b.r).abs() < 0.01 && (a.g - b.g).abs() < 0.01 && (a.b - b.b).abs() < 0.01;

    Widget flash(Money price) => MaterialApp(home: PriceFlash(price: price, child: const SizedBox(width: 50, height: 20)));

    testWidgets('flashes green when the price rises, red when it falls, then fades out', (tester) async {
      await tester.pumpWidget(flash(Money.rupees(100)));
      expect(flashColor(tester).a, 0, reason: 'no flash on first paint');

      await tester.pumpWidget(flash(Money.rupees(101)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(sameHue(flashColor(tester), AppColors.gain), isTrue);
      expect(flashColor(tester).a, greaterThan(0));

      await tester.pumpWidget(flash(Money.rupees(99)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(sameHue(flashColor(tester), AppColors.loss), isTrue);

      await tester.pump(const Duration(seconds: 1));
      expect(flashColor(tester).a, 0, reason: 'the flash is brief');
    });

    testWidgets('an unchanged price does not flash', (tester) async {
      await tester.pumpWidget(flash(Money.rupees(100)));
      await tester.pumpWidget(flash(Money.rupees(100)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(flashColor(tester).a, 0);
    });
  });
}

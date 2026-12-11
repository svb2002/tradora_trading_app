import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app_tab.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/holdings/presentation/widgets/holding_row.dart';

import '../support/test_app.dart';

Finder _row(String symbol) =>
    find.byWidgetPredicate((w) => w is HoldingRow && w.holding.symbol == symbol);

/// Row symbols from top to bottom as currently laid out.
List<String> _visualOrder(WidgetTester tester) {
  final rows = tester.widgetList<HoldingRow>(find.byType(HoldingRow)).toList()
    ..sort((a, b) => tester.getTopLeft(find.byWidget(a)).dy.compareTo(tester.getTopLeft(find.byWidget(b)).dy));
  return [for (final r in rows) r.holding.symbol];
}

String _text(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;

TestApp _portfolioApp() => TestApp(
      account: TestApp.accountWith({
        'TCS': (5, Money.rupees(3000)),
        'ITC': (10, Money.rupees(400)),
        'SBIN': (20, Money.rupees(850)),
      }),
    );

void main() {
  testWidgets('empty state when nothing is held, with zeroed totals', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    await goToTab(tester, AppTab.holdings);

    expect(find.text('No holdings yet'), findsOneWidget);
    expect(find.byType(HoldingRow), findsNothing);
    expect(_text(tester, 'summary-current-value'), '₹0.00');
    expect(_text(tester, 'summary-pnl'), '₹0.00');
    await unmount(tester);
  });

  testWidgets('shows quantity, average cost, LTP, current value and P&L per row', (tester) async {
    final app = _portfolioApp();
    await pumpApp(tester, app);
    app.feed.emit('TCS', Money.rupees(3010));
    await goToTab(tester, AppTab.holdings);

    expect(find.byType(HoldingRow), findsNWidgets(3));
    final tcs = _row('TCS');
    for (final expected in ['5 qty', 'Avg ₹3,000.00', '₹3,010.00', '₹15,050.00', '+₹50.00', '(+0.33%)']) {
      expect(find.descendant(of: tcs, matching: find.textContaining(expected)), findsWidgets, reason: expected);
    }
    await unmount(tester);
  });

  testWidgets('default sort is P&L descending and rows re-sort live as prices move', (tester) async {
    final app = _portfolioApp();
    await pumpApp(tester, app);
    app.feed.emit('TCS', Money.rupees(3040)); // +200
    app.feed.emit('ITC', Money.rupees(410)); // +100
    app.feed.emit('SBIN', Money.rupees(840)); // -200
    await goToTab(tester, AppTab.holdings);

    expect(_visualOrder(tester), ['TCS', 'ITC', 'SBIN']);

    // SBIN crosses from a loss to the biggest gain: +₹1,000 (20 × 50).
    app.feed.emit('SBIN', Money.rupees(900));
    await settle(tester);

    expect(_visualOrder(tester), ['SBIN', 'TCS', 'ITC']);
    await unmount(tester);
  });

  testWidgets('summary equals the sum of the rows at every moment', (tester) async {
    final app = _portfolioApp();
    await pumpApp(tester, app);
    app.feed.emit('TCS', Money.rupees(3010)); // +50   (5 × 10)
    app.feed.emit('ITC', Money.rupees(405)); // 10 × (405 − 400) = +50
    app.feed.emit('SBIN', Money.rupees(849, 50)); // 20 × (−0.50) = −10
    await goToTab(tester, AppTab.holdings);

    // invested: 15,000 + 4,000 + 17,000 = 36,000;  current: 15,050 + 4,050 + 16,990 = 36,090
    expect(_text(tester, 'summary-invested'), '₹36,000.00');
    expect(_text(tester, 'summary-current-value'), '₹36,090.00');
    expect(_text(tester, 'summary-pnl'), '+₹90.00');

    app.feed.emit('TCS', Money.rupees(2990)); // −50 → total −10 + 50 − 50 = −10
    await tester.pump();
    expect(_text(tester, 'summary-current-value'), '₹35,990.00');
    expect(_text(tester, 'summary-pnl'), '-₹10.00');
    await unmount(tester);
  });

  testWidgets('sort chips: by symbol, by value, and tapping again flips direction', (tester) async {
    final app = _portfolioApp();
    await pumpApp(tester, app);
    app.feed.emit('TCS', Money.rupees(3000));
    app.feed.emit('ITC', Money.rupees(400));
    app.feed.emit('SBIN', Money.rupees(850));
    await goToTab(tester, AppTab.holdings);

    await tester.tap(find.text('Symbol'));
    await settle(tester);
    expect(_visualOrder(tester), ['ITC', 'SBIN', 'TCS']);

    await tester.tap(find.text('Symbol'));
    await settle(tester);
    expect(_visualOrder(tester), ['TCS', 'SBIN', 'ITC']);

    await tester.tap(find.text('Value'));
    await settle(tester);
    expect(_visualOrder(tester), ['SBIN', 'TCS', 'ITC']); // 17,000 > 15,000 > 4,000
    await unmount(tester);
  });

  testWidgets('all ten stocks held: renders and keeps up under a tick storm', (tester) async {
    final app = TestApp(
      account: TestApp.accountWith({
        for (final s in ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK', 'SBIN', 'ITC', 'LT', 'BHARTIARTL', 'AXISBANK'])
          s: (3, Money.rupees(1000)),
      }),
    );
    await pumpApp(tester, app);
    await goToTab(tester, AppTab.holdings);
    expect(find.byType(HoldingRow), findsNWidgets(10));

    final symbols = app.feed.snapshot.map((q) => q.symbol).toList();
    for (var frame = 0; frame < 60; frame++) {
      for (var i = 0; i < 50; i++) {
        app.feed.emit(symbols[(frame + i) % 10], Money.rupees(900 + (frame * 7 + i * 13) % 200));
      }
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(_visualOrder(tester).toSet().length, 10);
    await unmount(tester);
  });

  testWidgets('tapping a holding row opens the ticket on SELL for that stock', (tester) async {
    final app = _portfolioApp();
    await pumpApp(tester, app);
    await goToTab(tester, AppTab.holdings);

    await tester.tap(_row('ITC'));
    await settle(tester);

    expect(find.text('Place order'), findsOneWidget);
    expect(find.text('SELL'), findsOneWidget);
    expect(find.text('ITC'), findsWidgets);
    await unmount(tester);
  });
}

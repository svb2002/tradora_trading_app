import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app_tab.dart';
import 'package:trading_app/app/home_shell.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/application/account_controller.dart';
import 'package:trading_app/features/portfolio/domain/account.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/ticket/presentation/ticket_screen.dart';

import '../support/test_app.dart';

final _quantityField = find.byKey(const ValueKey('quantity-field'));
final _submit = find.byKey(const ValueKey('submit-order'));
final _error = find.byKey(const ValueKey('quantity-error'));

bool _submitEnabled(WidgetTester tester) => tester.widget<FilledButton>(_submit).onPressed != null;
String _text(WidgetTester tester, Finder finder) => tester.widget<Text>(finder).data!;

Future<void> _enterQuantity(WidgetTester tester, String text) async {
  await tester.enterText(_quantityField, text);
  await tester.pump();
}

/// Taps the row when it is on screen; for rows scrolled under the floating nav
/// bar, calls the same entry point the row's onTap uses.
Future<void> _openFromMarket(WidgetTester tester, String symbol) async {
  const visibleRows = ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK'];
  if (visibleRows.contains(symbol)) {
    await tester.tap(find.text(symbol).first);
  } else {
    TicketScreen.open(tester.element(find.byType(HomeShell, skipOffstage: false)), symbol: symbol);
  }
  await settle(tester);
}

void main() {
  testWidgets('opens pre-filled with the tapped stock and shows its live LTP', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    app.feed.emit('RELIANCE', Money.rupees(1250));
    await tester.pump();

    await _openFromMarket(tester, 'RELIANCE');

    expect(find.text('Place order'), findsOneWidget);
    expect(find.text('Reliance Industries'), findsOneWidget);
    expect(_text(tester, find.byKey(const ValueKey('ticket-ltp'))), '₹1,250.00');
    expect(find.text('BUY'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('LTP and projected order value update live while the form is open', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    app.feed.emit('TCS', Money.rupees(3000));
    await tester.pump();
    await _openFromMarket(tester, 'TCS');
    await _enterQuantity(tester, '4');

    expect(_text(tester, find.byKey(const ValueKey('order-value'))), '₹12,000.00');

    app.feed.emit('TCS', Money.rupees(3010, 55));
    await tester.pump(); // one frame: the board flushes and the form rebuilds

    expect(_text(tester, find.byKey(const ValueKey('ticket-ltp'))), '₹3,010.55');
    expect(_text(tester, find.byKey(const ValueKey('order-value'))), '₹12,042.20'); // 4 × 3010.55, exact
    await unmount(tester);
  });

  testWidgets('zero, negative, fractional and empty quantities block submit with an inline reason', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    await _openFromMarket(tester, 'SBIN');

    expect(_submitEnabled(tester), isTrue, reason: 'pre-filled with a valid quantity of 1');

    const cases = {
      '0': 'Quantity must be at least 1',
      '-3': 'Quantity can’t be negative',
      '1.5': 'Quantity must be a whole number',
      '2.0': 'Quantity must be a whole number',
    };
    for (final MapEntry(key: input, value: message) in cases.entries) {
      await _enterQuantity(tester, input);
      expect(_submitEnabled(tester), isFalse, reason: '"$input" must not be submittable');
      expect(_text(tester, _error), message, reason: input);
    }

    await _enterQuantity(tester, '');
    expect(_submitEnabled(tester), isFalse);
    expect(_error, findsNothing, reason: 'an empty field is a hint, not a red error');

    await _enterQuantity(tester, '3');
    expect(_submitEnabled(tester), isTrue);
    expect(_error, findsNothing);
    await unmount(tester);
  });

  testWidgets('an order bigger than the balance is blocked with a clear error; exactly affordable is allowed', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    app.feed.emit('ITC', Money.rupees(400)); // ₹10,00,000 buys exactly 2,500
    await tester.pump();
    await _openFromMarket(tester, 'ITC');

    await _enterQuantity(tester, '2501');
    expect(_submitEnabled(tester), isFalse);
    expect(_text(tester, _error), contains('Insufficient balance'));
    expect(_text(tester, _error), contains('short by ₹400.00'));

    await _enterQuantity(tester, '2500');
    expect(_submitEnabled(tester), isTrue);
    await unmount(tester);
  });

  testWidgets('a price rise while the form is open can make a previously valid order unaffordable', (tester) async {
    final app = TestApp(account: Account.initial().copyWith(cash: Money.rupees(1000)));
    await pumpApp(tester, app);
    app.feed.emit('SBIN', Money.rupees(100));
    await tester.pump();
    await _openFromMarket(tester, 'SBIN');
    await _enterQuantity(tester, '10');
    expect(_submitEnabled(tester), isTrue); // 10 × 100 = exactly 1,000

    app.feed.emit('SBIN', Money.rupees(100, 5));
    await tester.pump();

    expect(_submitEnabled(tester), isFalse);
    expect(_text(tester, _error), contains('Insufficient balance'));
    await unmount(tester);
  });

  testWidgets('buy: debits qty × LTP, creates the holding, and lands on the confirmation', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    app.feed.emit('RELIANCE', Money.rupees(1248, 65));
    await tester.pump();
    await _openFromMarket(tester, 'RELIANCE');
    await _enterQuantity(tester, '7');

    await tester.tap(_submit);
    await settle(tester);

    expect(find.text('Order executed'), findsOneWidget);
    expect(find.text('ORD-00001'), findsOneWidget);
    expect(find.text('₹8,740.55'), findsOneWidget); // 7 × 1248.65

    final account = app.container(tester).read(accountProvider);
    expect(account.cash, Account.startingBalance - Money.rupees(8740, 55));
    expect(account.holdings['RELIANCE']!.quantity, 7);
    expect(account.holdings['RELIANCE']!.averageCost, Money.rupees(1248, 65));
    expect(account.orders.single.side, OrderSide.buy);
    await unmount(tester);
  });

  testWidgets('the order fills at the price at the moment of the tap, not the last painted frame', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    app.feed.emit('INFY', Money.rupees(1500));
    await tester.pump();
    await _openFromMarket(tester, 'INFY');
    await _enterQuantity(tester, '2');

    app.feed.emit('INFY', Money.rupees(1501)); // arrives after the last frame, before the tap
    await tester.tap(_submit);
    await settle(tester);

    final order = app.container(tester).read(accountProvider).orders.single;
    expect(order.price, Money.rupees(1501));
    expect(order.value, Money.rupees(3002));
    await unmount(tester);
  });

  testWidgets('a second buy updates quantity and weighted average cost on the same holding', (tester) async {
    final app = TestApp(account: TestApp.accountWith({'TCS': (10, Money.rupees(3000))}));
    await pumpApp(tester, app);
    app.feed.emit('TCS', Money.rupees(3100));
    await tester.pump();
    await _openFromMarket(tester, 'TCS');
    await _enterQuantity(tester, '30');
    await tester.tap(_submit);
    await settle(tester);

    final holding = app.container(tester).read(accountProvider).holdings['TCS']!;
    expect(holding.quantity, 40);
    expect(holding.averageCost, Money.rupees(3075));
    await unmount(tester);
  });

  testWidgets('sell from a holdings row: pre-selected, blocked above the held quantity, removes the holding at zero', (tester) async {
    final app = TestApp(account: TestApp.accountWith({'TCS': (5, Money.rupees(3000))}));
    await pumpApp(tester, app);
    app.feed.emit('TCS', Money.rupees(3050));
    await goToTab(tester, AppTab.holdings);

    await tester.tap(find.text('TCS').first);
    await settle(tester);
    expect(find.text('Place order'), findsOneWidget);
    expect(find.text('SELL'), findsOneWidget);

    await _enterQuantity(tester, '6');
    expect(_submitEnabled(tester), isFalse);
    expect(_text(tester, _error), 'You only hold 5 shares of TCS');

    await _enterQuantity(tester, '5');
    expect(_submitEnabled(tester), isTrue);
    await tester.tap(_submit);
    await settle(tester);

    expect(find.text('Order executed'), findsOneWidget);
    final account = app.container(tester).read(accountProvider);
    expect(account.holdings, isEmpty);
    expect(account.cash, Account.startingBalance + Money.rupees(15250));
    await unmount(tester);
  });

  testWidgets('selling a stock you do not own is blocked', (tester) async {
    final app = TestApp();
    await pumpApp(tester, app);
    await _openFromMarket(tester, 'LT');

    await tester.tap(find.text('SELL'));
    await tester.pump();

    expect(_submitEnabled(tester), isFalse);
    expect(_text(tester, _error), contains('don’t hold any LT'));
    await unmount(tester);
  });

  testWidgets('quantity steppers and the Max shortcut', (tester) async {
    final app = TestApp(account: Account.initial().copyWith(cash: Money.rupees(5000)));
    await pumpApp(tester, app);
    app.feed.emit('ITC', Money.rupees(400)); // affords 12
    await tester.pump();
    await _openFromMarket(tester, 'ITC');

    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();
    expect(tester.widget<TextField>(_quantityField).controller!.text, '2');

    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.pump();
    expect(tester.widget<TextField>(_quantityField).controller!.text, '1', reason: 'never steps below 1');

    await tester.tap(find.text('Max 12'));
    await tester.pump();
    expect(tester.widget<TextField>(_quantityField).controller!.text, '12');
    expect(_submitEnabled(tester), isTrue);
    await unmount(tester);
  });
}

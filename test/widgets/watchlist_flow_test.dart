import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app_tab.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/application/market_providers.dart';
import 'package:trading_app/features/market/data/quote_board.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';

import '../support/test_app.dart';

Finder _row(String symbol) => find.byKey(ValueKey(symbol));

/// The price text shown inside a watchlist row.
String _priceIn(WidgetTester tester, String symbol) {
  final price = find.descendant(of: _row(symbol), matching: find.textContaining('₹'));
  return tester.widget<Text>(price.first).data!;
}

WatchlistsController _lists(WidgetTester tester, TestApp app) =>
    app.container(tester).read(watchlistsProvider.notifier);

List<String> _symbols(WidgetTester tester, TestApp app) =>
    app.container(tester).read(watchlistsProvider).selected!.symbols;

Future<void> _openWatchlistTab(WidgetTester tester, TestApp app) async {
  await pumpApp(tester, app);
  await goToTab(tester, AppTab.watchlist);
}

void main() {
  testWidgets('shows the saved stocks with live prices; tapping a row opens the ticket pre-filled', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);
    app.feed.emit('TCS', Money.rupees(3123, 45));
    await tester.pump();

    for (final symbol in ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK']) {
      expect(_row(symbol), findsOneWidget);
    }
    expect(_priceIn(tester, 'TCS'), '₹3,123.45');

    await tester.tap(find.text('TCS'));
    await settle(tester);
    expect(find.text('Place order'), findsOneWidget);
    expect(find.text('Tata Consultancy Services'), findsOneWidget);
    expect(find.byKey(const ValueKey('ticket-ltp')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a new watchlist is empty and says so', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);

    _lists(tester, app).create('Banks');
    await settle(tester);

    expect(find.text('Banks is empty'), findsOneWidget);
    expect(find.text('Add stocks'), findsWidgets);
    expect(find.byType(ReorderableListView), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('with no watchlists at all, an empty state offers to create one', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);

    final controller = _lists(tester, app);
    controller.delete(app.container(tester).read(watchlistsProvider).lists.single.id);
    await settle(tester);

    expect(find.text('No watchlists yet'), findsOneWidget);
    expect(find.text('Create watchlist'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('create via the dialog: duplicate names are rejected inline, a valid name is accepted', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);

    await tester.tap(find.byTooltip('New watchlist'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'favourites'); // clashes case-insensitively
    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.textContaining('already have a watchlist'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Banking  ');
    await tester.tap(find.text('Create'));
    await settle(tester);

    expect(find.textContaining('already have'), findsNothing);
    final state = app.container(tester).read(watchlistsProvider);
    expect(state.lists.map((l) => l.name), ['Favourites', 'Banking']);
    expect(state.selected!.name, 'Banking');
    await unmount(tester);
  });

  testWidgets('rename and delete from the list menu', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);

    await tester.tap(find.byTooltip('List options'));
    await settle(tester);
    await tester.tap(find.text('Rename'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Core');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Core'), findsOneWidget);

    await tester.tap(find.byTooltip('List options'));
    await settle(tester);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(find.text('Delete "Core"?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);

    expect(find.text('No watchlists yet'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the same stock in two watchlists shows the identical live price in both', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);
    final controller = _lists(tester, app);
    controller.create('Second');
    final second = app.container(tester).read(watchlistsProvider).selected!.id;
    controller.addSymbol(second, 'TCS');
    controller.addSymbol(second, 'SBIN');

    app.feed.emit('TCS', Money.rupees(3140));
    await settle(tester);
    final inSecond = _priceIn(tester, 'TCS');

    await tester.tap(find.text('Favourites'));
    await settle(tester);
    final inFirst = _priceIn(tester, 'TCS');

    expect(inFirst, '₹3,140.00');
    expect(inSecond, inFirst);
    await unmount(tester);
  });

  testWidgets('after a reorder every row still shows its own stock’s ticks (no stale binding)', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);
    app.feed.emit('RELIANCE', Money.rupees(1250));
    app.feed.emit('TCS', Money.rupees(3100));
    app.feed.emit('INFY', Money.rupees(1500));
    app.feed.emit('HDFCBANK', Money.rupees(1000));
    await tester.pump();

    final id = app.container(tester).read(watchlistsProvider).selected!.id;
    _lists(tester, app).reorder(id, 0, 4); // RELIANCE to the bottom
    await settle(tester);
    expect(_symbols(tester, app), ['TCS', 'INFY', 'HDFCBANK', 'RELIANCE']);

    app.feed.emit('TCS', Money.rupees(3111, 10));
    app.feed.emit('RELIANCE', Money.rupees(1262, 5));
    await tester.pump();

    expect(_priceIn(tester, 'TCS'), '₹3,111.10');
    expect(_priceIn(tester, 'RELIANCE'), '₹1,262.05');
    expect(_priceIn(tester, 'INFY'), '₹1,500.00', reason: 'untouched rows keep their own price');
    expect(_priceIn(tester, 'HDFCBANK'), '₹1,000.00');

    // Visual order follows the data order.
    final tops = [for (final s in _symbols(tester, app)) tester.getTopLeft(_row(s)).dy];
    expect(tops, orderedEquals([...tops]..sort()));
    await unmount(tester);
  });

  testWidgets('drag-to-reorder in edit mode changes (and persists) the order', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);

    await tester.tap(find.text('Edit'));
    await settle(tester);
    final handle = find.byIcon(Icons.drag_indicator_rounded).first; // RELIANCE's handle
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 25));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await gesture.up();
    await settle(tester);

    final order = _symbols(tester, app);
    expect(order.first, isNot('RELIANCE'));
    expect(order.toSet(), {'RELIANCE', 'TCS', 'INFY', 'HDFCBANK'});

    await unmount(tester);
    final restarted = TestApp(storage: app.store.data);
    await pumpApp(tester, restarted);
    await goToTab(tester, AppTab.watchlist);
    expect(_symbols(tester, restarted), order);
    await unmount(tester);
  });

  testWidgets('removing a stock stops its updates and it is gone after a restart', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);
    final board = app.container(tester).read(quoteBoardProvider);
    bool observed(String s) => (board.quote(s) as LiveQuote).isObserved;
    expect(observed('TCS'), isTrue, reason: 'the visible row is subscribed to TCS');

    await tester.tap(find.text('Edit'));
    await settle(tester);
    await tester.tap(find.byTooltip('Remove TCS'));
    await settle(tester);

    expect(_row('TCS'), findsNothing);
    expect(observed('TCS'), isFalse, reason: 'no widget listens to TCS any more');
    expect(observed('INFY'), isTrue);
    expect(find.text('Removed TCS from Favourites'), findsOneWidget);

    await unmount(tester);
    final restarted = TestApp(storage: app.store.data);
    await pumpApp(tester, restarted);
    await goToTab(tester, AppTab.watchlist);
    expect(_symbols(tester, restarted), ['RELIANCE', 'INFY', 'HDFCBANK']);
    expect(_row('TCS'), findsNothing);
    await unmount(tester);
  });

  testWidgets('undo puts a removed stock back where it was', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);

    await tester.tap(find.text('Edit'));
    await settle(tester);
    await tester.tap(find.byTooltip('Remove INFY'));
    await settle(tester);
    await tester.tap(find.text('Undo'));
    await settle(tester);

    expect(_symbols(tester, app), ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK']);
    await unmount(tester);
  });

  testWidgets('the stock picker lists all ten stocks and adds / removes with a tap', (tester) async {
    final app = TestApp();
    await _openWatchlistTab(tester, app);

    await tester.tap(find.text('Add stocks').first);
    await settle(tester);

    for (final symbol in ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK', 'SBIN', 'ITC', 'LT', 'BHARTIARTL', 'AXISBANK']) {
      await tester.scrollUntilVisible(find.text(symbol).last, 80, scrollable: find.byType(Scrollable).last);
      expect(find.text(symbol), findsWidgets, reason: '$symbol should be offered');
    }

    await tester.tap(find.text('AXISBANK').last);
    await tester.pump();
    expect(_symbols(tester, app), contains('AXISBANK'));
    await tester.tap(find.text('AXISBANK').last);
    await tester.pump();
    expect(_symbols(tester, app), isNot(contains('AXISBANK')));
    await unmount(tester);
  });
}

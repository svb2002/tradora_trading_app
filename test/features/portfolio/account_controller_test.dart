import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/application/market_providers.dart';
import 'package:trading_app/features/portfolio/application/account_controller.dart';
import 'package:trading_app/features/portfolio/data/account_repository.dart';
import 'package:trading_app/features/portfolio/domain/account.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/order_engine.dart';

import '../../support/fake_market_feed.dart';

void main() {
  // The quote board schedules its flushes on the frame scheduler.
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeMarketFeed feed;
  late MemoryStore store;

  ProviderContainer container() {
    final c = ProviderContainer(overrides: [
      keyValueStoreProvider.overrideWithValue(store),
      marketFeedProvider.overrideWithValue(feed),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 9, 11)),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    feed = FakeMarketFeed();
    store = MemoryStore();
    addTearDown(feed.dispose);
  });

  OrderRequest buy(String symbol, int qty) => OrderRequest(symbol: symbol, side: OrderSide.buy, quantity: qty);
  OrderRequest sell(String symbol, int qty) => OrderRequest(symbol: symbol, side: OrderSide.sell, quantity: qty);

  test('executes at the LTP at the instant of submission, not an earlier price', () {
    final c = container();
    c.read(quoteBoardProvider).quote('TCS').addListener(() {}); // someone is watching

    feed.emit('TCS', Money.rupees(3000));
    feed.emit('TCS', Money.rupees(3010)); // the price moves before the user taps

    final outcome = c.read(accountProvider.notifier).placeOrder(buy('TCS', 4));

    final filled = outcome as OrderFilled;
    expect(filled.order.price, Money.rupees(3010));
    expect(c.read(accountProvider).cash, Account.startingBalance - Money.rupees(12040));
  });

  test('buy then sell round-trips the wallet and holding', () {
    final c = container();
    final controller = c.read(accountProvider.notifier);
    feed.emit('INFY', Money.rupees(1500));

    controller.placeOrder(buy('INFY', 10));
    expect(c.read(accountProvider).holdings['INFY']!.quantity, 10);
    expect(c.read(accountProvider).cash, Account.startingBalance - Money.rupees(15000));

    feed.emit('INFY', Money.rupees(1520));
    controller.placeOrder(sell('INFY', 10));
    expect(c.read(accountProvider).holdings, isEmpty, reason: 'selling to zero removes the holding');
    expect(c.read(accountProvider).cash, Account.startingBalance + Money.rupees(200));
    expect(c.read(accountProvider).orders.map((o) => o.side), [OrderSide.sell, OrderSide.buy]);
  });

  test('a rejected order leaves the account untouched and is not saved', () async {
    final c = container();
    final before = c.read(accountProvider);
    final outcome = c.read(accountProvider.notifier).placeOrder(sell('SBIN', 1));
    await Future<void>.delayed(Duration.zero);

    expect(outcome, isA<OrderRejected>());
    expect(c.read(accountProvider), same(before));
    expect(store.data.containsKey(AccountRepository.storageKey), isFalse);
  });

  test('wallet, holdings and order history survive a restart', () async {
    final first = container();
    feed.emit('LT', Money.rupees(3600));
    first.read(accountProvider.notifier).placeOrder(buy('LT', 5));
    await Future<void>.delayed(Duration.zero);

    final second = container(); // "restart": new container, same storage
    final restored = second.read(accountProvider);
    expect(restored.cash, Account.startingBalance - Money.rupees(18000));
    expect(restored.holdings['LT']!.quantity, 5);
    expect(restored.holdings['LT']!.averageCost, Money.rupees(3600));
    expect(restored.orders.single.id, 'ORD-00001');
    expect(restored.nextOrderNumber, 2);
  });

  test('corrupt saved data falls back to a fresh account and is kept for inspection', () {
    store.data[AccountRepository.storageKey] = '{"cash": "oops"';
    final c = container();
    expect(c.read(accountProvider).cash, Account.startingBalance);
    expect(store.data['${AccountRepository.storageKey}.corrupt'], isNotNull);
  });

  test('reset restores a clean demo account and persists it', () async {
    final c = container();
    feed.emit('ITC', Money.rupees(420));
    c.read(accountProvider.notifier).placeOrder(buy('ITC', 10));
    c.read(accountProvider.notifier).reset();
    await Future<void>.delayed(Duration.zero);

    final account = c.read(accountProvider);
    expect(account.cash, Account.startingBalance);
    expect(account.holdings, isEmpty);
    expect(account.orders, isEmpty);
    expect(container().read(accountProvider).orders, isEmpty);
  });

  test('a failing disk write does not lose the in-memory trade', () async {
    final failing = _FailingStore();
    final c = ProviderContainer(overrides: [
      keyValueStoreProvider.overrideWithValue(failing),
      marketFeedProvider.overrideWithValue(feed),
    ]);
    addTearDown(c.dispose);

    feed.emit('ITC', Money.rupees(420));
    final outcome = c.read(accountProvider.notifier).placeOrder(buy('ITC', 10));
    await Future<void>.delayed(Duration.zero);

    expect(outcome, isA<OrderFilled>());
    expect(c.read(accountProvider).holdings['ITC']!.quantity, 10);
  });
}

class _FailingStore extends MemoryStore {
  @override
  Future<void> write(String key, String value) => Future.error(StateError('disk full'));
}

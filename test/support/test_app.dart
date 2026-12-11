import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/app_tab.dart';
import 'package:trading_app/app/home_shell.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/application/market_providers.dart';
import 'package:trading_app/features/portfolio/data/account_repository.dart';
import 'package:trading_app/features/portfolio/domain/account.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';

import 'fake_market_feed.dart';
import 'test_fonts.dart';

/// The real app wired to a hand-driven feed and in-memory storage.
class TestApp {
  TestApp({Account? account, Map<String, String>? storage})
      : feed = FakeMarketFeed(),
        store = MemoryStore(storage) {
    if (account != null) {
      store.data[AccountRepository.storageKey] = jsonEncode(account.toJson());
    }
  }

  final FakeMarketFeed feed;
  final MemoryStore store;

  Widget build() => ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(store),
          marketFeedProvider.overrideWithValue(feed),
        ],
        child: const TradingApp(showSplash: false),
      );

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(HomeShell, skipOffstage: false)));

  /// Convenience: an account that already holds [positions] (symbol → qty @ avg).
  static Account accountWith(Map<String, (int, Money)> positions, {Money? cash}) => Account(
        cash: cash ?? Account.startingBalance,
        holdings: {
          for (final e in positions.entries)
            e.key: Holding(symbol: e.key, quantity: e.value.$1, averageCost: e.value.$2),
        },
        orders: const [],
        nextOrderNumber: 1,
      );
}

/// Pumps [app] on a phone-sized surface. The Market tab has a looping "LIVE"
/// animation, so tests step time explicitly instead of using `pumpAndSettle`.
Future<void> pumpApp(WidgetTester tester, TestApp app) async {
  await loadTestFonts();
  tester.view.physicalSize = const Size(1170, 2532); // 390 × 844 logical
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  addTearDown(app.feed.dispose);
  await tester.pumpWidget(app.build());
  await settle(tester);
}

/// Lets frames, route transitions and implicit animations run.
Future<void> settle(WidgetTester tester, [Duration duration = const Duration(milliseconds: 600)]) async {
  await tester.pump();
  await tester.pump(duration);
}

Future<void> goToTab(WidgetTester tester, AppTab tab) async {
  await tester.tap(find.byIcon(tab.icon));
  await settle(tester);
}

/// Unmounts the app so providers (and their timers) are disposed before the
/// test framework checks for leaks.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

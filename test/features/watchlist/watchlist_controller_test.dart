import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

ProviderContainer _container(MemoryStore store) {
  final container = ProviderContainer(overrides: [keyValueStoreProvider.overrideWithValue(store)]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  late MemoryStore store;

  setUp(() => store = MemoryStore());

  WatchlistsController controllerOf(ProviderContainer c) => c.read(watchlistsProvider.notifier);

  test('first launch seeds a starter list', () {
    final state = _container(store).read(watchlistsProvider);
    expect(state.lists.single.name, 'Favourites');
    expect(state.lists.single.symbols, ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK']);
  });

  group('create / rename / delete', () {
    test('creates, selects, and rejects bad names', () {
      final c = _container(store);
      final controller = controllerOf(c);

      expect(controller.create('Banks'), isNull);
      expect(c.read(watchlistsProvider).selected!.name, 'Banks');
      expect(c.read(watchlistsProvider).selected!.symbols, isEmpty);

      expect(controller.create('   '), isNotNull);
      expect(controller.create('banks'), contains('already have'), reason: 'case-insensitive duplicate');
      expect(controller.create('x' * 25), contains('under'));
      expect(c.read(watchlistsProvider).lists.length, 2);
    });

    test('rename keeps contents and may reuse its own name', () {
      final c = _container(store);
      final controller = controllerOf(c);
      final id = c.read(watchlistsProvider).lists.single.id;

      expect(controller.rename(id, 'Favourites'), isNull);
      expect(controller.rename(id, '  Core  '), isNull);
      expect(c.read(watchlistsProvider).lists.single.name, 'Core');
      expect(c.read(watchlistsProvider).lists.single.symbols.length, 4);
    });

    test('deleting the selected list selects its neighbour; deleting all leaves an empty state', () {
      final c = _container(store);
      final controller = controllerOf(c)..create('A')..create('B');
      final lists = c.read(watchlistsProvider).lists;
      expect(lists.map((l) => l.name), ['Favourites', 'A', 'B']);

      controller.select(lists[1].id);
      controller.delete(lists[1].id);
      expect(c.read(watchlistsProvider).selected!.name, 'B');

      for (final l in c.read(watchlistsProvider).lists) {
        controller.delete(l.id);
      }
      expect(c.read(watchlistsProvider).lists, isEmpty);
      expect(c.read(watchlistsProvider).selected, isNull);
    });
  });

  group('contents', () {
    test('add ignores duplicates and unknown symbols; remove drops the stock', () {
      final c = _container(store);
      final controller = controllerOf(c);
      final id = c.read(watchlistsProvider).lists.single.id;

      controller.addSymbol(id, 'SBIN');
      controller.addSymbol(id, 'SBIN');
      controller.addSymbol(id, 'NOPE');
      expect(c.read(watchlistsProvider).lists.single.symbols, ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'SBIN']);

      controller.removeSymbol(id, 'TCS');
      expect(c.read(watchlistsProvider).lists.single.symbols, ['RELIANCE', 'INFY', 'HDFCBANK', 'SBIN']);
    });

    test('reorder follows ReorderableListView semantics (both directions)', () {
      final c = _container(store);
      final controller = controllerOf(c);
      final id = c.read(watchlistsProvider).lists.single.id;
      List<String> symbols() => c.read(watchlistsProvider).lists.single.symbols;

      controller.reorder(id, 0, 3); // drag first item to just before index 3
      expect(symbols(), ['TCS', 'INFY', 'RELIANCE', 'HDFCBANK']);

      controller.reorder(id, 3, 0); // drag last item to the top
      expect(symbols(), ['HDFCBANK', 'TCS', 'INFY', 'RELIANCE']);

      controller.reorder(id, 1, 4); // drag to the very end
      expect(symbols(), ['HDFCBANK', 'INFY', 'RELIANCE', 'TCS']);

      controller.reorder(id, 9, 0); // out-of-range is a no-op, not a crash
      expect(symbols(), ['HDFCBANK', 'INFY', 'RELIANCE', 'TCS']);
    });

    test('undo re-inserts at the original position', () {
      final c = _container(store);
      final controller = controllerOf(c);
      final id = c.read(watchlistsProvider).lists.single.id;

      controller.removeSymbol(id, 'INFY');
      controller.insertSymbol(id, 'INFY', 2);
      expect(c.read(watchlistsProvider).lists.single.symbols, ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK']);
    });

    test('the same stock in two lists is independent membership', () {
      final c = _container(store);
      final controller = controllerOf(c);
      controller.create('Second');
      final second = c.read(watchlistsProvider).selected!.id;
      controller.addSymbol(second, 'TCS');
      controller.removeSymbol(c.read(watchlistsProvider).lists.first.id, 'TCS');

      expect(c.read(watchlistsProvider).lists.first.contains('TCS'), isFalse);
      expect(c.read(watchlistsProvider).lists.last.contains('TCS'), isTrue);
    });
  });

  group('persistence', () {
    test('everything survives a "restart" (new container over the same store)', () async {
      final first = _container(store);
      final controller = controllerOf(first);
      controller.create('Banks');
      final banks = first.read(watchlistsProvider).selected!.id;
      controller.addSymbol(banks, 'SBIN');
      controller.addSymbol(banks, 'HDFCBANK');
      controller.addSymbol(banks, 'AXISBANK');
      controller.reorder(banks, 2, 0);
      controller.removeSymbol(banks, 'SBIN');
      await Future<void>.delayed(Duration.zero);

      final second = _container(store); // restart
      final state = second.read(watchlistsProvider);
      expect(state.lists.map((l) => l.name), ['Favourites', 'Banks']);
      expect(state.selected!.name, 'Banks');
      expect(state.selected!.symbols, ['AXISBANK', 'HDFCBANK']);
    });

    test('deleting every list is remembered (starter list does not come back)', () async {
      final first = _container(store);
      controllerOf(first).delete(first.read(watchlistsProvider).lists.single.id);
      await Future<void>.delayed(Duration.zero);

      expect(_container(store).read(watchlistsProvider).lists, isEmpty);
    });

    test('corrupt data falls back to the starter list and is set aside', () {
      store.data[WatchlistRepository.storageKey] = '{not json';
      final state = _container(store).read(watchlistsProvider);
      expect(state.lists.single.name, 'Favourites');
      expect(store.data['${WatchlistRepository.storageKey}.corrupt'], '{not json');
    });

    test('unknown symbols and duplicates in saved data are scrubbed', () {
      store.data[WatchlistRepository.storageKey] = jsonEncode({
        'lists': [
          {'id': 'a', 'name': 'Mixed', 'symbols': ['TCS', 'GME', 'TCS', 42, 'ITC']},
          {'id': '', 'name': 'No id', 'symbols': []},
        ],
        'selected': 'gone',
      });
      final state = _container(store).read(watchlistsProvider);
      expect(state.lists.length, 1);
      expect(state.lists.single.symbols, ['TCS', 'ITC']);
      expect(state.selected!.id, 'a', reason: 'stale selected id falls back to the first list');
    });
  });
}

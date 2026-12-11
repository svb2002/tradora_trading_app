import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/storage/key_value_store.dart';
import '../domain/watchlist.dart';

class WatchlistRepository {
  WatchlistRepository(this._store);

  static const storageKey = 'watchlists.v1';

  final KeyValueStore _store;

  /// Restores saved watchlists. On first launch (nothing stored) — or if the
  /// stored data is unreadable — returns a small starter list so the app opens
  /// with something to look at. An *empty but valid* saved state is respected:
  /// deleting every list does not bring the starter back.
  WatchlistsState load() {
    final raw = _store.read(storageKey);
    if (raw == null) return _starter();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final lists = <Watchlist>[];
      for (final item in (json['lists'] as List?) ?? const []) {
        try {
          lists.add(Watchlist.fromJson(item as Map<String, dynamic>));
        } on Object {
          continue;
        }
      }
      final selected = json['selected'];
      return WatchlistsState(
        lists: List.unmodifiable(lists),
        selectedId: selected is String ? selected : null,
      );
    } on Object catch (error) {
      debugPrint('WatchlistRepository: discarding unreadable data ($error)');
      _store.write('$storageKey.corrupt', raw);
      return _starter();
    }
  }

  Future<void> save(WatchlistsState state) => _store.write(
        storageKey,
        jsonEncode({
          'v': 1,
          'selected': state.selected?.id,
          'lists': [for (final list in state.lists) list.toJson()],
        }),
      );

  static WatchlistsState _starter() => const WatchlistsState(
        lists: [
          Watchlist(
            id: 'favourites',
            name: 'Favourites',
            symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK'],
          ),
        ],
        selectedId: 'favourites',
      );
}

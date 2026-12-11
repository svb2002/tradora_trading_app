import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/key_value_store.dart';
import '../../../core/utils/app_messenger.dart';
import '../../market/domain/instrument.dart';
import '../data/watchlist_repository.dart';
import '../domain/watchlist.dart';

final watchlistRepositoryProvider = Provider<WatchlistRepository>(
  (ref) => WatchlistRepository(ref.watch(keyValueStoreProvider)),
);

final watchlistsProvider =
    NotifierProvider<WatchlistsController, WatchlistsState>(WatchlistsController.new);

class WatchlistsController extends Notifier<WatchlistsState> {
  static const int maxNameLength = 24;

  int _idCounter = 0;

  WatchlistRepository get _repository => ref.read(watchlistRepositoryProvider);

  @override
  WatchlistsState build() => _repository.load();

  /// Returns an error message, or `null` if [name] is acceptable.
  /// Pass [ignoreId] when renaming so a list doesn't clash with itself.
  String? validateName(String name, {String? ignoreId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Give your watchlist a name';
    if (trimmed.length > maxNameLength) return 'Keep it under $maxNameLength characters';
    final taken = state.lists.any(
      (l) => l.id != ignoreId && l.name.toLowerCase() == trimmed.toLowerCase(),
    );
    return taken ? 'You already have a watchlist called "$trimmed"' : null;
  }

  /// Creates and selects a new empty list. Returns an error message or `null`.
  String? create(String name) {
    final error = validateName(name);
    if (error != null) return error;
    final list = Watchlist(id: _newId(), name: name.trim());
    _commit(WatchlistsState(lists: [...state.lists, list], selectedId: list.id));
    return null;
  }

  String? rename(String id, String name) {
    final error = validateName(name, ignoreId: id);
    if (error != null) return error;
    _commit(state.copyWith(lists: _mapList(id, (l) => l.copyWith(name: name.trim()))));
    return null;
  }

  void delete(String id) {
    final index = state.lists.indexWhere((l) => l.id == id);
    if (index < 0) return;
    final remaining = [...state.lists]..removeAt(index);
    // Land on the neighbour that took the deleted list's place.
    final String? nextSelected = remaining.isEmpty
        ? null
        : (state.selected?.id == id ? remaining[index.clamp(0, remaining.length - 1)].id : state.selectedId);
    _commit(WatchlistsState(lists: remaining, selectedId: nextSelected));
  }

  void select(String id) {
    if (state.selected?.id == id || !state.lists.any((l) => l.id == id)) return;
    _commit(state.copyWith(selectedId: id));
  }

  /// Appends [symbol] to the list (no-op for duplicates / unknown symbols).
  void addSymbol(String id, String symbol) {
    if (!Instruments.contains(symbol)) return;
    _commit(state.copyWith(lists: _mapList(id, (l) {
      if (l.contains(symbol)) return l;
      return l.copyWith(symbols: [...l.symbols, symbol]);
    })));
  }

  void removeSymbol(String id, String symbol) {
    _commit(state.copyWith(lists: _mapList(id, (l) {
      return l.copyWith(symbols: [...l.symbols]..remove(symbol));
    })));
  }

  /// Re-inserts [symbol] at [index] (used by "Undo").
  void insertSymbol(String id, String symbol, int index) {
    if (!Instruments.contains(symbol)) return;
    _commit(state.copyWith(lists: _mapList(id, (l) {
      if (l.contains(symbol)) return l;
      final symbols = [...l.symbols]..insert(index.clamp(0, l.symbols.length), symbol);
      return l.copyWith(symbols: symbols);
    })));
  }

  /// Moves a stock within a list. Indices follow Flutter's `ReorderableListView`
  /// contract: [newIndex] is the position *before* the item is removed.
  void reorder(String id, int oldIndex, int newIndex) {
    _commit(state.copyWith(lists: _mapList(id, (l) {
      if (oldIndex < 0 || oldIndex >= l.symbols.length) return l;
      final symbols = [...l.symbols];
      final moved = symbols.removeAt(oldIndex);
      final target = (newIndex > oldIndex ? newIndex - 1 : newIndex).clamp(0, symbols.length);
      symbols.insert(target, moved);
      return l.copyWith(symbols: symbols);
    })));
  }

  List<Watchlist> _mapList(String id, Watchlist Function(Watchlist) update) =>
      [for (final l in state.lists) l.id == id ? update(l) : l];

  String _newId() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_idCounter++}';

  void _commit(WatchlistsState next) {
    state = next;
    _repository.save(next).catchError((Object error) {
      debugPrint('Failed to persist watchlists: $error');
      ref.read(appMessengerProvider).show('Couldn’t save your watchlists. Changes may be lost on restart.');
    });
  }
}

import 'package:flutter/foundation.dart';

import '../../market/domain/instrument.dart';

/// A named, ordered list of stock symbols. Only symbols are stored — prices
/// always come live from the quote board, so lists can never go stale.
@immutable
class Watchlist {
  const Watchlist({required this.id, required this.name, this.symbols = const []});

  factory Watchlist.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String || name.trim().isEmpty) {
      throw const FormatException('Invalid watchlist');
    }
    final seen = <String>{};
    final symbols = <String>[
      for (final raw in (json['symbols'] as List?) ?? const [])
        // Unknown symbols (removed from the universe) and duplicates are dropped.
        if (raw is String && Instruments.contains(raw) && seen.add(raw)) raw,
    ];
    return Watchlist(id: id, name: name, symbols: List.unmodifiable(symbols));
  }

  final String id;
  final String name;
  final List<String> symbols;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist copyWith({String? name, List<String>? symbols}) =>
      Watchlist(id: id, name: name ?? this.name, symbols: symbols ?? this.symbols);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};
}

/// All watchlists plus which one is showing.
@immutable
class WatchlistsState {
  const WatchlistsState({required this.lists, this.selectedId});

  final List<Watchlist> lists;
  final String? selectedId;

  /// The selected list, falling back to the first if the id is stale.
  Watchlist? get selected {
    if (lists.isEmpty) return null;
    return lists.firstWhere((l) => l.id == selectedId, orElse: () => lists.first);
  }

  WatchlistsState copyWith({List<Watchlist>? lists, String? selectedId}) =>
      WatchlistsState(lists: lists ?? this.lists, selectedId: selectedId ?? this.selectedId);
}

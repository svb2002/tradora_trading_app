import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/market_providers.dart';
import '../../domain/quote.dart';

/// Rebuilds **only its own subtree** when [symbol] ticks.
///
/// Binding is by symbol, never by list index: a row that is reordered keeps
/// listening to the same stock, and two rows for the same stock (e.g. in two
/// watchlists) listen to the same notifier, so they always agree. When the row
/// is removed from the tree its listener goes with it.
class LiveQuoteBuilder extends ConsumerWidget {
  const LiveQuoteBuilder({
    super.key,
    required this.symbol,
    required this.builder,
    this.child,
  });

  final String symbol;
  final Widget Function(BuildContext context, Quote quote, Widget? child) builder;

  /// Optional subtree that does not depend on the quote and is built once.
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(quoteBoardProvider); // never changes; stable dependency
    return ValueListenableBuilder<Quote>(
      valueListenable: board.quote(symbol),
      builder: builder,
      child: child,
    );
  }
}

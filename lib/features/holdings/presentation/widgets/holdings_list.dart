import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../market/application/market_providers.dart';
import '../../../market/data/quote_board.dart';
import '../../../portfolio/domain/holding.dart';
import '../../../portfolio/domain/order.dart';
import '../../../ticket/presentation/ticket_screen.dart';
import '../../domain/holdings_view.dart';
import 'holding_row.dart';

/// Sorted holdings, re-sorted live as prices move.
///
/// Cheap by construction:
/// * Each [HoldingRow] listens to its own symbol, so a tick updates one row's
///   numbers and nothing else.
/// * This widget only listens to the board's once-per-frame `updates` signal to
///   *recompute the order*, and calls `setState` only if the order actually
///   changed. Row widgets are cached, so a re-sort moves rows (animated)
///   without rebuilding any of them.
class HoldingsList extends ConsumerStatefulWidget {
  const HoldingsList({super.key, required this.holdings, required this.sort});

  final Map<String, Holding> holdings;
  final HoldingSort sort;

  @override
  ConsumerState<HoldingsList> createState() => _HoldingsListState();
}

class _HoldingsListState extends ConsumerState<HoldingsList> {
  static const double _gap = 12;

  late final QuoteBoard _board = ref.read(quoteBoardProvider);
  late List<String> _order;
  late Map<String, Widget> _rows;

  @override
  void initState() {
    super.initState();
    _rows = _buildRows();
    _order = _computeOrder();
    _board.updates.addListener(_onPricesChanged);
  }

  @override
  void didUpdateWidget(HoldingsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.holdings, oldWidget.holdings)) _rows = _buildRows();
    _order = _computeOrder();
  }

  @override
  void dispose() {
    _board.updates.removeListener(_onPricesChanged);
    super.dispose();
  }

  Map<String, Widget> _buildRows() => {
        for (final holding in widget.holdings.values)
          holding.symbol: HoldingRow(
            key: ValueKey(holding.symbol),
            holding: holding,
            onTap: () => TicketScreen.open(context, symbol: holding.symbol, side: OrderSide.sell),
          ),
      };

  List<String> _computeOrder() => sortedSymbols(
        widget.holdings.values.map((h) => Valuation(h, _board.latest(h.symbol).ltp)),
        widget.sort,
      );

  void _onPricesChanged() {
    final next = _computeOrder();
    if (!listEquals(next, _order)) setState(() => _order = next);
  }

  @override
  Widget build(BuildContext context) {
    final pitch = HoldingRow.height + _gap;
    final position = {for (var i = 0; i < _order.length; i++) _order[i]: i};
    return SizedBox(
      height: _order.length * pitch - _gap,
      child: Stack(
        children: [
          // Children keep a stable order and are keyed by symbol; only `top` changes.
          for (final entry in _rows.entries)
            AnimatedPositioned(
              key: ValueKey(entry.key),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              left: 20,
              right: 20,
              top: (position[entry.key] ?? 0) * pitch,
              height: HoldingRow.height,
              child: entry.value,
            ),
        ],
      ),
    );
  }
}

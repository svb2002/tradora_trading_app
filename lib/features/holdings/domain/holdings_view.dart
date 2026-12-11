import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../portfolio/domain/holding.dart';

/// A [Holding] marked to market at a given LTP. All values are exact integer
/// money, so any set of rows sums *exactly* to the portfolio totals.
@immutable
class Valuation {
  const Valuation(this.holding, this.ltp);

  final Holding holding;
  final Money ltp;

  String get symbol => holding.symbol;
  int get quantity => holding.quantity;
  Money get averageCost => holding.averageCost;
  Money get invested => holding.invested;
  Money get currentValue => ltp * quantity;
  Money get pnl => currentValue - invested;
  Percent get pnlPercent => pnl.ratioTo(invested);
}

enum HoldingSortField {
  pnl('P&L'),
  symbol('Symbol'),
  value('Value');

  const HoldingSortField(this.label);

  final String label;

  /// P&L and value read best biggest-first; symbols A→Z.
  bool get defaultAscending => this == symbol;
}

@immutable
class HoldingSort {
  const HoldingSort(this.field, {required this.ascending});

  /// Default per the brief: P&L, highest first.
  static const HoldingSort initial = HoldingSort(HoldingSortField.pnl, ascending: false);

  final HoldingSortField field;
  final bool ascending;

  /// Result of tapping [tapped]'s chip: flip direction if it is already the
  /// active sort, otherwise switch to it with its natural direction.
  HoldingSort tap(HoldingSortField tapped) => tapped == field
      ? HoldingSort(field, ascending: !ascending)
      : HoldingSort(tapped, ascending: tapped.defaultAscending);

  int compare(Valuation a, Valuation b) {
    final result = switch (field) {
      HoldingSortField.pnl => a.pnl.compareTo(b.pnl),
      HoldingSortField.symbol => a.symbol.compareTo(b.symbol),
      HoldingSortField.value => a.currentValue.compareTo(b.currentValue),
    };
    final directed = ascending ? result : -result;
    // Deterministic tie-break so equal P&L / value never flicker between orders.
    return directed != 0 ? directed : a.symbol.compareTo(b.symbol);
  }

  @override
  bool operator ==(Object other) =>
      other is HoldingSort && other.field == field && other.ascending == ascending;

  @override
  int get hashCode => Object.hash(field, ascending);
}

/// Symbols in display order for [sort].
List<String> sortedSymbols(Iterable<Valuation> valuations, HoldingSort sort) {
  final list = valuations.toList()..sort(sort.compare);
  return [for (final v in list) v.symbol];
}

/// Portfolio totals — always the exact sum of the individual [Valuation]s.
@immutable
class PortfolioSummary {
  const PortfolioSummary({required this.invested, required this.currentValue});

  factory PortfolioSummary.from(Iterable<Valuation> valuations) => PortfolioSummary(
        invested: Money.sum(valuations.map((v) => v.invested)),
        currentValue: Money.sum(valuations.map((v) => v.currentValue)),
      );

  final Money invested;
  final Money currentValue;

  Money get pnl => currentValue - invested;
  Percent get pnlPercent => pnl.ratioTo(invested);
}

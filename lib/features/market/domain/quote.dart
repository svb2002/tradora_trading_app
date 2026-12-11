import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

enum PriceDirection { up, down, flat }

/// One price update emitted by a [MarketFeed].
@immutable
class Tick {
  const Tick(this.symbol, this.price);

  final String symbol;
  final Money price;
}

/// Immutable market snapshot of one stock.
@immutable
class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.dayHigh,
    required this.dayLow,
  });

  /// Last traded price.
  final Money ltp;
  final String symbol;
  final Money previousClose;
  final Money dayHigh;
  final Money dayLow;

  /// Absolute change versus the previous close.
  Money get change => ltp - previousClose;

  /// Change versus the previous close, in basis points (exact integer maths).
  Percent get changePercent => change.ratioTo(previousClose);

  PriceDirection get direction {
    if (change.isPositive) return PriceDirection.up;
    if (change.isNegative) return PriceDirection.down;
    return PriceDirection.flat;
  }

  Quote withPrice(Money price) => Quote(
        symbol: symbol,
        ltp: price,
        previousClose: previousClose,
        dayHigh: price > dayHigh ? price : dayHigh,
        dayLow: price < dayLow ? price : dayLow,
      );

  @override
  bool operator ==(Object other) =>
      other is Quote &&
      other.symbol == symbol &&
      other.ltp == ltp &&
      other.previousClose == previousClose &&
      other.dayHigh == dayHigh &&
      other.dayLow == dayLow;

  @override
  int get hashCode => Object.hash(symbol, ltp, previousClose, dayHigh, dayLow);

  @override
  String toString() => 'Quote($symbol $ltp)';
}

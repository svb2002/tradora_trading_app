import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

/// Shares of one stock owned, at a volume-weighted average cost.
///
/// **Cost-basis rule:** [averageCost] is held to the paisa and *invested* is
/// always `quantity × averageCost`. That keeps every number on screen
/// self-consistent (`P&L = quantity × LTP − invested` exactly), makes the
/// portfolio total the exact sum of its rows, and means a sell never changes
/// the average — the way a broker's holdings page behaves.
@immutable
class Holding {
  const Holding({required this.symbol, required this.quantity, required this.averageCost})
      : assert(quantity > 0);

  factory Holding.fromJson(Map<String, dynamic> json) {
    final quantity = json['qty'];
    final average = json['avg'];
    if (json['symbol'] is! String || quantity is! int || quantity < 1 || average is! int || average < 0) {
      throw const FormatException('Invalid holding');
    }
    return Holding(symbol: json['symbol'] as String, quantity: quantity, averageCost: Money(average));
  }

  final String symbol;
  final int quantity;
  final Money averageCost;

  Money get invested => averageCost * quantity;

  /// Adds [quantity] shares bought at [price]; recomputes the weighted average.
  Holding afterBuy(int quantity, Money price) {
    final totalQuantity = this.quantity + quantity;
    final totalCost = invested + price * quantity;
    return Holding(
      symbol: symbol,
      quantity: totalQuantity,
      averageCost: totalCost.dividedBy(totalQuantity),
    );
  }

  /// Removes [quantity] shares; `null` when nothing is left. Average is unchanged.
  Holding? afterSell(int quantity) {
    assert(quantity <= this.quantity);
    final remaining = this.quantity - quantity;
    if (remaining == 0) return null;
    return Holding(symbol: symbol, quantity: remaining, averageCost: averageCost);
  }

  Map<String, dynamic> toJson() => {'symbol': symbol, 'qty': quantity, 'avg': averageCost.paise};

  @override
  bool operator ==(Object other) =>
      other is Holding &&
      other.symbol == symbol &&
      other.quantity == quantity &&
      other.averageCost == averageCost;

  @override
  int get hashCode => Object.hash(symbol, quantity, averageCost);
}

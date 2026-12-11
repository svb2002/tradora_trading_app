import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

enum OrderSide {
  buy,
  sell;

  String get label => this == buy ? 'Buy' : 'Sell';
}

/// An executed market order. Immutable record of what happened.
@immutable
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.executedAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final side = OrderSide.values.asNameMap()[json['side']];
    final quantity = json['qty'];
    final price = json['price'];
    final at = DateTime.tryParse('${json['at']}');
    if (json['id'] is! String || json['symbol'] is! String || side == null) {
      throw const FormatException('Invalid order');
    }
    if (quantity is! int || quantity < 1 || price is! int || price < 0 || at == null) {
      throw const FormatException('Invalid order');
    }
    return Order(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: side,
      quantity: quantity,
      price: Money(price),
      executedAt: at,
    );
  }

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// Execution price (LTP at the moment of submission).
  final Money price;
  final DateTime executedAt;

  /// quantity × price — exact integer maths.
  Money get value => price * quantity;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'qty': quantity,
        'price': price.paise,
        'at': executedAt.toIso8601String(),
      };
}

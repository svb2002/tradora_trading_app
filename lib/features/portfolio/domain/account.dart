import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../market/domain/instrument.dart';
import 'holding.dart';
import 'order.dart';

/// Wallet + holdings + order history as **one immutable snapshot**.
///
/// Keeping the three together means a trade is a single state transition and a
/// single write to disk: after a crash or restart you can never find the
/// wallet debited without the matching holding or order.
@immutable
class Account {
  const Account({
    required this.cash,
    required this.holdings,
    required this.orders,
    required this.nextOrderNumber,
  });

  /// Demo wallet every new account starts with: ₹10,00,000.00.
  static final Money startingBalance = Money.rupees(1000000);

  /// Oldest orders are dropped beyond this to keep the stored JSON bounded.
  static const int maxStoredOrders = 500;

  factory Account.initial() => Account(
        cash: startingBalance,
        holdings: const {},
        orders: const [],
        nextOrderNumber: 1,
      );

  factory Account.fromJson(Map<String, dynamic> json) {
    final cash = json['cash'];
    if (cash is! int || cash < 0) throw const FormatException('Invalid cash balance');

    final holdings = <String, Holding>{};
    for (final raw in (json['holdings'] as List?) ?? const []) {
      try {
        final holding = Holding.fromJson(raw as Map<String, dynamic>);
        // Drop anything the app can't price (e.g. a symbol removed in a later version).
        if (Instruments.contains(holding.symbol)) holdings[holding.symbol] = holding;
      } on Object {
        continue; // one bad record must not cost the user the rest
      }
    }

    final orders = <Order>[];
    for (final raw in (json['orders'] as List?) ?? const []) {
      try {
        orders.add(Order.fromJson(raw as Map<String, dynamic>));
      } on Object {
        continue;
      }
    }

    final next = json['next'];
    return Account(
      cash: Money(cash),
      holdings: Map.unmodifiable(holdings),
      orders: List.unmodifiable(orders),
      nextOrderNumber: next is int && next > orders.length ? next : orders.length + 1,
    );
  }

  /// Available balance.
  final Money cash;

  /// Keyed by symbol, in the order positions were opened.
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<Order> orders;
  final int nextOrderNumber;

  Holding? holdingOf(String symbol) => holdings[symbol];

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;

  String get nextOrderId => 'ORD-${nextOrderNumber.toString().padLeft(5, '0')}';

  Account copyWith({
    Money? cash,
    Map<String, Holding>? holdings,
    List<Order>? orders,
    int? nextOrderNumber,
  }) =>
      Account(
        cash: cash ?? this.cash,
        holdings: holdings ?? this.holdings,
        orders: orders ?? this.orders,
        nextOrderNumber: nextOrderNumber ?? this.nextOrderNumber,
      );

  Map<String, dynamic> toJson() => {
        'v': 1,
        'cash': cash.paise,
        'next': nextOrderNumber,
        'holdings': [for (final h in holdings.values) h.toJson()],
        'orders': [for (final o in orders) o.toJson()],
      };
}

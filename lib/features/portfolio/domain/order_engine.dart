import 'package:flutter/foundation.dart';

import '../../../core/money/formatting.dart';
import '../../../core/money/money.dart';
import '../../market/domain/instrument.dart';
import 'account.dart';
import 'holding.dart';
import 'order.dart';

@immutable
class OrderRequest {
  const OrderRequest({required this.symbol, required this.side, required this.quantity});

  final String symbol;
  final OrderSide side;
  final int quantity;
}

enum OrderIssueKind { instrument, quantity, price, funds, holdings }

/// Why an order cannot be placed.
@immutable
class OrderIssue {
  const OrderIssue(this.kind, this.message);

  final OrderIssueKind kind;
  final String message;
}

sealed class OrderOutcome {
  const OrderOutcome();
}

final class OrderFilled extends OrderOutcome {
  const OrderFilled({required this.order, required this.account});

  final Order order;

  /// The account **after** the order.
  final Account account;
}

final class OrderRejected extends OrderOutcome {
  const OrderRejected(this.issue);

  final OrderIssue issue;
}

/// Pure trading rules: no Flutter, no I/O, no clock, no price source.
///
/// The ticket form calls [validate] on every keystroke / tick and the account
/// controller calls [execute] on submit. Because [execute] re-runs the same
/// [validate], the UI and the ledger can never disagree about what is allowed.
abstract final class OrderEngine {
  static OrderIssue? validate({
    required Account account,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
  }) {
    if (!Instruments.contains(symbol)) {
      return OrderIssue(OrderIssueKind.instrument, '$symbol is not available for trading');
    }
    if (quantity < 1) {
      return const OrderIssue(OrderIssueKind.quantity, 'Quantity must be at least 1');
    }
    if (!price.isPositive) {
      return const OrderIssue(OrderIssueKind.price, 'No valid price available right now');
    }

    switch (side) {
      case OrderSide.buy:
        final value = price * quantity;
        if (value > account.cash) {
          final shortBy = value - account.cash;
          return OrderIssue(
            OrderIssueKind.funds,
            'Insufficient balance: order value ${value.format()} exceeds your '
            '${account.cash.format()} (short by ${shortBy.format()})',
          );
        }
      case OrderSide.sell:
        final held = account.heldQuantity(symbol);
        if (held == 0) {
          return OrderIssue(OrderIssueKind.holdings, 'You don’t hold any $symbol shares to sell');
        }
        if (quantity > held) {
          return OrderIssue(
            OrderIssueKind.holdings,
            'You only hold $held ${held == 1 ? 'share' : 'shares'} of $symbol',
          );
        }
    }
    return null;
  }

  /// Fills [request] at [price] (the LTP at the instant of submission) and
  /// returns the next [Account], or why it was rejected. Never mutates input.
  static OrderOutcome execute(
    Account account,
    OrderRequest request, {
    required Money price,
    required DateTime now,
  }) {
    final issue = validate(
      account: account,
      symbol: request.symbol,
      side: request.side,
      quantity: request.quantity,
      price: price,
    );
    if (issue != null) return OrderRejected(issue);

    final order = Order(
      id: account.nextOrderId,
      symbol: request.symbol,
      side: request.side,
      quantity: request.quantity,
      price: price,
      executedAt: now,
    );

    final holdings = Map<String, Holding>.of(account.holdings);
    final Money cash;
    switch (request.side) {
      case OrderSide.buy:
        cash = account.cash - order.value;
        final existing = holdings[request.symbol];
        holdings[request.symbol] = existing == null
            ? Holding(symbol: request.symbol, quantity: request.quantity, averageCost: price)
            : existing.afterBuy(request.quantity, price);
      case OrderSide.sell:
        cash = account.cash + order.value;
        final remaining = holdings[request.symbol]!.afterSell(request.quantity);
        if (remaining == null) {
          holdings.remove(request.symbol);
        } else {
          holdings[request.symbol] = remaining;
        }
    }

    final orders = [order, ...account.orders];
    return OrderFilled(
      order: order,
      account: account.copyWith(
        cash: cash,
        holdings: Map.unmodifiable(holdings),
        orders: List.unmodifiable(orders.length > Account.maxStoredOrders
            ? orders.sublist(0, Account.maxStoredOrders)
            : orders),
        nextOrderNumber: account.nextOrderNumber + 1,
      ),
    );
  }
}

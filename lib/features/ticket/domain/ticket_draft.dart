import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../portfolio/domain/account.dart';
import '../../portfolio/domain/holding.dart';
import '../../portfolio/domain/order.dart';
import '../../portfolio/domain/order_engine.dart';
import '../../portfolio/domain/quantity_parser.dart';

/// Everything the ticket form needs to render, derived from raw inputs
/// (typed text, side, live LTP, account). Pure and re-evaluated on every
/// keystroke **and** every price tick, so the projected order value, the
/// inline error and the submit button can never fall out of step.
@immutable
class TicketDraft {
  TicketDraft._({
    required this.account,
    required this.symbol,
    required this.side,
    required this.quantityText,
    required this.ltp,
    required QuantityParse parsed,
    required OrderIssue? issue,
  })  : _parsed = parsed,
        _engineIssue = issue,
        quantity = parsed.quantity;

  factory TicketDraft.evaluate({
    required Account account,
    required String symbol,
    required OrderSide side,
    required String quantityText,
    required Money ltp,
  }) {
    final parsed = QuantityParse.parse(quantityText);
    final qty = parsed.quantity;
    final issue = qty == null
        ? null
        : OrderEngine.validate(account: account, symbol: symbol, side: side, quantity: qty, price: ltp);
    return TicketDraft._(
      account: account,
      symbol: symbol,
      side: side,
      quantityText: quantityText,
      ltp: ltp,
      parsed: parsed,
      issue: issue,
    );
  }

  final Account account;
  final String symbol;
  final OrderSide side;
  final String quantityText;

  /// Live last-traded price the projection is based on.
  final Money ltp;

  /// The parsed quantity, or `null` if the text is not a valid whole share count.
  final int? quantity;

  final QuantityParse _parsed;
  final OrderIssue? _engineIssue;

  /// quantity × LTP — the projected order value (exact integer maths).
  Money? get orderValue => quantity == null ? null : ltp * quantity!;

  /// Wallet balance if the order filled at the current LTP.
  Money? get balanceAfter {
    final value = orderValue;
    if (value == null) return null;
    return side == OrderSide.buy ? account.cash - value : account.cash + value;
  }

  bool get isBlank => _parsed.isBlank;

  /// Inline message explaining why the order can't be placed, if it can't.
  String? get errorMessage => _parsed.error ?? _engineIssue?.message;

  bool get canSubmit => quantity != null && _engineIssue == null;

  Holding? get holding => account.holdingOf(symbol);

  int get heldQuantity => account.heldQuantity(symbol);

  /// Largest quantity currently allowed for [side] (for the "Max" shortcut).
  int get maxQuantity {
    if (side == OrderSide.sell) return heldQuantity;
    if (!ltp.isPositive) return 0;
    final affordable = account.cash.paise ~/ ltp.paise;
    return affordable > QuantityParse.maxPerOrder ? QuantityParse.maxPerOrder : affordable;
  }
}

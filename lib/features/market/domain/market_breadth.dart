import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import 'quote.dart';

/// Advance / decline summary across a set of quotes (the "market pulse").
@immutable
class MarketBreadth {
  const MarketBreadth({
    required this.advancing,
    required this.declining,
    required this.unchanged,
    required this.averageChange,
  });

  factory MarketBreadth.from(Iterable<Quote> quotes) {
    var advancing = 0, declining = 0, unchanged = 0;
    var basisPoints = 0, count = 0;
    for (final quote in quotes) {
      switch (quote.direction) {
        case PriceDirection.up:
          advancing++;
        case PriceDirection.down:
          declining++;
        case PriceDirection.flat:
          unchanged++;
      }
      basisPoints += quote.changePercent.basisPoints;
      count++;
    }
    return MarketBreadth(
      advancing: advancing,
      declining: declining,
      unchanged: unchanged,
      // Plain integer average; display precision is 0.01% so a half-bp error is invisible.
      averageChange: Percent(count == 0 ? 0 : (basisPoints / count).round()),
    );
  }

  final int advancing;
  final int declining;
  final int unchanged;

  /// Mean of the individual changes versus previous close.
  final Percent averageChange;

  int get total => advancing + declining + unchanged;
}

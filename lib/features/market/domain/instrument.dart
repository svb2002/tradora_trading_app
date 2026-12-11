import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import 'quote.dart';

/// A tradable stock. [previousClose] is the reference price for "change" and
/// the starting price of the mock feed; [tickVolatilityBps] is the typical
/// size of one price move in basis points of the price.
@immutable
class Instrument {
  const Instrument({
    required this.symbol,
    required this.name,
    required this.previousClose,
    this.tickVolatilityBps = 2,
  });

  final String symbol;
  final String name;
  final Money previousClose;
  final int tickVolatilityBps;

  Quote get openingQuote => Quote(
        symbol: symbol,
        ltp: previousClose,
        previousClose: previousClose,
        dayHigh: previousClose,
        dayLow: previousClose,
      );
}

/// The fixed universe of ten stocks used throughout the app.
abstract final class Instruments {
  static const List<Instrument> all = [
    Instrument(symbol: 'RELIANCE', name: 'Reliance Industries', previousClose: Money(124865)),
    Instrument(symbol: 'TCS', name: 'Tata Consultancy Services', previousClose: Money(312740)),
    Instrument(symbol: 'INFY', name: 'Infosys', previousClose: Money(149275)),
    Instrument(symbol: 'HDFCBANK', name: 'HDFC Bank', previousClose: Money(100320)),
    Instrument(symbol: 'ICICIBANK', name: 'ICICI Bank', previousClose: Money(138645)),
    Instrument(symbol: 'SBIN', name: 'State Bank of India', previousClose: Money(86210), tickVolatilityBps: 3),
    Instrument(symbol: 'ITC', name: 'ITC', previousClose: Money(41855), tickVolatilityBps: 2),
    Instrument(symbol: 'LT', name: 'Larsen & Toubro', previousClose: Money(364290)),
    Instrument(symbol: 'BHARTIARTL', name: 'Bharti Airtel', previousClose: Money(195135)),
    Instrument(symbol: 'AXISBANK', name: 'Axis Bank', previousClose: Money(114880), tickVolatilityBps: 3),
  ];

  static final Map<String, Instrument> _bySymbol = {
    for (final instrument in all) instrument.symbol: instrument,
  };

  static bool contains(String symbol) => _bySymbol.containsKey(symbol);

  static Instrument? find(String symbol) => _bySymbol[symbol];

  /// Throws [ArgumentError] for a symbol outside the universe.
  static Instrument of(String symbol) {
    final instrument = _bySymbol[symbol];
    if (instrument == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown instrument');
    return instrument;
  }

  static int indexOf(String symbol) => all.indexWhere((i) => i.symbol == symbol);
}

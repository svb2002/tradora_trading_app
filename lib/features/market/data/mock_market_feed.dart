import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../domain/instrument.dart';
import '../domain/quote.dart';
import 'feed_config.dart';
import 'market_feed.dart';

/// Simulated exchange feed.
///
/// * Each stock follows a mean-reverting random walk on the NSE tick grid
///   (₹0.05) so prices wander realistically but stay near the previous close and
///   inside a ±10% circuit band.
/// * Arrivals are Poisson-distributed per stock: ticks come in irregular bursts
///   at the configured average rate, not on a metronome.
/// * Prices are generated as integer paise. Floating point is used only to draw
///   the random step, never to hold a price.
class MockMarketFeed implements MarketFeed {
  MockMarketFeed({
    double? ticksPerSecondPerStock,
    List<Instrument> instruments = Instruments.all,
    Random? random,
    Duration pulse = const Duration(milliseconds: 25),
  })  : _instruments = instruments,
        _random = random ?? Random(),
        _pulse = pulse,
        _rate = _sanitizeRate(ticksPerSecondPerStock ?? FeedConfig.defaultTicksPerSecondPerStock) {
    for (final instrument in instruments) {
      _quotes[instrument.symbol] = instrument.openingQuote;
      final previous = instrument.previousClose.paise;
      _bounds[instrument.symbol] = (
        _floorToTick(previous * (100 - _circuitPercent) ~/ 100),
        _floorToTick(previous * (100 + _circuitPercent) ~/ 100),
      );
    }
  }

  /// NSE tick size: prices move in ₹0.05 steps.
  static const int _tickPaise = 5;
  static const int _circuitPercent = 10;

  /// Fraction of the distance to the previous close recovered per tick.
  static const double _meanReversion = 0.0003;

  /// A stalled timer (backgrounded app, long GC) must not produce a huge burst.
  static const Duration _maxStep = Duration(milliseconds: 250);

  final List<Instrument> _instruments;
  final Random _random;
  final Duration _pulse;
  final Map<String, Quote> _quotes = {};
  final Map<String, (int, int)> _bounds = {};
  final StreamController<Tick> _controller = StreamController<Tick>.broadcast();
  final Stopwatch _clock = Stopwatch();

  double _rate;
  Duration _lastPulse = Duration.zero;
  Timer? _timer;

  @override
  Stream<Tick> get ticks => _controller.stream;

  @override
  List<Quote> get snapshot => List.unmodifiable(_quotes.values);

  @override
  double get ticksPerSecondPerStock => _rate;

  @override
  set ticksPerSecondPerStock(double value) => _rate = _sanitizeRate(value);

  @override
  void start() {
    if (_timer != null) return;
    _clock.start();
    _lastPulse = _clock.elapsed;
    _timer = Timer.periodic(_pulse, (_) {
      final now = _clock.elapsed;
      final elapsed = now - _lastPulse;
      _lastPulse = now;
      advance(elapsed > _maxStep ? _maxStep : elapsed);
    });
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
  }

  @override
  void dispose() {
    stop();
    _controller.close();
  }

  /// Emits the ticks that "arrived" during [elapsed]. Driven by the internal
  /// timer; exposed so tests can step the feed deterministically.
  @visibleForTesting
  void advance(Duration elapsed) {
    final lambda = _rate * elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (lambda <= 0) return;
    for (final instrument in _instruments) {
      final count = _poisson(lambda);
      for (var i = 0; i < count; i++) {
        final current = _quotes[instrument.symbol]!;
        final price = _nextPrice(instrument, current.ltp);
        _quotes[instrument.symbol] = current.withPrice(price);
        if (!_controller.isClosed) _controller.add(Tick(instrument.symbol, price));
      }
    }
  }

  Money _nextPrice(Instrument instrument, Money current) {
    final price = current.paise;
    final anchor = instrument.previousClose.paise;
    final noise = _gaussian() * price * instrument.tickVolatilityBps / 10000;
    final pull = (anchor - price) * _meanReversion;

    var steps = ((noise + pull) / _tickPaise).round();
    // Every emitted tick is a visible move; "no change" ticks add no information here.
    if (steps == 0) steps = _random.nextBool() ? 1 : -1;

    final (low, high) = _bounds[instrument.symbol]!;
    var next = (price + steps * _tickPaise).clamp(low, high);
    if (next == price) next = price >= high ? price - _tickPaise : price + _tickPaise;
    return Money(next);
  }

  /// Poisson sample via Knuth's method (fine for the small λ per pulse).
  int _poisson(double lambda) {
    final limit = exp(-lambda);
    var product = 1.0;
    var count = 0;
    do {
      count++;
      product *= _random.nextDouble();
    } while (product > limit && count < 1000);
    return count - 1;
  }

  /// Standard normal via Box–Muller.
  double _gaussian() {
    final u1 = 1 - _random.nextDouble();
    final u2 = _random.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }

  static int _floorToTick(int paise) => paise - paise % _tickPaise;

  static double _sanitizeRate(double value) {
    if (value.isNaN || value < 0) return 0;
    return value > FeedConfig.maxTicksPerSecondPerStock
        ? FeedConfig.maxTicksPerSecondPerStock
        : value;
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../domain/quote.dart';
import 'market_feed.dart';

/// Schedules [flush] to run once, aligned with the next rendered frame.
typedef FlushScheduler = void Function(VoidCallback flush);

void _scheduleOnNextFrame(VoidCallback flush) =>
    SchedulerBinding.instance.scheduleFrameCallback((_) => flush());

/// Live, observable quote for one symbol.
///
/// [value] always returns the **freshest** price (updated on every tick), while
/// listeners are only *notified* once per frame by [QuoteBoard]. A widget that
/// is built between notifications therefore never shows a stale price.
final class LiveQuote extends ChangeNotifier implements ValueListenable<Quote> {
  LiveQuote(this._quote);

  Quote _quote;

  @override
  Quote get value => _quote;

  bool get isObserved => hasListeners;

  void _apply(Tick tick) => _quote = _quote.withPrice(tick.price);

  void _publish() => notifyListeners();
}

class _Signal extends ChangeNotifier {
  bool get isObserved => hasListeners;
  void fire() => notifyListeners();
}

/// Ticks / UI refreshes per second, measured at the consumer side.
@immutable
class FeedStats {
  const FeedStats({required this.ticksPerSecond, required this.updatesPerSecond});

  static const FeedStats idle = FeedStats(ticksPerSecond: 0, updatesPerSecond: 0);

  final int ticksPerSecond;
  final int updatesPerSecond;

  @override
  bool operator ==(Object other) =>
      other is FeedStats &&
      other.ticksPerSecond == ticksPerSecond &&
      other.updatesPerSecond == updatesPerSecond;

  @override
  int get hashCode => Object.hash(ticksPerSecond, updatesPerSecond);
}

/// The single place the UI reads prices from.
///
/// Sits between the [MarketFeed] and the widgets and solves the "firehose"
/// problem: ticks may arrive hundreds of times a second, but the screen can
/// only show ~60 frames.
///
/// * **Per-symbol notifiers** – a tick for TCS only wakes widgets bound to TCS;
///   every other row is untouched.
/// * **Frame coalescing** – ticks update the stored price immediately, but
///   listeners are notified at most **once per symbol per frame**. 500 ticks/s
///   costs the same UI work as 60.
/// * **Zero work when nobody watches** – if no widget is listening (e.g. the
///   Orders tab is open) no frames are scheduled at all.
/// * **Fresh on return** – the board lives for the whole app, so a screen that
///   was away simply reads the current price when it is built again.
class QuoteBoard {
  QuoteBoard({required MarketFeed feed, FlushScheduler? scheduler})
      : _scheduler = scheduler ?? _scheduleOnNextFrame {
    for (final quote in feed.snapshot) {
      _quotes[quote.symbol] = LiveQuote(quote);
    }
    _subscription = feed.ticks.listen(_onTick);
  }

  final FlushScheduler _scheduler;
  final Map<String, LiveQuote> _quotes = {};
  final Set<LiveQuote> _dirty = {};
  final _Signal _updates = _Signal();
  final ValueNotifier<FeedStats> _stats = ValueNotifier(FeedStats.idle);

  late final StreamSubscription<Tick> _subscription;
  Timer? _statsTimer;
  bool _flushScheduled = false;
  bool _disposed = false;
  int _tickCount = 0;
  int _flushCount = 0;
  int _lastTickCount = 0;
  int _lastFlushCount = 0;

  /// Symbols the board knows about.
  Iterable<String> get symbols => _quotes.keys;

  /// Observable quote for [symbol]. Throws [ArgumentError] if unknown.
  ValueListenable<Quote> quote(String symbol) {
    final live = _quotes[symbol];
    if (live == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown instrument');
    return live;
  }

  /// Freshest price for [symbol] — what an order executes against.
  Quote latest(String symbol) => quote(symbol).value;

  /// Fires once per flush in which *any* quote changed. For aggregates
  /// (portfolio totals, market breadth, sort order) that depend on many symbols.
  Listenable get updates => _updates;

  ValueListenable<FeedStats> get stats => _stats;

  /// Begins publishing [stats] once per second (kept optional so unit tests
  /// don't leave a periodic timer running).
  void startStats() {
    _statsTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      _stats.value = FeedStats(
        ticksPerSecond: _tickCount - _lastTickCount,
        updatesPerSecond: _flushCount - _lastFlushCount,
      );
      _lastTickCount = _tickCount;
      _lastFlushCount = _flushCount;
    });
  }

  void _onTick(Tick tick) {
    final live = _quotes[tick.symbol];
    if (live == null) {
      // A feed must never be able to crash the UI with a symbol we don't list.
      if (kDebugMode) debugPrint('QuoteBoard: ignoring tick for unknown symbol ${tick.symbol}');
      return;
    }
    _tickCount++;
    live._apply(tick);
    _dirty.add(live);
    if (_flushScheduled || !_hasObservers) return;
    _flushScheduled = true;
    _scheduler(_flush);
  }

  bool get _hasObservers => _updates.isObserved || _quotes.values.any((q) => q.isObserved);

  void _flush() {
    _flushScheduled = false;
    if (_disposed || _dirty.isEmpty) return;
    final batch = _dirty.toList(growable: false);
    _dirty.clear();
    for (final live in batch) {
      live._publish();
    }
    _updates.fire();
    _flushCount++;
  }

  void dispose() {
    _disposed = true;
    _statsTimer?.cancel();
    _subscription.cancel();
    for (final live in _quotes.values) {
      live.dispose();
    }
    _updates.dispose();
    _stats.dispose();
  }
}

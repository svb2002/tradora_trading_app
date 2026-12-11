import '../domain/quote.dart';

/// The market-data source. Everything price-related in the app is derived from
/// one instance of this interface (via `QuoteBoard`), so swapping the mock for
/// a real WebSocket feed would not touch any screen.
abstract interface class MarketFeed {
  /// Current quote for every instrument — what a real feed sends when you
  /// subscribe, before the first tick.
  List<Quote> get snapshot;

  /// Broadcast stream of price ticks.
  Stream<Tick> get ticks;

  /// Target emission rate per stock (ticks/second). Adjustable at runtime.
  double get ticksPerSecondPerStock;
  set ticksPerSecondPerStock(double value);

  void start();
  void stop();
  void dispose();
}

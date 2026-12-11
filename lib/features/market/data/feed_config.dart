/// Tunables for the mock market-data feed.
abstract final class FeedConfig {
  /// Ticks per second **per stock** at launch. Override without code changes:
  /// `flutter run --dart-define=TICKS_PER_SECOND=5`.
  static const int _fromEnvironment = int.fromEnvironment('TICKS_PER_SECOND', defaultValue: 2);
  static double get defaultTicksPerSecondPerStock => _fromEnvironment.toDouble();

  /// Upper bound accepted by the feed (100/s × 10 stocks = 1,000 ticks/s).
  static const double maxTicksPerSecondPerStock = 100;

  /// Presets offered by the in-app debug sheet.
  static const List<double> presets = [1, 2, 5, 10, 25, 50];

  /// Rates at or above this are labelled "stress" in the UI (≥ 50 ticks/s total).
  static const double stressThreshold = 5;
}

import 'money.dart';

/// Display formatting for [Money] using Indian digit grouping (₹12,34,567.89).
///
/// Implemented on integers on purpose: formatting never converts to `double`.
extension MoneyFormatting on Money {
  /// `₹1,25,432.50`. [signed] prefixes positives with `+` (negatives always
  /// carry `-`). Pass `symbol: false` for dense columns where `₹` is implied.
  String format({bool signed = false, bool symbol = true}) {
    final negative = paise < 0;
    final absolute = negative ? -paise : paise;
    final body = '${_groupIndian(absolute ~/ 100)}.${(absolute % 100).toString().padLeft(2, '0')}';
    final sign = negative ? '-' : (signed && paise > 0 ? '+' : '');
    return '$sign${symbol ? '₹' : ''}$body';
  }
}

extension PercentFormatting on Percent {
  /// `+1.25%` / `-0.40%` / `0.00%`.
  String format({bool signed = true}) {
    final negative = basisPoints < 0;
    final absolute = negative ? -basisPoints : basisPoints;
    final body = '${absolute ~/ 100}.${(absolute % 100).toString().padLeft(2, '0')}%';
    if (negative) return '-$body';
    return signed && basisPoints > 0 ? '+$body' : body;
  }
}

/// 1234567 -> "12,34,567": last three digits, then groups of two.
String _groupIndian(int value) {
  final digits = value.toString();
  if (digits.length <= 3) return digits;
  final head = digits.substring(0, digits.length - 3);
  final tail = digits.substring(digits.length - 3);
  final groups = <String>[];
  var end = head.length;
  while (end > 0) {
    final start = end - 2 < 0 ? 0 : end - 2;
    groups.add(head.substring(start, end));
    end = start;
  }
  return '${groups.reversed.join(',')},$tail';
}

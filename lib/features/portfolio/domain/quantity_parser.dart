import 'package:flutter/foundation.dart';

/// Result of parsing the text typed into the quantity field.
@immutable
class QuantityParse {
  const QuantityParse.valid(int this.quantity)
      : error = null,
        isBlank = false;

  const QuantityParse.invalid(String this.error, {this.isBlank = false}) : quantity = null;

  /// Largest quantity accepted in one order (also guards integer overflow).
  static const int maxPerOrder = 100000;

  /// Strictly validates a whole, positive share count.
  ///
  /// Rejects empty input, negatives, zero, fractions (including `1.0`),
  /// exponent / garbage text and absurdly large numbers — each with its own
  /// message so the form can say *why*.
  factory QuantityParse.parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return const QuantityParse.invalid('Enter a quantity', isBlank: true);
    if (RegExp(r'^-\d*\.?\d*$').hasMatch(text) && text.length > 1) {
      return const QuantityParse.invalid('Quantity can’t be negative');
    }
    if (text.contains('.')) {
      return RegExp(r'^\d*\.\d*$').hasMatch(text)
          ? const QuantityParse.invalid('Quantity must be a whole number')
          : const QuantityParse.invalid('Enter a valid number');
    }
    if (!RegExp(r'^\d+$').hasMatch(text)) return const QuantityParse.invalid('Enter a valid number');

    final value = int.tryParse(text);
    if (value == null || value > maxPerOrder) {
      return const QuantityParse.invalid('Maximum $maxPerOrder shares per order');
    }
    if (value == 0) return const QuantityParse.invalid('Quantity must be at least 1');
    return QuantityParse.valid(value);
  }

  final int? quantity;
  final String? error;

  /// True for an empty field: show a neutral hint rather than a red error.
  final bool isBlank;

  bool get isValid => quantity != null;
}

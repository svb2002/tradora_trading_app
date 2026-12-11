/// Fixed-point money for the whole app.
///
/// An amount of Indian rupees stored as an **integer number of paise**
/// (1 rupee = 100 paise). Every price, balance, order value and P&L is a
/// [Money], so addition, subtraction and `price × quantity` are exact —
/// there is no floating-point drift to leak into the UI.
///
/// Division (average cost, percentages) is the only place rounding happens,
/// and it is always "round half away from zero" at a documented precision.
extension type const Money(int paise) {
  static const Money zero = Money(0);

  /// `Money.rupees(1250, 50)` is ₹1,250.50.
  static Money rupees(int rupees, [int paise = 0]) => Money(rupees * 100 + paise);

  /// Parses a plain decimal string such as `"1250"`, `"1250.5"` or `"-3.25"`
  /// without ever going through `double`. Returns `null` for anything else,
  /// including more than two decimal places.
  static Money? tryParse(String text) {
    final match = _decimalPattern.firstMatch(text.trim());
    if (match == null) return null;
    final whole = int.tryParse(match.group(2)!);
    if (whole == null) return null;
    final fraction = int.parse((match.group(3) ?? '').padRight(2, '0'));
    final value = whole * 100 + fraction;
    return Money(match.group(1) == '-' ? -value : value);
  }

  static Money sum(Iterable<Money> values) =>
      values.fold(zero, (total, value) => total + value);

  static Money max(Money a, Money b) => a >= b ? a : b;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  Money abs() => paise < 0 ? Money(-paise) : this;

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);

  /// Unit price × whole-share quantity.
  Money operator *(int quantity) => Money(paise * quantity);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  int compareTo(Money other) => paise.compareTo(other.paise);

  /// Splits this amount across [divisor] units (e.g. total cost → average
  /// price per share), rounded to the nearest paisa, half away from zero.
  Money dividedBy(int divisor) => Money(_divideRounded(paise, divisor));

  /// This amount as a fraction of [base], in basis points (1 bp = 0.01%),
  /// rounded half away from zero. A zero [base] yields 0 rather than throwing.
  Percent ratioTo(Money base) {
    if (base.isZero) return Percent.zero;
    return Percent(_divideRounded(paise * 10000, base.paise));
  }
}

/// A percentage held as integer **basis points** (100 bps = 1%).
extension type const Percent(int basisPoints) {
  static const Percent zero = Percent(0);

  bool get isZero => basisPoints == 0;
  bool get isNegative => basisPoints < 0;
  bool get isPositive => basisPoints > 0;
}

final RegExp _decimalPattern = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$');

/// Integer division rounded half away from zero.
int _divideRounded(int numerator, int denominator) {
  if (denominator == 0) throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
  if (denominator < 0) {
    numerator = -numerator;
    denominator = -denominator;
  }
  final quotient = numerator ~/ denominator;
  final remainder = numerator.remainder(denominator);
  if (remainder.abs() * 2 >= denominator) {
    return quotient + (numerator < 0 ? -1 : 1);
  }
  return quotient;
}

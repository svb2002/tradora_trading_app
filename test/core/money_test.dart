import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/formatting.dart';
import 'package:trading_app/core/money/money.dart';

void main() {
  group('Money arithmetic is exact', () {
    test('0.1 + 0.2 is exactly 0.3 (the classic double failure)', () {
      expect(Money.rupees(0, 10) + Money.rupees(0, 20), Money.rupees(0, 30));
      expect((Money.rupees(0, 10) + Money.rupees(0, 20)).format(), '₹0.30');
    });

    test('price × quantity never drifts, even over many additions', () {
      var total = Money.zero;
      for (var i = 0; i < 10000; i++) {
        total = total + Money.rupees(0, 10);
      }
      expect(total, Money.rupees(1000));
      expect(Money.rupees(1248, 65) * 3, Money.rupees(3745, 95));
    });

    test('comparison operators', () {
      expect(Money.rupees(5) > Money.rupees(4, 99), isTrue);
      expect(Money.rupees(5) >= Money.rupees(5), isTrue);
      expect(Money.rupees(5) < Money.rupees(5), isFalse);
      expect(Money.max(Money.rupees(1), Money.rupees(2)), Money.rupees(2));
    });
  });

  group('rounding', () {
    test('dividedBy rounds half away from zero', () {
      expect(const Money(5).dividedBy(2), const Money(3));
      expect(const Money(-5).dividedBy(2), const Money(-3));
      expect(const Money(1000).dividedBy(3), const Money(333));
      expect(const Money(1001).dividedBy(3), const Money(334));
    });

    test('ratioTo gives basis points, rounded', () {
      expect(const Money(150).ratioTo(const Money(10000)), const Percent(150)); // 1.50%
      expect(const Money(-1).ratioTo(const Money(30000)), const Percent(0)); // -0.0003%
      expect(const Money(1).ratioTo(const Money(300)), const Percent(33)); // 0.333…%
      expect(const Money(100).ratioTo(Money.zero), Percent.zero); // no divide-by-zero
    });
  });

  group('parsing', () {
    test('accepts plain decimals without touching double', () {
      expect(Money.tryParse('1250'), Money.rupees(1250));
      expect(Money.tryParse('1250.5'), Money.rupees(1250, 50));
      expect(Money.tryParse('1250.05'), Money.rupees(1250, 5));
      expect(Money.tryParse('-3.25'), Money.rupees(-3, -25));
    });

    test('rejects everything else', () {
      for (final bad in ['', 'abc', '1.234', '1e3', '1,000', '.5', '--1']) {
        expect(Money.tryParse(bad), isNull, reason: bad);
      }
    });
  });

  group('Indian formatting', () {
    test('groups as lakhs / crores', () {
      expect(Money.zero.format(), '₹0.00');
      expect(const Money(99900).format(), '₹999.00');
      expect(const Money(100000).format(), '₹1,000.00');
      expect(Money.rupees(100000).format(), '₹1,00,000.00');
      expect(Money.rupees(1234567, 89).format(), '₹12,34,567.89');
      expect(Money.rupees(123456789).format(), '₹12,34,56,789.00');
    });

    test('sign handling', () {
      expect(Money.rupees(95).format(signed: true), '+₹95.00');
      expect(Money.rupees(-95, -5).format(signed: true), '-₹95.05');
      expect(Money.zero.format(signed: true), '₹0.00');
      expect(Money.rupees(1250, 5).format(symbol: false), '1,250.05');
    });

    test('percent formatting', () {
      expect(const Percent(125).format(), '+1.25%');
      expect(const Percent(-40).format(), '-0.40%');
      expect(Percent.zero.format(), '0.00%');
      expect(const Percent(7).format(signed: false), '0.07%');
    });
  });
}

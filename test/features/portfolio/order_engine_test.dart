import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/domain/account.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/order_engine.dart';
import 'package:trading_app/features/portfolio/domain/quantity_parser.dart';

final _now = DateTime(2026, 12, 9, 10, 30);

OrderOutcome _run(Account account, OrderSide side, String symbol, int qty, Money price) =>
    OrderEngine.execute(
      account,
      OrderRequest(symbol: symbol, side: side, quantity: qty),
      price: price,
      now: _now,
    );

Account _filled(OrderOutcome outcome) => (outcome as OrderFilled).account;

void main() {
  group('buy', () {
    test('debits qty × LTP exactly and creates a holding', () {
      final outcome = _run(Account.initial(), OrderSide.buy, 'RELIANCE', 7, Money.rupees(1248, 65));
      final account = _filled(outcome);

      expect(account.cash, Account.startingBalance - Money.rupees(8740, 55)); // 7 × 1248.65
      expect(account.holdings['RELIANCE'], Holding(symbol: 'RELIANCE', quantity: 7, averageCost: Money.rupees(1248, 65)));
      expect(account.orders.single.value, Money.rupees(8740, 55));
      expect(account.orders.single.id, 'ORD-00001');
      expect(account.nextOrderNumber, 2);
    });

    test('second buy updates quantity and volume-weighted average cost', () {
      var account = _filled(_run(Account.initial(), OrderSide.buy, 'TCS', 10, Money.rupees(3000)));
      account = _filled(_run(account, OrderSide.buy, 'TCS', 30, Money.rupees(3100)));

      final holding = account.holdings['TCS']!;
      expect(holding.quantity, 40);
      expect(holding.averageCost, Money.rupees(3075)); // (10×3000 + 30×3100) / 40
      expect(holding.invested, Money.rupees(123000));
    });

    test('average cost is rounded to the paisa, half away from zero', () {
      var account = _filled(_run(Account.initial(), OrderSide.buy, 'ITC', 1, const Money(10000)));
      account = _filled(_run(account, OrderSide.buy, 'ITC', 2, const Money(10005)));
      // (10000 + 2×10005) / 3 = 10003.33… paise
      expect(account.holdings['ITC']!.averageCost, const Money(10003));
    });

    test('exactly affordable is allowed, one paisa more is not', () {
      final account = Account.initial().copyWith(cash: Money.rupees(1000));
      expect(_run(account, OrderSide.buy, 'SBIN', 10, Money.rupees(100)), isA<OrderFilled>());

      final rejected = _run(account, OrderSide.buy, 'SBIN', 10, Money.rupees(100, 5));
      expect(rejected, isA<OrderRejected>());
      final issue = (rejected as OrderRejected).issue;
      expect(issue.kind, OrderIssueKind.funds);
      expect(issue.message, contains('short by ₹0.50'));
    });

    test('a rejected order changes nothing', () {
      final account = Account.initial().copyWith(cash: Money.rupees(10));
      final outcome = _run(account, OrderSide.buy, 'LT', 1, Money.rupees(3642));
      expect(outcome, isA<OrderRejected>());
      expect(account.cash, Money.rupees(10));
      expect(account.holdings, isEmpty);
      expect(account.orders, isEmpty);
    });
  });

  group('sell', () {
    Account holding(int qty, Money avg) => Account.initial().copyWith(
          cash: Money.rupees(1000),
          holdings: {'INFY': Holding(symbol: 'INFY', quantity: qty, averageCost: avg)},
        );

    test('credits proceeds, reduces quantity, keeps average cost', () {
      final account = _filled(_run(holding(10, Money.rupees(1400)), OrderSide.sell, 'INFY', 4, Money.rupees(1500)));
      expect(account.cash, Money.rupees(1000) + Money.rupees(6000));
      expect(account.holdings['INFY']!.quantity, 6);
      expect(account.holdings['INFY']!.averageCost, Money.rupees(1400));
    });

    test('selling the whole position removes the holding', () {
      final account = _filled(_run(holding(10, Money.rupees(1400)), OrderSide.sell, 'INFY', 10, Money.rupees(1400)));
      expect(account.holdings, isEmpty);
    });

    test('cannot sell more than held, or something never bought', () {
      final tooMany = _run(holding(10, Money.rupees(1400)), OrderSide.sell, 'INFY', 11, Money.rupees(1500));
      expect((tooMany as OrderRejected).issue.message, 'You only hold 10 shares of INFY');

      final none = _run(holding(10, Money.rupees(1400)), OrderSide.sell, 'TCS', 1, Money.rupees(3000));
      expect((none as OrderRejected).issue.kind, OrderIssueKind.holdings);
    });
  });

  group('guard rails', () {
    test('unknown symbol and non-positive price are rejected', () {
      expect(_run(Account.initial(), OrderSide.buy, 'GME', 1, Money.rupees(10)), isA<OrderRejected>());
      expect(_run(Account.initial(), OrderSide.buy, 'TCS', 1, Money.zero), isA<OrderRejected>());
      expect(_run(Account.initial(), OrderSide.buy, 'TCS', 0, Money.rupees(10)), isA<OrderRejected>());
    });

    test('order history keeps newest first and is capped', () {
      var account = Account.initial();
      for (var i = 0; i < Account.maxStoredOrders + 5; i++) {
        account = _filled(_run(account, OrderSide.buy, 'ITC', 1, const Money(100)));
      }
      expect(account.orders.length, Account.maxStoredOrders);
      expect(account.orders.first.id, 'ORD-${(Account.maxStoredOrders + 5).toString().padLeft(5, '0')}');
    });
  });

  group('account json', () {
    test('round-trips', () {
      var account = _filled(_run(Account.initial(), OrderSide.buy, 'AXISBANK', 12, Money.rupees(1148, 80)));
      account = _filled(_run(account, OrderSide.sell, 'AXISBANK', 2, Money.rupees(1150)));
      final restored = Account.fromJson(account.toJson());

      expect(restored.cash, account.cash);
      expect(restored.holdings, account.holdings);
      expect(restored.orders.map((o) => o.id), account.orders.map((o) => o.id));
      expect(restored.orders.first.executedAt, _now);
      expect(restored.nextOrderNumber, account.nextOrderNumber);
    });

    test('drops unknown symbols and malformed rows but keeps the rest', () {
      final account = Account.fromJson({
        'cash': 5000,
        'holdings': [
          {'symbol': 'GME', 'qty': 1, 'avg': 100},
          {'symbol': 'TCS', 'qty': -4, 'avg': 100},
          'garbage',
          {'symbol': 'TCS', 'qty': 2, 'avg': 310000},
        ],
        'orders': [<String, dynamic>{}, 7],
      });
      expect(account.holdings.keys, ['TCS']);
      expect(account.orders, isEmpty);
    });

    test('rejects a payload without a valid balance', () {
      expect(() => Account.fromJson({'cash': 'lots'}), throwsFormatException);
      expect(() => Account.fromJson({'cash': -1}), throwsFormatException);
    });
  });

  group('quantity parsing', () {
    test('accepts whole positive numbers', () {
      expect(QuantityParse.parse('1').quantity, 1);
      expect(QuantityParse.parse(' 25 ').quantity, 25);
      expect(QuantityParse.parse('007').quantity, 7);
      expect(QuantityParse.parse('${QuantityParse.maxPerOrder}').quantity, QuantityParse.maxPerOrder);
    });

    test('explains every kind of bad input', () {
      expect(QuantityParse.parse('').isBlank, isTrue);
      expect(QuantityParse.parse('0').error, 'Quantity must be at least 1');
      expect(QuantityParse.parse('-3').error, contains('negative'));
      expect(QuantityParse.parse('-1.5').error, contains('negative'));
      expect(QuantityParse.parse('1.5').error, 'Quantity must be a whole number');
      expect(QuantityParse.parse('1.0').error, 'Quantity must be a whole number');
      expect(QuantityParse.parse('5.').error, 'Quantity must be a whole number');
      expect(QuantityParse.parse('-').error, 'Enter a valid number');
      expect(QuantityParse.parse('1e3').error, 'Enter a valid number');
      expect(QuantityParse.parse('1.2.3').error, 'Enter a valid number');
      expect(QuantityParse.parse('${QuantityParse.maxPerOrder + 1}').error, contains('Maximum'));
      expect(QuantityParse.parse('99999999999999999999999').error, contains('Maximum'));
    });
  });
}

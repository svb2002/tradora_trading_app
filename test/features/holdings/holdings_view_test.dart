import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/holdings/domain/holdings_view.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';

Valuation _v(String symbol, int qty, Money avg, Money ltp) =>
    Valuation(Holding(symbol: symbol, quantity: qty, averageCost: avg), ltp);

void main() {
  group('valuation', () {
    test('P&L and percentage are exact', () {
      final v = _v('RELIANCE', 7, Money.rupees(1248, 65), Money.rupees(1251, 40));
      expect(v.invested, Money.rupees(8740, 55));
      expect(v.currentValue, Money.rupees(8759, 80));
      expect(v.pnl, Money.rupees(19, 25));
      expect(v.pnlPercent, const Percent(22)); // 0.2202…% → 0.22%
    });

    test('a loss is negative and a zero cost basis never divides by zero', () {
      expect(_v('ITC', 10, Money.rupees(420), Money.rupees(410)).pnl, Money.rupees(-100));
      expect(_v('ITC', 10, Money.zero, Money.rupees(410)).pnlPercent, Percent.zero);
    });
  });

  group('sorting', () {
    final rows = [
      _v('SBIN', 10, Money.rupees(850), Money.rupees(860)), // pnl +100, value 8600
      _v('TCS', 2, Money.rupees(3100), Money.rupees(3000)), // pnl -200, value 6000
      _v('ITC', 100, Money.rupees(400), Money.rupees(402)), // pnl +200, value 40200
    ];

    test('default is P&L descending', () {
      expect(HoldingSort.initial.field, HoldingSortField.pnl);
      expect(HoldingSort.initial.ascending, isFalse);
      expect(sortedSymbols(rows, HoldingSort.initial), ['ITC', 'SBIN', 'TCS']);
    });

    test('tapping the active chip flips direction; tapping another uses its natural direction', () {
      var sort = HoldingSort.initial.tap(HoldingSortField.pnl);
      expect(sortedSymbols(rows, sort), ['TCS', 'SBIN', 'ITC']);

      sort = sort.tap(HoldingSortField.symbol);
      expect(sort.ascending, isTrue, reason: 'symbols read A→Z first');
      expect(sortedSymbols(rows, sort), ['ITC', 'SBIN', 'TCS']);

      sort = sort.tap(HoldingSortField.value);
      expect(sort.ascending, isFalse, reason: 'value reads biggest first');
      expect(sortedSymbols(rows, sort), ['ITC', 'SBIN', 'TCS']);
      expect(sortedSymbols(rows, sort.tap(HoldingSortField.value)), ['TCS', 'SBIN', 'ITC']);
    });

    test('ties break by symbol so equal rows never flicker', () {
      final tied = [
        _v('TCS', 1, Money.rupees(100), Money.rupees(110)),
        _v('ITC', 1, Money.rupees(100), Money.rupees(110)),
      ];
      expect(sortedSymbols(tied, HoldingSort.initial), ['ITC', 'TCS']);
      expect(sortedSymbols(tied.reversed, HoldingSort.initial), ['ITC', 'TCS']);
    });

    test('a row crossing from loss to gain moves up as the price moves', () {
      Holding sbin() => Holding(symbol: 'SBIN', quantity: 10, averageCost: Money.rupees(850));
      Holding itc() => Holding(symbol: 'ITC', quantity: 10, averageCost: Money.rupees(400));

      var order = sortedSymbols([Valuation(sbin(), Money.rupees(845)), Valuation(itc(), Money.rupees(401))], HoldingSort.initial);
      expect(order, ['ITC', 'SBIN']); // SBIN is at a loss

      order = sortedSymbols([Valuation(sbin(), Money.rupees(860)), Valuation(itc(), Money.rupees(401))], HoldingSort.initial);
      expect(order, ['SBIN', 'ITC']); // SBIN crossed into profit and overtook ITC
    });
  });

  group('portfolio summary', () {
    test('equals the exact sum of the rows at any price', () {
      final rows = [
        _v('RELIANCE', 7, Money.rupees(1248, 65), Money.rupees(1251, 40)),
        _v('TCS', 3, Money.rupees(3127, 40), Money.rupees(3120, 15)),
        _v('SBIN', 111, Money.rupees(862, 10), Money.rupees(865, 5)),
      ];
      final summary = PortfolioSummary.from(rows);

      expect(summary.invested, Money.sum(rows.map((r) => r.invested)));
      expect(summary.currentValue, Money.sum(rows.map((r) => r.currentValue)));
      expect(summary.pnl, Money.sum(rows.map((r) => r.pnl)), reason: 'no rounding drift between rows and total');
      expect(summary.pnlPercent, summary.pnl.ratioTo(summary.invested));
    });

    test('empty portfolio is all zeros', () {
      final summary = PortfolioSummary.from(const []);
      expect(summary.pnl, Money.zero);
      expect(summary.pnlPercent, Percent.zero);
    });
  });
}

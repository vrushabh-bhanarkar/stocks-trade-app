import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';

void main() {
  group('MoneyMath', () {
    test('performs exact decimal arithmetic without floating-point drift', () {
      final a = Decimal.parse('0.10');
      final b = Decimal.parse('0.20');
      expect(a + b, Decimal.parse('0.30'));

      final price = Decimal.parse('2945.55');
      final qty = Decimal.fromInt(3);
      expect(price * qty, Decimal.parse('8836.65'));
    });

    test('rounds half-up accurately for positive and negative values', () {
      expect(
        MoneyMath.roundHalfUp(Decimal.parse('12.345'), scale: 2),
        Decimal.parse('12.35'),
      );
      expect(
        MoneyMath.roundHalfUp(Decimal.parse('12.344'), scale: 2),
        Decimal.parse('12.34'),
      );
      expect(
        MoneyMath.roundHalfUp(Decimal.parse('-12.345'), scale: 2),
        Decimal.parse('-12.35'),
      );
    });

    test('rounds to NSE 0.05 tick increments', () {
      expect(
        MoneyMath.roundToTick(Decimal.parse('100.03')),
        Decimal.parse('100.05'),
      );
      expect(
        MoneyMath.roundToTick(Decimal.parse('100.02')),
        Decimal.parse('100.00'),
      );
      expect(
        MoneyMath.roundToTick(Decimal.parse('2945.525')),
        Decimal.parse('2945.55'),
      );
    });

    test('formats Indian currency grouping with signs accurately', () {
      expect(MoneyMath.formatInr(Decimal.parse('500000')), '₹5,00,000.00');
      expect(MoneyMath.formatInr(Decimal.parse('12345678.9')), '₹1,23,45,678.90');
      expect(
        MoneyMath.formatInr(Decimal.parse('-1234.50')),
        '-₹1,234.50',
      );
      expect(
        MoneyMath.formatInr(Decimal.parse('1234.50'), showSign: true),
        '+₹1,234.50',
      );
      expect(
        MoneyMath.formatInr(Decimal.zero, showSign: true),
        '₹0.00',
      );
    });

    test('formats percentages accurately', () {
      expect(MoneyMath.formatPercent(Decimal.parse('1.234')), '+1.23%');
      expect(MoneyMath.formatPercent(Decimal.parse('-0.5')), '-0.50%');
      expect(MoneyMath.formatPercent(Decimal.zero), '0.00%');
    });
  });
}

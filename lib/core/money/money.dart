import 'package:decimal/decimal.dart';

/// Exact decimal money & percentage math utilities with zero floating-point drift.
class MoneyMath {
  MoneyMath._();

  static final Decimal zero = Decimal.zero;
  static final Decimal hundred = Decimal.fromInt(100);
  static final Decimal tickStep = Decimal.parse('0.05');
  static final Decimal _half = Decimal.parse('0.5');

  /// Rounds [value] half-up to [scale] decimal places.
  static Decimal roundHalfUp(Decimal value, {int scale = 2}) {
    final shiftFactor = Decimal.ten.pow(scale).toDecimal();
    final shifted = value * shiftFactor;
    final rounded = shifted < Decimal.zero
        ? -((-shifted) + _half).floor()
        : (shifted + _half).floor();
    return (rounded / shiftFactor).toDecimal(
      scaleOnInfinitePrecision: scale,
    );
  }

  /// Divides [numerator] by [denominator] and rounds half-up to [scale] decimal places.
  static Decimal divideRound(
    Decimal numerator,
    Decimal denominator, {
    int scale = 2,
  }) {
    if (denominator == Decimal.zero) {
      return Decimal.zero;
    }
    final highPrecision = (numerator / denominator).toDecimal(
      scaleOnInfinitePrecision: scale + 8,
    );
    return roundHalfUp(highPrecision, scale: scale);
  }

  /// Computes percentage change: ((current - base) / base) * 100 rounded to 2dp.
  static Decimal percentChange(Decimal current, Decimal base) {
    if (base == Decimal.zero) {
      return Decimal.zero;
    }
    final diff = current - base;
    return divideRound(diff * hundred, base, scale: 2);
  }

  /// Rounds a price to the nearest NSE tick size (₹0.05).
  static Decimal roundToTick(Decimal value) {
    final twenty = Decimal.fromInt(20);
    final scaled = value * twenty;
    final rounded = (scaled + _half).floor();
    return (rounded / twenty).toDecimal(scaleOnInfinitePrecision: 2);
  }

  /// Formats [amount] using Indian numbering groups (e.g. ₹1,23,456.78).
  static String formatInr(
    Decimal amount, {
    bool showSign = false,
    bool includeSymbol = true,
    int decimals = 2,
  }) {
    final rounded = roundHalfUp(amount, scale: decimals);
    final isNeg = rounded < Decimal.zero;
    final absVal = rounded.abs();
    final fixed = absVal.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts.length > 1 ? '.${parts[1]}' : '';
    final grouped = _formatIndianGrouping(intPart);

    final prefix = isNeg
        ? '-'
        : (showSign && rounded > Decimal.zero ? '+' : '');
    final currency = includeSymbol ? '₹' : '';
    return '$prefix$currency$grouped$decPart';
  }

  /// Formats a percentage value (e.g. +1.24%, -0.50%, 0.00%).
  static String formatPercent(Decimal percent, {bool showSign = true}) {
    final rounded = roundHalfUp(percent, scale: 2);
    final isNeg = rounded < Decimal.zero;
    final absStr = rounded.abs().toStringAsFixed(2);
    final prefix = isNeg
        ? '-'
        : (showSign && rounded > Decimal.zero ? '+' : '');
    return '$prefix$absStr%';
  }

  static String _formatIndianGrouping(String digits) {
    if (digits.length <= 3) {
      return digits;
    }
    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.add(remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.add(remaining);
    }
    return '${groups.reversed.join(',')},$lastThree';
  }
}

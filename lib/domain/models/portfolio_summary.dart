import 'package:decimal/decimal.dart';
import '../../core/money/money.dart';

/// Live aggregate valuation across all open holdings.
class PortfolioSummary {
  const PortfolioSummary({
    required this.totalInvested,
    required this.currentValue,
    required this.totalPnl,
    required this.totalPnlPercent,
    required this.holdingsCount,
  });

  static final PortfolioSummary empty = PortfolioSummary(
    totalInvested: Decimal.zero,
    currentValue: Decimal.zero,
    totalPnl: Decimal.zero,
    totalPnlPercent: Decimal.zero,
    holdingsCount: 0,
  );

  final Decimal totalInvested;
  final Decimal currentValue;
  final Decimal totalPnl;
  final Decimal totalPnlPercent;
  final int holdingsCount;

  bool get isGain => totalPnl >= Decimal.zero;

  @override
  bool operator ==(Object other) {
    return other is PortfolioSummary &&
        other.totalInvested == totalInvested &&
        other.currentValue == currentValue &&
        other.totalPnl == totalPnl &&
        other.totalPnlPercent == totalPnlPercent &&
        other.holdingsCount == holdingsCount;
  }

  @override
  int get hashCode => Object.hash(
        totalInvested,
        currentValue,
        totalPnl,
        totalPnlPercent,
        holdingsCount,
      );

  factory PortfolioSummary.fromTotals({
    required Decimal totalInvested,
    required Decimal currentValue,
    required int holdingsCount,
  }) {
    final totalPnl = currentValue - totalInvested;
    final totalPnlPercent =
        MoneyMath.percentChange(currentValue, totalInvested);
    return PortfolioSummary(
      totalInvested: totalInvested,
      currentValue: currentValue,
      totalPnl: totalPnl,
      totalPnlPercent: totalPnlPercent,
      holdingsCount: holdingsCount,
    );
  }
}

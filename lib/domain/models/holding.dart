import 'package:decimal/decimal.dart';
import '../../core/money/money.dart';

/// A user's open position in a stock, using exact Decimal invested cost.
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.totalInvested,
  });

  final String symbol;
  final int quantity;
  final Decimal totalInvested;

  /// Weighted average cost per share (exact rational divided to 4dp, displayed at 2dp).
  Decimal get averageCost => MoneyMath.divideRound(
        totalInvested,
        Decimal.fromInt(quantity),
        scale: 4,
      );

  Decimal currentValue(Decimal ltp) => ltp * Decimal.fromInt(quantity);

  Decimal pnl(Decimal ltp) => currentValue(ltp) - totalInvested;

  Decimal pnlPercent(Decimal ltp) =>
      MoneyMath.percentChange(currentValue(ltp), totalInvested);

  Holding copyWith({
    int? quantity,
    Decimal? totalInvested,
  }) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      totalInvested: totalInvested ?? this.totalInvested,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'symbol': symbol,
        'quantity': quantity,
        'totalInvested': totalInvested.toString(),
      };

  factory Holding.fromJson(Map<String, dynamic> json) {
    return Holding(
      symbol: json['symbol'] as String,
      quantity: json['quantity'] as int,
      totalInvested: Decimal.parse(json['totalInvested'] as String),
    );
  }
}

import 'package:decimal/decimal.dart';
import '../../core/money/money.dart';

/// Direction of the most recent price tick relative to the previous LTP.
enum TickDirection { up, down, flat }

/// Immutable live market quote for a single stock symbol.
class StockQuote {
  const StockQuote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.lastDirection,
    required this.tickSequence,
    required this.updatedAt,
    this.history = const <double>[],
  });

  final String symbol;
  final Decimal ltp;
  final Decimal previousClose;
  final TickDirection lastDirection;
  final int tickSequence;
  final DateTime updatedAt;

  /// Recent price points for lightweight sparkline visualization (max 28).
  final List<double> history;

  Decimal get change => ltp - previousClose;

  Decimal get changePercent => MoneyMath.percentChange(ltp, previousClose);

  bool get isGain => change >= Decimal.zero;

  StockQuote copyWith({
    Decimal? ltp,
    Decimal? previousClose,
    TickDirection? lastDirection,
    int? tickSequence,
    DateTime? updatedAt,
    List<double>? history,
  }) {
    return StockQuote(
      symbol: symbol,
      ltp: ltp ?? this.ltp,
      previousClose: previousClose ?? this.previousClose,
      lastDirection: lastDirection ?? this.lastDirection,
      tickSequence: tickSequence ?? this.tickSequence,
      updatedAt: updatedAt ?? this.updatedAt,
      history: history ?? this.history,
    );
  }
}

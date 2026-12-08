import 'dart:async';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/stock_catalog.dart';
import '../core/money/money.dart';
import '../domain/models/stock_quote.dart';
import '../domain/models/tick_rate.dart';

/// Single source of truth for live market prices across the entire app.
///
/// Each stock symbol owns an independent [ValueNotifier<StockQuote>] so UI
/// rows and cells rebuild strictly when their own symbol ticks.
class MarketFeed {
  static const int _maxHistoryLength = 28;

  MarketFeed({
    FeedTickRate initialRate = FeedTickRate.normal,
    Random? random,
    bool autoStart = true,
  }) : _random = random ?? Random() {
    final now = DateTime.now();
    for (final stock in StockCatalog.stocks) {
      final direction = stock.initialPrice > stock.previousClose
          ? TickDirection.up
          : (stock.initialPrice < stock.previousClose
              ? TickDirection.down
              : TickDirection.flat);
      _quotes[stock.symbol] = ValueNotifier<StockQuote>(
        StockQuote(
          symbol: stock.symbol,
          ltp: stock.initialPrice,
          previousClose: stock.previousClose,
          lastDirection: direction,
          tickSequence: 0,
          updatedAt: now,
          history: _seedSparkline(
            stock.previousClose.toDouble(),
            stock.initialPrice.toDouble(),
            stock.symbol.hashCode,
          ),
        ),
      );
    }
    _tickRate = ValueNotifier<FeedTickRate>(initialRate);
    _cycleOrder = List<String>.from(StockCatalog.allSymbols)..shuffle(_random);

    if (autoStart && initialRate != FeedTickRate.paused) {
      start();
    }
  }

  final Random _random;
  final Map<String, ValueNotifier<StockQuote>> _quotes =
      <String, ValueNotifier<StockQuote>>{};

  late final ValueNotifier<FeedTickRate> _tickRate;
  final ValueNotifier<int> _totalTicksEmitted = ValueNotifier<int>(0);
  final ValueNotifier<int> _observedTicksPerSecond = ValueNotifier<int>(0);

  Timer? _timer;
  Timer? _rateMeterTimer;
  int _ticksInCurrentWindow = 0;
  late List<String> _cycleOrder;
  int _cycleIndex = 0;
  bool _disposed = false;

  ValueListenable<FeedTickRate> get tickRateListenable => _tickRate;
  FeedTickRate get tickRate => _tickRate.value;

  ValueListenable<int> get totalTicksEmittedListenable => _totalTicksEmitted;
  ValueListenable<int> get observedTicksPerSecondListenable =>
      _observedTicksPerSecond;

  /// Returns a [ValueListenable] scoped strictly to [symbol].
  ValueListenable<StockQuote> quoteListenable(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return notifier;
  }

  /// Synchronously reads the latest quote for [symbol].
  StockQuote quoteFor(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return notifier.value;
  }

  void start() {
    if (_disposed) return;
    _timer?.cancel();
    _rateMeterTimer?.cancel();

    final rate = _tickRate.value;
    if (rate == FeedTickRate.paused) {
      _observedTicksPerSecond.value = 0;
      return;
    }

    final totalPerSec = rate.totalTicksPerSecond;
    final int intervalMs;
    final int batchSize;
    if (totalPerSec <= 50) {
      intervalMs = (1000 / totalPerSec).round().clamp(16, 1000);
      batchSize = 1;
    } else {
      intervalMs = 20;
      batchSize = (totalPerSec / 50).ceil();
    }

    _timer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      for (var i = 0; i < batchSize; i++) {
        emitNextTick();
      }
    });

    _rateMeterTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _observedTicksPerSecond.value = _ticksInCurrentWindow;
      _ticksInCurrentWindow = 0;
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _rateMeterTimer?.cancel();
    _rateMeterTimer = null;
    _ticksInCurrentWindow = 0;
    _observedTicksPerSecond.value = 0;
  }

  void setTickRate(FeedTickRate rate) {
    if (_disposed || _tickRate.value == rate) return;
    _tickRate.value = rate;
    if (rate == FeedTickRate.paused) {
      stop();
    } else {
      start();
    }
  }

  /// Emits one tick for the next symbol in the shuffled round-robin cycle.
  @visibleForTesting
  void emitNextTick() {
    if (_disposed) return;
    if (_cycleIndex >= _cycleOrder.length) {
      _cycleOrder.shuffle(_random);
      _cycleIndex = 0;
    }
    final symbol = _cycleOrder[_cycleIndex++];
    emitTickFor(symbol);
  }

  /// Generates and emits a realistic tick for [symbol].
  void emitTickFor(String symbol) {
    if (_disposed) return;
    final notifier = _quotes[symbol];
    if (notifier == null) return;

    final current = notifier.value;
    final nextLtp = _computeNextPrice(current);
    final TickDirection direction;
    if (nextLtp > current.ltp) {
      direction = TickDirection.up;
    } else if (nextLtp < current.ltp) {
      direction = TickDirection.down;
    } else {
      direction = TickDirection.flat;
    }

    notifier.value = current.copyWith(
      ltp: nextLtp,
      lastDirection: direction,
      tickSequence: current.tickSequence + 1,
      updatedAt: DateTime.now(),
      history: _appendHistory(current.history, nextLtp.toDouble()),
    );
    _ticksInCurrentWindow++;
    _totalTicksEmitted.value = _totalTicksEmitted.value + 1;
  }

  /// Deterministically updates a quote's LTP (used in unit/widget tests).
  @visibleForTesting
  void setPrice(String symbol, Decimal newLtp) {
    if (_disposed) return;
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    final current = notifier.value;
    final rounded = MoneyMath.roundHalfUp(newLtp, scale: 2);
    final TickDirection direction;
    if (rounded > current.ltp) {
      direction = TickDirection.up;
    } else if (rounded < current.ltp) {
      direction = TickDirection.down;
    } else {
      direction = TickDirection.flat;
    }
    notifier.value = current.copyWith(
      ltp: rounded,
      lastDirection: direction,
      tickSequence: current.tickSequence + 1,
      updatedAt: DateTime.now(),
      history: _appendHistory(current.history, rounded.toDouble()),
    );
    _totalTicksEmitted.value = _totalTicksEmitted.value + 1;
  }

  Decimal _computeNextPrice(StockQuote current) {
    // Mean-reverting random walk in basis points (-25 to +25 bps),
    // rounded to NSE ₹0.05 tick increments.
    final driftBps = (_random.nextDouble() * 50.0) - 25.0;
    final pctFromPrevClose = MoneyMath.percentChange(
      current.ltp,
      current.previousClose,
    ).toDouble();

    // Gentle pull back if price drifts > 6% away from previous close.
    final meanReversionBps = -pctFromPrevClose * 0.8;
    final totalBps = driftBps + meanReversionBps;

    // Integer bps scaling keeps the final tick step exact in Decimal.
    final bpsInt = totalBps.round();
    final factor =
        Decimal.one + Decimal.fromInt(bpsInt).shift(-4); // bps * 0.0001
    var candidate = MoneyMath.roundToTick(current.ltp * factor);

    // Ensure non-flat move when candidate accidentally rounds to same price.
    if (candidate == current.ltp && _random.nextDouble() < 0.85) {
      final step = _random.nextBool()
          ? MoneyMath.tickStep
          : -MoneyMath.tickStep;
      candidate = current.ltp + step;
    }

    final floorPrice = Decimal.one;
    return candidate < floorPrice ? floorPrice : candidate;
  }

  List<double> _appendHistory(List<double> existing, double nextVal) {
    final next = List<double>.from(existing)..add(nextVal);
    if (next.length > _maxHistoryLength) {
      next.removeRange(0, next.length - _maxHistoryLength);
    }
    return List<double>.unmodifiable(next);
  }

  List<double> _seedSparkline(double start, double end, int seed) {
    final r = Random(seed);
    const count = 16;
    final pts = <double>[];
    for (var i = 0; i < count; i++) {
      final t = i / (count - 1);
      final base = start + (end - start) * t;
      final jitter = i == 0 || i == count - 1
          ? 0.0
          : (r.nextDouble() - 0.5) * (start * 0.004);
      pts.add(base + jitter);
    }
    return List<double>.unmodifiable(pts);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    stop();
    for (final notifier in _quotes.values) {
      notifier.dispose();
    }
    _tickRate.dispose();
    _totalTicksEmitted.dispose();
    _observedTicksPerSecond.dispose();
  }
}

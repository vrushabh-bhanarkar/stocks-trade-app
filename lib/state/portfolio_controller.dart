import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/stock_catalog.dart';
import '../core/money/money.dart';
import '../domain/models/holding.dart';
import '../domain/models/order.dart';
import '../domain/models/portfolio_summary.dart';
import '../services/market_feed.dart';
import '../services/persistence_service.dart';

enum HoldingsSortField { pnl, symbol, currentValue }

/// Result returned when placing a simulated market order.
class OrderExecutionResult {
  const OrderExecutionResult._({
    required this.isSuccess,
    this.order,
    this.errorMessage,
  });

  final bool isSuccess;
  final OrderRecord? order;
  final String? errorMessage;

  factory OrderExecutionResult.success(OrderRecord order) {
    return OrderExecutionResult._(isSuccess: true, order: order);
  }

  factory OrderExecutionResult.failure(String message) {
    return OrderExecutionResult._(isSuccess: false, errorMessage: message);
  }
}

/// Manages wallet balance, open holdings, order execution, and live P&L sorting.
class PortfolioController extends ChangeNotifier {
  PortfolioController({
    required this._marketFeed,
    required this._persistence,
  }) {
    _loadInitialState();
  }

  final MarketFeed _marketFeed;
  final PersistenceService _persistence;

  final Map<String, Holding> _holdings = <String, Holding>{};
  final Map<String, VoidCallback> _quoteListeners = <String, VoidCallback>{};
  final List<OrderRecord> _orders = <OrderRecord>[];

  late final ValueNotifier<Decimal> _walletBalanceNotifier;
  final ValueNotifier<PortfolioSummary> _summaryNotifier =
      ValueNotifier<PortfolioSummary>(PortfolioSummary.empty);
  final ValueNotifier<List<String>> _sortedSymbolsNotifier =
      ValueNotifier<List<String>>(<String>[]);
  final ValueNotifier<List<OrderRecord>> _ordersNotifier =
      ValueNotifier<List<OrderRecord>>(<OrderRecord>[]);

  HoldingsSortField _sortField = HoldingsSortField.pnl;
  bool _sortAscending = false; // Default: P&L descending.
  int _orderSeq = 0;

  ValueListenable<Decimal> get walletBalanceListenable =>
      _walletBalanceNotifier;
  Decimal get walletBalance => _walletBalanceNotifier.value;

  ValueListenable<PortfolioSummary> get summaryListenable => _summaryNotifier;
  PortfolioSummary get summary => _summaryNotifier.value;

  ValueListenable<List<String>> get sortedSymbolsListenable =>
      _sortedSymbolsNotifier;
  List<String> get sortedSymbols => _sortedSymbolsNotifier.value;

  ValueListenable<List<OrderRecord>> get ordersListenable => _ordersNotifier;
  List<OrderRecord> get orders => _ordersNotifier.value;

  HoldingsSortField get sortField => _sortField;
  bool get sortAscending => _sortAscending;

  Holding? holdingFor(String symbol) => _holdings[symbol];

  int heldQuantityFor(String symbol) => _holdings[symbol]?.quantity ?? 0;

  void _loadInitialState() {
    _walletBalanceNotifier =
        ValueNotifier<Decimal>(_persistence.loadWalletBalance());

    final loadedHoldings = _persistence.loadHoldings();
    for (final holding in loadedHoldings) {
      if (StockCatalog.contains(holding.symbol) && holding.quantity > 0) {
        _holdings[holding.symbol] = holding;
        _attachQuoteListener(holding.symbol);
      }
    }

    _orders.addAll(_persistence.loadOrders());
    _ordersNotifier.value = List<OrderRecord>.unmodifiable(_orders);

    _recomputeLiveMetrics(forceOrderEmit: true);
  }

  void setSort(HoldingsSortField field, {bool? ascending}) {
    final nextAsc = ascending ??
        (field == _sortField
            ? !_sortAscending
            : (field == HoldingsSortField.symbol));
    if (_sortField == field && _sortAscending == nextAsc) return;
    _sortField = field;
    _sortAscending = nextAsc;
    notifyListeners();
    _recomputeLiveMetrics(forceOrderEmit: true);
  }

  /// Validates an integer quantity string strictly (no decimals, <= 0, or junk).
  static String? validateQuantityInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Enter a share quantity.';
    }
    if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) {
      return 'Quantity must be a whole number (no decimals).';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Quantity is too large.';
    }
    if (parsed <= 0) {
      return 'Quantity must be greater than zero.';
    }
    return null;
  }

  /// Validates an order against current live LTP, wallet balance, and holdings.
  String? validateOrder({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
    Decimal? priceOverride,
  }) {
    if (!StockCatalog.contains(symbol)) {
      return 'Unknown stock symbol.';
    }
    final qtyError = validateQuantityInput(rawQuantity);
    if (qtyError != null) {
      return qtyError;
    }
    final qty = int.parse(rawQuantity.trim());
    final ltp = priceOverride ?? _marketFeed.quoteFor(symbol).ltp;
    final orderValue = ltp * Decimal.fromInt(qty);

    if (side == OrderSide.buy) {
      if (orderValue > walletBalance) {
        return 'Insufficient balance. Need ${MoneyMath.formatInr(orderValue)}, '
            'available ${MoneyMath.formatInr(walletBalance)}.';
      }
    } else {
      final heldQty = heldQuantityFor(symbol);
      if (heldQty == 0) {
        return 'You do not hold any shares of $symbol to sell.';
      }
      if (qty > heldQty) {
        return 'Cannot sell $qty shares. You only hold $heldQty shares of $symbol.';
      }
    }
    return null;
  }

  /// Places a simulated market order at the current live LTP at submit time.
  Future<OrderExecutionResult> placeOrder({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
  }) async {
    final executionLtp = _marketFeed.quoteFor(symbol).ltp;
    final validationError = validateOrder(
      symbol: symbol,
      side: side,
      rawQuantity: rawQuantity,
      priceOverride: executionLtp,
    );
    if (validationError != null) {
      return OrderExecutionResult.failure(validationError);
    }

    final qty = int.parse(rawQuantity.trim());
    final orderValue = executionLtp * Decimal.fromInt(qty);
    final now = DateTime.now();
    _orderSeq++;

    final order = OrderRecord(
      id: 'ORD-${now.millisecondsSinceEpoch}-$_orderSeq',
      symbol: symbol,
      side: side,
      quantity: qty,
      executionPrice: executionLtp,
      totalValue: orderValue,
      timestamp: now,
    );

    if (side == OrderSide.buy) {
      _walletBalanceNotifier.value = walletBalance - orderValue;
      final existing = _holdings[symbol];
      if (existing == null) {
        _holdings[symbol] = Holding(
          symbol: symbol,
          quantity: qty,
          totalInvested: orderValue,
        );
        _attachQuoteListener(symbol);
      } else {
        _holdings[symbol] = Holding(
          symbol: symbol,
          quantity: existing.quantity + qty,
          totalInvested: existing.totalInvested + orderValue,
        );
      }
    } else {
      final existing = _holdings[symbol]!;
      _walletBalanceNotifier.value = walletBalance + orderValue;
      final remainingQty = existing.quantity - qty;
      if (remainingQty <= 0) {
        _holdings.remove(symbol);
        _detachQuoteListener(symbol);
      } else {
        final remainingInvested = MoneyMath.divideRound(
          existing.totalInvested * Decimal.fromInt(remainingQty),
          Decimal.fromInt(existing.quantity),
          scale: 2,
        );
        _holdings[symbol] = Holding(
          symbol: symbol,
          quantity: remainingQty,
          totalInvested: remainingInvested,
        );
      }
    }

    _orders.insert(0, order);
    _ordersNotifier.value = List<OrderRecord>.unmodifiable(_orders);

    _recomputeLiveMetrics(forceOrderEmit: true);
    notifyListeners();

    await _persistPortfolioState();
    return OrderExecutionResult.success(order);
  }

  /// Resets wallet to ₹5,00,000.00 and clears holdings & order history.
  Future<void> resetAccount() async {
    for (final symbol in _quoteListeners.keys.toList()) {
      _detachQuoteListener(symbol);
    }
    _holdings.clear();
    _orders.clear();
    _ordersNotifier.value = const <OrderRecord>[];
    _walletBalanceNotifier.value = PersistenceService.defaultWalletBalance;
    _recomputeLiveMetrics(forceOrderEmit: true);
    notifyListeners();
    await _persistPortfolioState();
  }

  void _attachQuoteListener(String symbol) {
    if (_quoteListeners.containsKey(symbol)) return;
    void listener() => _recomputeLiveMetrics();
    _quoteListeners[symbol] = listener;
    _marketFeed.quoteListenable(symbol).addListener(listener);
  }

  void _detachQuoteListener(String symbol) {
    final listener = _quoteListeners.remove(symbol);
    if (listener != null) {
      _marketFeed.quoteListenable(symbol).removeListener(listener);
    }
  }

  void _recomputeLiveMetrics({bool forceOrderEmit = false}) {
    if (_holdings.isEmpty) {
      _summaryNotifier.value = PortfolioSummary.empty;
      if (_sortedSymbolsNotifier.value.isNotEmpty || forceOrderEmit) {
        _sortedSymbolsNotifier.value = const <String>[];
      }
      return;
    }

    var totalInvested = Decimal.zero;
    var totalCurrent = Decimal.zero;
    final ltpMap = <String, Decimal>{};

    for (final holding in _holdings.values) {
      final ltp = _marketFeed.quoteFor(holding.symbol).ltp;
      ltpMap[holding.symbol] = ltp;
      totalInvested += holding.totalInvested;
      totalCurrent += holding.currentValue(ltp);
    }

    _summaryNotifier.value = PortfolioSummary.fromTotals(
      totalInvested: totalInvested,
      currentValue: totalCurrent,
      holdingsCount: _holdings.length,
    );

    final sorted = _holdings.values.toList()
      ..sort((a, b) {
        final cmp = switch (_sortField) {
          HoldingsSortField.pnl =>
            a.pnl(ltpMap[a.symbol]!).compareTo(b.pnl(ltpMap[b.symbol]!)),
          HoldingsSortField.symbol => a.symbol.compareTo(b.symbol),
          HoldingsSortField.currentValue => a
              .currentValue(ltpMap[a.symbol]!)
              .compareTo(b.currentValue(ltpMap[b.symbol]!)),
        };
        final directed = _sortAscending ? cmp : -cmp;
        // Stable tie-breaker by symbol so rows never jitter on identical values.
        return directed != 0 ? directed : a.symbol.compareTo(b.symbol);
      });

    final nextSymbols =
        List<String>.unmodifiable(sorted.map((h) => h.symbol));
    if (forceOrderEmit || !listEquals(_sortedSymbolsNotifier.value, nextSymbols)) {
      _sortedSymbolsNotifier.value = nextSymbols;
    }
  }

  Future<void> _persistPortfolioState() async {
    await Future.wait(<Future<void>>[
      _persistence.saveWalletBalance(walletBalance),
      _persistence.saveHoldings(_holdings.values.toList()),
      _persistence.saveOrders(_orders),
    ]);
  }

  @override
  void dispose() {
    for (final entry in _quoteListeners.entries) {
      _marketFeed.quoteListenable(entry.key).removeListener(entry.value);
    }
    _quoteListeners.clear();
    _walletBalanceNotifier.dispose();
    _summaryNotifier.dispose();
    _sortedSymbolsNotifier.dispose();
    _ordersNotifier.dispose();
    super.dispose();
  }
}

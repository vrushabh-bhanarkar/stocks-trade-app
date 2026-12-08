import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/holding.dart';
import '../domain/models/order.dart';
import '../domain/models/tick_rate.dart';
import '../domain/models/watchlist.dart';

/// Persists watchlists, wallet balance, holdings, order history, and preferences.
class PersistenceService {
  PersistenceService(this._prefs);

  final SharedPreferences _prefs;

  static const String _watchlistsKey = 'v1_watchlists';
  static const String _watchlistsSeededKey = 'v1_watchlists_seeded';
  static const String _activeWatchlistIdKey = 'v1_active_watchlist_id';
  static const String _walletBalanceKey = 'v1_wallet_balance';
  static const String _holdingsKey = 'v1_holdings';
  static const String _ordersKey = 'v1_orders';
  static const String _tickRateKey = 'v1_tick_rate';

  static final Decimal defaultWalletBalance = Decimal.parse('500000.00');

  bool get isWatchlistsSeeded => _prefs.getBool(_watchlistsSeededKey) ?? false;

  Future<void> markWatchlistsSeeded() async {
    await _prefs.setBool(_watchlistsSeededKey, true);
  }

  List<Watchlist> loadWatchlists() {
    final raw = _prefs.getString(_watchlistsKey);
    if (raw == null || raw.isEmpty) {
      return <Watchlist>[];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Watchlist.fromJson)
          .toList();
    } catch (_) {
      return <Watchlist>[];
    }
  }

  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final encoded = jsonEncode(watchlists.map((w) => w.toJson()).toList());
    await _prefs.setString(_watchlistsKey, encoded);
  }

  String? loadActiveWatchlistId() => _prefs.getString(_activeWatchlistIdKey);

  Future<void> saveActiveWatchlistId(String? id) async {
    if (id == null) {
      await _prefs.remove(_activeWatchlistIdKey);
    } else {
      await _prefs.setString(_activeWatchlistIdKey, id);
    }
  }

  Decimal loadWalletBalance() {
    final raw = _prefs.getString(_walletBalanceKey);
    if (raw == null || raw.isEmpty) {
      return defaultWalletBalance;
    }
    try {
      return Decimal.parse(raw);
    } catch (_) {
      return defaultWalletBalance;
    }
  }

  Future<void> saveWalletBalance(Decimal balance) async {
    await _prefs.setString(_walletBalanceKey, balance.toString());
  }

  List<Holding> loadHoldings() {
    final raw = _prefs.getString(_holdingsKey);
    if (raw == null || raw.isEmpty) {
      return <Holding>[];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Holding.fromJson)
          .where((h) => h.quantity > 0)
          .toList();
    } catch (_) {
      return <Holding>[];
    }
  }

  Future<void> saveHoldings(List<Holding> holdings) async {
    final encoded = jsonEncode(holdings.map((h) => h.toJson()).toList());
    await _prefs.setString(_holdingsKey, encoded);
  }

  List<OrderRecord> loadOrders() {
    final raw = _prefs.getString(_ordersKey);
    if (raw == null || raw.isEmpty) {
      return <OrderRecord>[];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(OrderRecord.fromJson)
          .toList();
    } catch (_) {
      return <OrderRecord>[];
    }
  }

  Future<void> saveOrders(List<OrderRecord> orders) async {
    final encoded = jsonEncode(orders.map((o) => o.toJson()).toList());
    await _prefs.setString(_ordersKey, encoded);
  }

  FeedTickRate loadTickRate() {
    final raw = _prefs.getString(_tickRateKey);
    if (raw == null) return FeedTickRate.normal;
    return FeedTickRate.values.firstWhere(
      (r) => r.name == raw,
      orElse: () => FeedTickRate.normal,
    );
  }

  Future<void> saveTickRate(FeedTickRate rate) async {
    await _prefs.setString(_tickRateKey, rate.name);
  }
}

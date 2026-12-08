import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/stock_catalog.dart';
import '../domain/models/watchlist.dart';
import '../services/persistence_service.dart';

/// Manages creation, renaming, deletion, and stock ordering across watchlists.
class WatchlistController extends ChangeNotifier {
  WatchlistController({required this._persistence}) {
    _loadInitialState();
  }

  final PersistenceService _persistence;
  final List<Watchlist> _watchlists = <Watchlist>[];
  String? _activeWatchlistId;
  int _idCounter = 0;

  List<Watchlist> get watchlists => List<Watchlist>.unmodifiable(_watchlists);

  String? get activeWatchlistId => _activeWatchlistId;

  Watchlist? get activeWatchlist {
    if (_watchlists.isEmpty) return null;
    return _watchlists.firstWhere(
      (w) => w.id == _activeWatchlistId,
      orElse: () => _watchlists.first,
    );
  }

  void _loadInitialState() {
    final loaded = _persistence.loadWatchlists();
    if (loaded.isEmpty && !_persistence.isWatchlistsSeeded) {
      _watchlists.addAll(<Watchlist>[
        const Watchlist(
          id: 'wl_core',
          name: 'Core Watch',
          symbols: <String>['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC'],
        ),
        const Watchlist(
          id: 'wl_banking',
          name: 'Banking',
          symbols: <String>['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
        ),
      ]);
      _activeWatchlistId = _watchlists.first.id;
      unawaited(_persistence.markWatchlistsSeeded());
      unawaited(_persistence.saveWatchlists(_watchlists));
      unawaited(_persistence.saveActiveWatchlistId(_activeWatchlistId));
    } else {
      _watchlists.addAll(loaded);
      final savedActiveId = _persistence.loadActiveWatchlistId();
      if (_watchlists.isNotEmpty) {
        final exists = _watchlists.any((w) => w.id == savedActiveId);
        _activeWatchlistId = exists ? savedActiveId : _watchlists.first.id;
      } else {
        _activeWatchlistId = null;
      }
    }
  }

  void selectWatchlist(String id) {
    if (_activeWatchlistId == id) return;
    if (!_watchlists.any((w) => w.id == id)) return;
    _activeWatchlistId = id;
    notifyListeners();
    unawaited(_persistence.saveActiveWatchlistId(id));
  }

  /// Creates a new watchlist. Returns an error message on invalid input, or null.
  String? createWatchlist(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) {
      return 'Watchlist name cannot be empty.';
    }
    if (name.length > 28) {
      return 'Watchlist name must be 28 characters or fewer.';
    }
    final duplicate = _watchlists.any(
      (w) => w.name.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      return 'A watchlist named "$name" already exists.';
    }

    _idCounter++;
    final newWatchlist = Watchlist(
      id: 'wl_${DateTime.now().microsecondsSinceEpoch}_$_idCounter',
      name: name,
      symbols: const <String>[],
    );
    _watchlists.add(newWatchlist);
    _activeWatchlistId = newWatchlist.id;
    notifyListeners();
    unawaited(_persistAll());
    return null;
  }

  /// Renames an existing watchlist. Returns an error message on invalid input, or null.
  String? renameWatchlist(String id, String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) {
      return 'Watchlist name cannot be empty.';
    }
    if (name.length > 28) {
      return 'Watchlist name must be 28 characters or fewer.';
    }
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index == -1) {
      return 'Watchlist not found.';
    }
    final duplicate = _watchlists.any(
      (w) => w.id != id && w.name.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      return 'A watchlist named "$name" already exists.';
    }

    _watchlists[index] = _watchlists[index].copyWith(name: name);
    notifyListeners();
    unawaited(_persistence.saveWatchlists(_watchlists));
    return null;
  }

  void deleteWatchlist(String id) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index == -1) return;
    _watchlists.removeAt(index);

    if (_watchlists.isEmpty) {
      _activeWatchlistId = null;
    } else if (_activeWatchlistId == id) {
      final nextIndex = index.clamp(0, _watchlists.length - 1);
      _activeWatchlistId = _watchlists[nextIndex].id;
    }
    notifyListeners();
    unawaited(_persistAll());
  }

  void addStock(String watchlistId, String symbol) {
    if (!StockCatalog.contains(symbol)) return;
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;
    final wl = _watchlists[index];
    if (wl.symbols.contains(symbol)) return;

    _watchlists[index] = wl.copyWith(
      symbols: <String>[...wl.symbols, symbol],
    );
    notifyListeners();
    unawaited(_persistence.saveWatchlists(_watchlists));
  }

  void removeStock(String watchlistId, String symbol) {
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;
    final wl = _watchlists[index];
    if (!wl.symbols.contains(symbol)) return;

    _watchlists[index] = wl.copyWith(
      symbols: wl.symbols.where((s) => s != symbol).toList(),
    );
    notifyListeners();
    unawaited(_persistence.saveWatchlists(_watchlists));
  }

  void toggleStock(String watchlistId, String symbol) {
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;
    if (_watchlists[index].symbols.contains(symbol)) {
      removeStock(watchlistId, symbol);
    } else {
      addStock(watchlistId, symbol);
    }
  }

  void reorderStocks(String watchlistId, int oldIndex, int newIndex) {
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;
    final symbols = List<String>.from(_watchlists[index].symbols);
    if (oldIndex < 0 || oldIndex >= symbols.length) return;
    if (newIndex < 0 || newIndex >= symbols.length) return;
    if (oldIndex == newIndex) return;

    final moved = symbols.removeAt(oldIndex);
    symbols.insert(newIndex, moved);
    _watchlists[index] = _watchlists[index].copyWith(symbols: symbols);
    notifyListeners();
    unawaited(_persistence.saveWatchlists(_watchlists));
  }

  Future<void> _persistAll() async {
    await _persistence.markWatchlistsSeeded();
    await _persistence.saveWatchlists(_watchlists);
    await _persistence.saveActiveWatchlistId(_activeWatchlistId);
  }
}

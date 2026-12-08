import 'package:flutter/widgets.dart';

import '../services/market_feed.dart';
import '../services/persistence_service.dart';
import 'portfolio_controller.dart';
import 'watchlist_controller.dart';

/// Holds core application services and controllers for the widget tree.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.marketFeed,
    required this.persistence,
    required this.watchlistController,
    required this.portfolioController,
    required super.child,
  });

  final MarketFeed marketFeed;
  final PersistenceService persistence;
  final WatchlistController watchlistController;
  final PortfolioController portfolioController;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in widget tree');
    return scope!;
  }

  static AppScope read(BuildContext context) {
    final element =
        context.getElementForInheritedWidgetOfExactType<AppScope>();
    assert(element != null, 'No AppScope found in widget tree');
    return element!.widget as AppScope;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) {
    return marketFeed != oldWidget.marketFeed ||
        watchlistController != oldWidget.watchlistController ||
        portfolioController != oldWidget.portfolioController;
  }
}

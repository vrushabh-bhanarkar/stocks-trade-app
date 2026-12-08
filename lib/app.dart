import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/shell/home_shell.dart';
import 'services/market_feed.dart';
import 'services/persistence_service.dart';
import 'state/app_scope.dart';
import 'state/portfolio_controller.dart';
import 'state/watchlist_controller.dart';

/// Top-level application widget wiring services, controllers, and theme.
class TradingApp extends StatefulWidget {
  const TradingApp({
    super.key,
    required this.persistence,
    this.marketFeed,
  });

  final PersistenceService persistence;
  final MarketFeed? marketFeed;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  late final MarketFeed _marketFeed;
  late final bool _ownsMarketFeed;
  late final WatchlistController _watchlistController;
  late final PortfolioController _portfolioController;

  @override
  void initState() {
    super.initState();
    _ownsMarketFeed = widget.marketFeed == null;
    _marketFeed = widget.marketFeed ??
        MarketFeed(initialRate: widget.persistence.loadTickRate());
    _watchlistController = WatchlistController(persistence: widget.persistence);
    _portfolioController = PortfolioController(
      marketFeed: _marketFeed,
      persistence: widget.persistence,
    );
  }

  @override
  void dispose() {
    _watchlistController.dispose();
    _portfolioController.dispose();
    if (_ownsMarketFeed) {
      _marketFeed.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      marketFeed: _marketFeed,
      persistence: widget.persistence,
      watchlistController: _watchlistController,
      portfolioController: _portfolioController,
      child: MaterialApp(
        title: '021 Trading',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: const HomeShell(),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../holdings/holdings_screen.dart';
import '../markets/markets_screen.dart';
import '../orders/orders_screen.dart';
import '../watchlist/watchlist_screen.dart';

/// Root navigation shell connecting Watchlist, Markets, Holdings, and Orders.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  void _goToHoldings() => setState(() => _currentIndex = 2);
  void _goToMarkets() => setState(() => _currentIndex = 1);
  void _goToOrders() => setState(() => _currentIndex = 3);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      WatchlistScreen(
        onNavigateToHoldings: _goToHoldings,
        onNavigateToOrders: _goToOrders,
      ),
      MarketsScreen(onNavigateToHoldings: _goToHoldings),
      HoldingsScreen(onExploreMarkets: _goToMarkets),
      OrdersScreen(onNavigateToHoldings: _goToHoldings),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              selectedIcon: Icon(Icons.bookmark_rounded),
              label: 'Watchlist',
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart_rounded),
              selectedIcon: Icon(Icons.candlestick_chart_rounded),
              label: 'Markets',
            ),
            NavigationDestination(
              icon: Icon(Icons.pie_chart_outline_rounded),
              selectedIcon: Icon(Icons.pie_chart_rounded),
              label: 'Holdings',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Orders',
            ),
          ],
        ),
      ),
    );
  }
}

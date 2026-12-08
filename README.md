# 021 Trading App

A real-time simulated Indian equities trading application built with Flutter (stable channel), featuring multi-watchlist management, a configurable high-frequency mock market feed, precision decimal order execution, and live P&L portfolio tracking.

## Quick Start

No extra code generation or native setup is required:

```bash
flutter pub get && flutter run
```

To run static analysis and the full unit/widget test suite:

```bash
flutter analyze
flutter test
```

## Supported Stocks

All features operate on these 10 NSE tickers from a single live feed source of truth:

`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`

## Implemented Features

### 1. Watchlist
- Create, rename, and delete multiple watchlists (persisted via `SharedPreferences`).
- Add/remove stocks via a 10-stock modal picker displaying live prices.
- Reorder stocks via drag (`ReorderableListView.builder`) with stable symbol keys (`ValueKey`) so live price bindings never mismatch rows.
- Remove stocks via swipe-to-dismiss or row remove action, immediately detaching price listeners and persisting removal.
- Tapping any row opens the Buy/Sell ticket pre-filled with that stock.

### 2. Live Prices Mimic (Markets)
- Real-time market overview for all 10 stocks powered by `MarketFeed`, the single source of truth across the entire app.
- Per-symbol `ValueNotifier<StockQuote>` architecture isolates rebuilds strictly to the ticking price cell, avoiding full-list re-renders under load.
- Directional tick flash animations (emerald green on uptick, coral red on downtick) with tabular numeric typography (`FontFeature.tabularFigures()`).
- In-app configurable tick rate presets (`Paused`, `Normal 10/s`, `Fast 20/s`, `Stress 50/s`, `Extreme 100/s`) with live ticks/sec telemetry.

### 3. Buy/Sell Ticket & Orders
- Market Buy and Sell order ticket pre-filled from Watchlist, Markets, or Holdings.
- Live LTP and projected `quantity × LTP` order value update in real time while the ticket is open.
- Strict inline validation blocking empty, zero, negative, or fractional quantities, insufficient wallet balance (Buy), or insufficient held shares (Sell).
- Atomic order execution at live LTP at submission time, navigating to an Order Confirmation receipt.
- Persists wallet balance (starting ₹5,00,000.00) and order history across app restarts, with an option to reset the demo account.

### 4. Holdings
- Live portfolio summary (Total Invested, Current Value, Total P&L in ₹ and %) guaranteed to equal the exact sum of individual rows at every tick.
- Sortable by P&L (default: P&L descending), Symbol, or Current Value, automatically reordering rows when live ticks flip relative rankings.
- Holdings update on Buy (weighted average cost) and partial/full Sell (removing rows when quantity reaches zero), persisted across restarts.

## Architecture & Decimal Precision

```
lib/
  core/
    constants/stock_catalog.dart   # Canonical 10 NSE stocks & initial quotes
    money/money.dart               # Exact Decimal arithmetic & Indian INR formatting
    theme/app_theme.dart           # Dark trading terminal theme & tabular styles
  domain/models/                   # Immutable Quote, Watchlist, Holding, Order, Summary
  services/
    market_feed.dart               # Single-source-of-truth tick engine (per-symbol ValueNotifier)
    persistence_service.dart       # Versioned SharedPreferences JSON persistence
  state/
    app_scope.dart                 # InheritedWidget DI scope
    watchlist_controller.dart      # Watchlist CRUD, ordering, persistence
    portfolio_controller.dart      # Wallet, atomic order execution, live P&L & sorting
  features/
    shell/home_shell.dart          # 4-tab navigation shell
    watchlist/                     # Watchlist screen & stock picker sheet
    markets/                       # Live market overview & tick rate controls
    trade/                         # Order ticket & confirmation receipt
    holdings/                      # Portfolio summary & sortable live holdings
    orders/                        # Wallet overview & persisted order history
  widgets/                         # Isolated FlashPriceText, StockAvatar, EmptyStateView
```

- **Zero floating-point drift**: All prices, order values, wallet balances, invested totals, and P&L calculations use `package:decimal` with half-up rounding and NSE ₹0.05 tick alignment.

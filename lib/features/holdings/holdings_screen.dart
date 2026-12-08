import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/holding.dart';
import '../../domain/models/order.dart';
import '../../domain/models/portfolio_summary.dart';
import '../../domain/models/stock_quote.dart';
import '../../state/app_scope.dart';
import '../../state/portfolio_controller.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/sparkline_chart.dart';
import '../../widgets/stock_avatar.dart';
import '../trade/order_ticket_screen.dart';

/// Portfolio view showing live P&L per holding, hero summary, and sorting.
class HoldingsScreen extends StatelessWidget {
  const HoldingsScreen({super.key, this.onExploreMarkets});

  final VoidCallback? onExploreMarkets;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolioController;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('Holdings'),
      ),
      body: ValueListenableBuilder<List<String>>(
        valueListenable: portfolio.sortedSymbolsListenable,
        builder: (context, symbols, _) {
          if (symbols.isEmpty) {
            return EmptyStateView(
              icon: Icons.pie_chart_outline_rounded,
              title: 'No Holdings Yet',
              subtitle:
                  'Place a Buy order from Watchlist or Markets to start building your portfolio.',
              actionLabel: onExploreMarkets != null ? 'Explore Markets' : null,
              onAction: onExploreMarkets,
            );
          }

          return Column(
            children: <Widget>[
              // Hero Aggregate Summary Card — updates synchronously with ticks
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: ValueListenableBuilder<PortfolioSummary>(
                  valueListenable: portfolio.summaryListenable,
                  builder: (context, summary, _) {
                    return _AggregateSummaryCard(summary: summary);
                  },
                ),
              ),

              // Sort Controls Bar
              AnimatedBuilder(
                animation: portfolio,
                builder: (context, _) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Row(
                      children: <Widget>[
                        const Text(
                          'SORT',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(width: 10),
                        _SortChip(
                          label: 'P&L',
                          field: HoldingsSortField.pnl,
                          activeField: portfolio.sortField,
                          ascending: portfolio.sortAscending,
                          onTap: () => portfolio.setSort(HoldingsSortField.pnl),
                        ),
                        const SizedBox(width: 7),
                        _SortChip(
                          label: 'Symbol',
                          field: HoldingsSortField.symbol,
                          activeField: portfolio.sortField,
                          ascending: portfolio.sortAscending,
                          onTap: () =>
                              portfolio.setSort(HoldingsSortField.symbol),
                        ),
                        const SizedBox(width: 7),
                        _SortChip(
                          label: 'Value',
                          field: HoldingsSortField.currentValue,
                          activeField: portfolio.sortField,
                          ascending: portfolio.sortAscending,
                          onTap: () =>
                              portfolio.setSort(HoldingsSortField.currentValue),
                        ),
                      ],
                    ),
                  );
                },
              ),

              // Holdings Rows — each row updates strictly on its own symbol ticks
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  itemCount: symbols.length,
                  itemBuilder: (context, index) {
                    final symbol = symbols[index];
                    final holding = portfolio.holdingFor(symbol);
                    if (holding == null) return const SizedBox.shrink();

                    return _HoldingRow(
                      key: ValueKey<String>('holding_row_$symbol'),
                      holding: holding,
                      onTap: () => OrderTicketScreen.open(
                        context,
                        symbol: symbol,
                        initialSide: OrderSide.sell,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AggregateSummaryCard extends StatelessWidget {
  const _AggregateSummaryCard({required this.summary});

  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context) {
    final pnlColor = summary.isGain ? AppTheme.gain : AppTheme.loss;
    final pnlSoft = summary.isGain ? AppTheme.gainSoft : AppTheme.lossSoft;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.heroCardGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pnlColor.withValues(alpha: 0.3)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: pnlColor.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Text(
                'PORTFOLIO VALUE',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(
                  '${summary.holdingsCount} ${summary.holdingsCount == 1 ? 'POSITION' : 'POSITIONS'}',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            key: const ValueKey<String>('summary_current_value'),
            MoneyMath.formatInr(summary.currentValue),
            style: AppTheme.tabular.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Invested Capital',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      key: const ValueKey<String>('summary_invested'),
                      MoneyMath.formatInr(summary.totalInvested),
                      style: AppTheme.tabular.copyWith(
                        color: AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const Text(
                    'Total P&L',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        key: const ValueKey<String>('summary_total_pnl'),
                        MoneyMath.formatInr(summary.totalPnl, showSign: true),
                        style: AppTheme.tabular.copyWith(
                          color: pnlColor,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: pnlSoft,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: pnlColor.withValues(alpha: 0.3),
                            width: 0.6,
                          ),
                        ),
                        child: Text(
                          key: const ValueKey<String>('summary_total_pnl_pct'),
                          MoneyMath.formatPercent(summary.totalPnlPercent),
                          style: AppTheme.tabular.copyWith(
                            color: pnlColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.field,
    required this.activeField,
    required this.ascending,
    required this.onTap,
  });

  final String label;
  final HoldingsSortField field;
  final HoldingsSortField activeField;
  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isActive = field == activeField;
    return InkWell(
      key: ValueKey<String>('sort_${field.name}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.accentSoft : AppTheme.surface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isActive ? AppTheme.accent : AppTheme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppTheme.accent : AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
            if (isActive) ...<Widget>[
              const SizedBox(width: 4),
              Icon(
                ascending
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 13,
                color: AppTheme.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({
    super.key,
    required this.holding,
    required this.onTap,
  });

  final Holding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.read(context).marketFeed;
    final stock = StockCatalog.find(holding.symbol);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: ValueListenableBuilder<StockQuote>(
              valueListenable: feed.quoteListenable(holding.symbol),
              builder: (context, quote, _) {
                final currentValue = holding.currentValue(quote.ltp);
                final pnl = holding.pnl(quote.ltp);
                final pnlPct = holding.pnlPercent(quote.ltp);
                final isGain = pnl >= MoneyMath.zero;
                final pnlColor = isGain ? AppTheme.gain : AppTheme.loss;

                return Row(
                  children: <Widget>[
                    StockAvatar(symbol: holding.symbol, size: 38),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text(
                                holding.symbol,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  '${holding.quantity} qty',
                                  style: AppTheme.tabular.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Avg ${MoneyMath.formatInr(holding.averageCost)} • '
                            'LTP ${MoneyMath.formatInr(quote.ltp)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.tabular.copyWith(
                              color: AppTheme.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          if (stock != null)
                            Text(
                              'Val ${MoneyMath.formatInr(currentValue)}',
                              style: AppTheme.tabular.copyWith(
                                color: AppTheme.textMuted,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (quote.history.length >= 2) ...<Widget>[
                      SizedBox(
                        width: 42,
                        height: 22,
                        child: SparklineChart(
                          points: quote.history,
                          isGain: isGain,
                          strokeWidth: 1.5,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          MoneyMath.formatInr(pnl, showSign: true),
                          style: AppTheme.tabular.copyWith(
                            color: pnlColor,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isGain
                                ? AppTheme.gainSoft
                                : AppTheme.lossSoft,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: pnlColor.withValues(alpha: 0.25),
                              width: 0.6,
                            ),
                          ),
                          child: Text(
                            MoneyMath.formatPercent(pnlPct),
                            style: AppTheme.tabular.copyWith(
                              color: pnlColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/tick_rate.dart';
import '../../state/app_scope.dart';
import '../../widgets/flash_price_text.dart';
import '../../widgets/stock_avatar.dart';
import '../trade/order_ticket_screen.dart';

/// Continuously updating market overview surface for all 10 NSE stocks.
class MarketsScreen extends StatelessWidget {
  const MarketsScreen({super.key, this.onNavigateToHoldings});

  final VoidCallback? onNavigateToHoldings;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final feed = scope.marketFeed;
    final persistence = scope.persistence;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Markets'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: ValueListenableBuilder<FeedTickRate>(
              valueListenable: feed.tickRateListenable,
              builder: (context, rate, _) {
                final isPaused = rate == FeedTickRate.paused;
                return ValueListenableBuilder<int>(
                  valueListenable: feed.observedTicksPerSecondListenable,
                  builder: (context, observedRate, _) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isPaused
                            ? AppTheme.surfaceElevated
                            : AppTheme.gainSoft,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isPaused
                              ? AppTheme.border
                              : AppTheme.gain.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isPaused
                                  ? AppTheme.textMuted
                                  : AppTheme.gain,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isPaused
                                ? 'PAUSED'
                                : 'LIVE • ${observedRate > 0 ? observedRate : rate.totalTicksPerSecond}/s',
                            style: AppTheme.tabular.copyWith(
                              color: isPaused
                                  ? AppTheme.textSecondary
                                  : AppTheme.gain,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Configurable Tick Rate Bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Mock Feed Tick Rate',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<FeedTickRate>(
                  valueListenable: feed.tickRateListenable,
                  builder: (context, activeRate, _) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: FeedTickRate.values.map((rate) {
                          final selected = rate == activeRate;
                          final isStress = rate == FeedTickRate.stress ||
                              rate == FeedTickRate.extreme;
                          final chipColor = isStress
                              ? AppTheme.warning
                              : AppTheme.accent;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              key: ValueKey<String>('tick_rate_${rate.name}'),
                              label: Text(
                                '${rate.label} (${rate.shortLabel})',
                                style: AppTheme.tabular.copyWith(
                                  color: selected
                                      ? Colors.white
                                      : AppTheme.textSecondary,
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: chipColor,
                              backgroundColor: AppTheme.surface,
                              side: BorderSide(
                                color: selected ? chipColor : AppTheme.border,
                              ),
                              onSelected: (_) {
                                feed.setTickRate(rate);
                                unawaited(persistence.saveTickRate(rate));
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Column Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: const <Widget>[
                Text(
                  'SYMBOL / COMPANY',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                Spacer(),
                Text(
                  'LTP / CHANGE',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),

          // Stock List — each row's price block updates in isolation
          Expanded(
            child: ListView.separated(
              key: const ValueKey<String>('markets_list'),
              itemCount: StockCatalog.stocks.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final stock = StockCatalog.stocks[index];
                return _MarketStockRow(
                  key: ValueKey<String>('market_row_${stock.symbol}'),
                  stock: stock,
                  onTap: () => OrderTicketScreen.open(
                    context,
                    symbol: stock.symbol,
                    onNavigateToHoldings: onNavigateToHoldings,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketStockRow extends StatelessWidget {
  const _MarketStockRow({
    super.key,
    required this.stock,
    required this.onTap,
  });

  final StockInfo stock;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            StockAvatar(symbol: stock.symbol, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text(
                        stock.symbol,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          stock.sector,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    stock.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            LiveQuotePriceBlock(
              key: ValueKey<String>('market_price_${stock.symbol}'),
              symbol: stock.symbol,
              showDirectionIcon: true,
            ),
          ],
        ),
      ),
    );
  }
}

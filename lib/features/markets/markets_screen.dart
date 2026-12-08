import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/tick_rate.dart';
import '../../services/market_feed.dart';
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
        titleSpacing: 16,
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
                          _LivePulseDot(active: !isPaused),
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
                              fontWeight: FontWeight.w800,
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
          // Market Breadth + Tick Rate Control Deck
          Container(
            margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: AppTheme.heroCardGradient,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderBright),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _MarketBreadthBar(feed: feed),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11),
                  child: Divider(),
                ),
                Row(
                  children: <Widget>[
                    const Text(
                      'FEED FREQUENCY',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const Spacer(),
                    ValueListenableBuilder<int>(
                      valueListenable: feed.totalTicksEmittedListenable,
                      builder: (context, totalTicks, _) {
                        return Text(
                          '$totalTicks ticks',
                          style: AppTheme.tabular.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ],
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
                                      ? const Color(0xFF041421)
                                      : AppTheme.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: chipColor,
                              backgroundColor: AppTheme.surface,
                              side: BorderSide(
                                color: selected ? chipColor : AppTheme.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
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
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
            child: Row(
              children: const <Widget>[
                Text(
                  'NSE TOP 10',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                Spacer(),
                Text(
                  'TREND  •  LTP / CHANGE',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),

          // Stock List — each row's sparkline & price block updates in isolation
          Expanded(
            child: ListView.builder(
              key: const ValueKey<String>('markets_list'),
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              itemCount: StockCatalog.stocks.length,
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

class _LivePulseDot extends StatefulWidget {
  const _LivePulseDot({required this.active});

  final bool active;

  @override
  State<_LivePulseDot> createState() => _LivePulseDotState();
}

class _LivePulseDotState extends State<_LivePulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.active) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _LivePulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.textMuted,
        ),
      );
    }
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1.0).animate(_controller),
      child: Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.gain,
        ),
      ),
    );
  }
}

class _MarketBreadthBar extends StatelessWidget {
  const _MarketBreadthBar({required this.feed});

  final MarketFeed feed;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: feed.totalTicksEmittedListenable,
      builder: (context, _, _) {
        var gainers = 0;
        for (final sym in StockCatalog.allSymbols) {
          if (feed.quoteFor(sym).isGain) {
            gainers++;
          }
        }
        final losers = StockCatalog.stocks.length - gainers;
        final ratio = gainers / StockCatalog.stocks.length;

        return Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                const Text(
                  'MARKET BREADTH',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const Spacer(),
                Text(
                  '$gainers Adv',
                  style: AppTheme.tabular.copyWith(
                    color: AppTheme.gain,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  '  •  ',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                ),
                Text(
                  '$losers Dec',
                  style: AppTheme.tabular.copyWith(
                    color: AppTheme.loss,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 6,
                child: Row(
                  children: <Widget>[
                    if (gainers > 0)
                      Expanded(
                        flex: (ratio * 100).round(),
                        child: Container(color: AppTheme.gain),
                      ),
                    if (losers > 0)
                      Expanded(
                        flex: ((1 - ratio) * 100).round(),
                        child: Container(color: AppTheme.loss),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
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
            child: Row(
              children: <Widget>[
                StockAvatar(symbol: stock.symbol, size: 38),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              stock.symbol,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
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
                              stock.sector,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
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
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                LiveQuotePriceBlock(
                  key: ValueKey<String>('market_price_${stock.symbol}'),
                  symbol: stock.symbol,
                  showDirectionIcon: true,
                  showSparkline: true,
                  compact: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

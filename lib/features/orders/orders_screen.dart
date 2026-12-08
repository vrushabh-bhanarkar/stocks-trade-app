import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/order.dart';
import '../../state/app_scope.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/stock_avatar.dart';
import '../trade/order_ticket_screen.dart';

/// Wallet balance overview and persisted order history log.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key, this.onNavigateToHoldings});

  final VoidCallback? onNavigateToHoldings;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolioController;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders & Wallet'),
        actions: <Widget>[
          IconButton(
            tooltip: 'New Order',
            onPressed: () => OrderTicketScreen.open(
              context,
              symbol: StockCatalog.allSymbols.first,
              onNavigateToHoldings: onNavigateToHoldings,
            ),
            icon: const Icon(Icons.add_shopping_cart_rounded),
          ),
          IconButton(
            tooltip: 'Reset demo account',
            onPressed: () => _confirmReset(context),
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // Wallet Balance Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: ValueListenableBuilder<Decimal>(
              valueListenable: portfolio.walletBalanceListenable,
              builder: (context, balance, _) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.accentSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_outlined,
                            color: AppTheme.accent,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'Available Wallet Margin',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                key: const ValueKey<String>('wallet_balance'),
                                MoneyMath.formatInr(balance),
                                style: AppTheme.tabular.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: () => OrderTicketScreen.open(
                            context,
                            symbol: StockCatalog.allSymbols.first,
                            onNavigateToHoldings: onNavigateToHoldings,
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Trade',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'ORDER HISTORY',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),
          const Divider(),

          Expanded(
            child: ValueListenableBuilder<List<OrderRecord>>(
              valueListenable: portfolio.ordersListenable,
              builder: (context, orders, _) {
                if (orders.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    title: 'No Orders Placed',
                    subtitle:
                        'Executed Buy and Sell market orders will appear here and persist across restarts.',
                  );
                }

                return ListView.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _OrderRow(order: order);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final portfolio = AppScope.read(context).portfolioController;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Demo Account?'),
        content: const Text(
          'This restores your wallet balance to ₹5,00,000.00 and clears all holdings and order history.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.loss,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await portfolio.resetAccount();
    }
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? AppTheme.gain : AppTheme.loss;
    final sideBg = isBuy ? AppTheme.gainSoft : AppTheme.lossSoft;
    final ts = order.timestamp;
    final timeStr =
        '${ts.day.toString().padLeft(2, '0')}/${ts.month.toString().padLeft(2, '0')} '
        '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}:${ts.second.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          StockAvatar(symbol: order.symbol, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: sideBg,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        isBuy ? 'BUY' : 'SELL',
                        style: TextStyle(
                          color: sideColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      order.symbol,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${order.quantity} × ${MoneyMath.formatInr(order.executionPrice)}',
                  style: AppTheme.tabular.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  timeStr,
                  style: AppTheme.tabular.copyWith(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                MoneyMath.formatInr(order.totalValue),
                style: AppTheme.tabular.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'EXECUTED',
                style: TextStyle(
                  color: AppTheme.gain,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

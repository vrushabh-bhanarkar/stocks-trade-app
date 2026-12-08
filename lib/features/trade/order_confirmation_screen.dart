import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/order.dart';
import '../../widgets/stock_avatar.dart';

/// Confirmation receipt displayed after a simulated order executes.
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.order,
    required this.updatedWalletBalance,
    this.onViewHoldings,
  });

  final OrderRecord order;
  final Decimal updatedWalletBalance;
  final VoidCallback? onViewHoldings;

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? AppTheme.gain : AppTheme.loss;
    final stock = StockCatalog.find(order.symbol);
    final ts = order.timestamp;
    final formattedTime =
        '${ts.hour.toString().padLeft(2, '0')}:'
        '${ts.minute.toString().padLeft(2, '0')}:'
        '${ts.second.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppTheme.gainSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.gain.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 38,
                  color: AppTheme.gain,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${isBuy ? 'Buy' : 'Sell'} Order Executed',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Filled at live market price • $formattedTime',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppTheme.heroCardGradient,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderBright),
              ),
              child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        StockAvatar(symbol: order.symbol),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                order.symbol,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (stock != null)
                                Text(
                                  stock.name,
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: sideColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isBuy ? 'BUY' : 'SELL',
                            style: TextStyle(
                              color: sideColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(),
                    ),
                    _DetailRow(
                      label: 'Order ID',
                      value: order.id,
                      mono: true,
                    ),
                    const SizedBox(height: 10),
                    _DetailRow(
                      label: 'Quantity',
                      value: '${order.quantity} shares',
                    ),
                    const SizedBox(height: 10),
                    _DetailRow(
                      label: 'Execution LTP',
                      value: MoneyMath.formatInr(order.executionPrice),
                    ),
                    const SizedBox(height: 10),
                    _DetailRow(
                      label: 'Total Order Value',
                      value: MoneyMath.formatInr(order.totalValue),
                      highlight: true,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(),
                    ),
                    _DetailRow(
                      label: 'Updated Wallet Balance',
                      value: MoneyMath.formatInr(updatedWalletBalance),
                    ),
                  ],
                ),
            ),
            const SizedBox(height: 24),
            if (onViewHoldings != null) ...<Widget>[
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onViewHoldings!();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: const Color(0xFF041421),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.pie_chart_outline_rounded, size: 19),
                label: const Text(
                  'View Holdings',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textPrimary,
                side: const BorderSide(color: AppTheme.border),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Done',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.highlight = false,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool highlight;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13.5,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.tabular.copyWith(
              color: AppTheme.textPrimary,
              fontSize: highlight ? 16 : 13.5,
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              fontFamily: mono ? 'monospace' : null,
            ),
          ),
        ),
      ],
    );
  }
}

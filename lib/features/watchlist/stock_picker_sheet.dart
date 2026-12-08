import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_scope.dart';
import '../../widgets/flash_price_text.dart';
import '../../widgets/stock_avatar.dart';

/// Modal bottom sheet listing all 10 available stocks to add/remove from a watchlist.
class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({super.key, required this.watchlistId});

  final String watchlistId;

  static Future<void> show(BuildContext context, {required String watchlistId}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, _) => StockPickerSheet(watchlistId: watchlistId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlistController;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final watchlist = controller.watchlists.firstWhere(
          (w) => w.id == watchlistId,
          orElse: () => controller.watchlists.first,
        );
        final selectedSymbols = watchlist.symbols.toSet();

        return Column(
          children: <Widget>[
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Add Stocks to ${watchlist.name}',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${selectedSymbols.length} of ${StockCatalog.stocks.length} selected',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        color: AppTheme.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                itemCount: StockCatalog.stocks.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final stock = StockCatalog.stocks[index];
                  final isAdded = selectedSymbols.contains(stock.symbol);

                  return ListTile(
                    key: ValueKey<String>('picker_${stock.symbol}'),
                    onTap: () =>
                        controller.toggleStock(watchlist.id, stock.symbol),
                    leading: StockAvatar(symbol: stock.symbol, size: 36),
                    title: Text(
                      stock.symbol,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    subtitle: Text(
                      '${stock.name} • ${stock.sector}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        InlineLivePrice(symbol: stock.symbol),
                        const SizedBox(width: 12),
                        Icon(
                          isAdded
                              ? Icons.check_circle_rounded
                              : Icons.add_circle_outline_rounded,
                          color: isAdded
                              ? AppTheme.gain
                              : AppTheme.textSecondary,
                          size: 24,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

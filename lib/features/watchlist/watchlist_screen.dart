import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/watchlist.dart';
import '../../state/app_scope.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/flash_price_text.dart';
import '../../widgets/stock_avatar.dart';
import '../../widgets/wallet_pill.dart';
import '../trade/order_ticket_screen.dart';
import 'stock_picker_sheet.dart';

/// Multi-watchlist manager with drag reordering, live sparklines, and quick trade.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({
    super.key,
    this.onNavigateToHoldings,
    this.onNavigateToOrders,
  });

  final VoidCallback? onNavigateToHoldings;
  final VoidCallback? onNavigateToOrders;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlistController;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final watchlists = controller.watchlists;
        final active = controller.activeWatchlist;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 14,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[AppTheme.accent, AppTheme.accentIndigo],
                    ),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Text(
                    '021',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'Watchlist',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              WalletBalancePill(onTap: onNavigateToOrders),
              if (active != null)
                IconButton(
                  tooltip: 'Add stocks',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      StockPickerSheet.show(context, watchlistId: active.id),
                  icon: const Icon(Icons.playlist_add_rounded, size: 22),
                ),
              PopupMenuButton<String>(
                tooltip: 'Watchlist options',
                color: AppTheme.surfaceElevated,
                icon: const Icon(Icons.more_vert_rounded, size: 21),
                onSelected: (action) {
                  if (action == 'create') {
                    _showWatchlistNameDialog(context);
                  } else if (action == 'rename' && active != null) {
                    _showWatchlistNameDialog(context, existing: active);
                  } else if (action == 'delete' && active != null) {
                    _confirmDeleteWatchlist(context, active);
                  }
                },
                itemBuilder: (_) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'create',
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.add_rounded, size: 18),
                        SizedBox(width: 10),
                        Text('New watchlist'),
                      ],
                    ),
                  ),
                  if (active != null) ...<PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'rename',
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 10),
                          Text('Rename watchlist'),
                        ],
                      ),
                    ),
                    const PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppTheme.loss,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Delete watchlist',
                            style: TextStyle(color: AppTheme.loss),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          body: watchlists.isEmpty
              ? EmptyStateView(
                  icon: Icons.bookmark_border_rounded,
                  title: 'No Watchlists Yet',
                  subtitle:
                      'Create a watchlist to track your favorite NSE stocks in real time.',
                  actionLabel: 'Create Watchlist',
                  onAction: () => _showWatchlistNameDialog(context),
                )
              : Column(
                  children: <Widget>[
                    // Watchlist selector pills
                    SizedBox(
                      height: 48,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        itemCount: watchlists.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final wl = watchlists[index];
                          final isSelected = wl.id == active?.id;
                          return ChoiceChip(
                            key: ValueKey<String>('wl_tab_${wl.id}'),
                            label: Text(
                              '${wl.name} (${wl.symbols.length})',
                              style: TextStyle(
                                color: isSelected
                                    ? const Color(0xFF041421)
                                    : AppTheme.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppTheme.accent,
                            backgroundColor: AppTheme.surface,
                            side: BorderSide(
                              color: isSelected
                                  ? AppTheme.accent
                                  : AppTheme.border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            showCheckmark: false,
                            onSelected: (_) =>
                                controller.selectWatchlist(wl.id),
                          );
                        },
                      ),
                    ),
                    const Divider(),

                    // Active watchlist contents
                    Expanded(
                      child: active == null || active.symbols.isEmpty
                          ? EmptyStateView(
                              icon: Icons.show_chart_rounded,
                              title: 'Watchlist is Empty',
                              subtitle:
                                  'Add stocks from the 10 available tickers to monitor live prices and place quick orders.',
                              actionLabel: 'Add Stocks',
                              onAction: active == null
                                  ? null
                                  : () => StockPickerSheet.show(
                                        context,
                                        watchlistId: active.id,
                                      ),
                            )
                          : Column(
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    10,
                                    16,
                                    6,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '${active.symbols.length} / ${StockCatalog.stocks.length} TICKERS',
                                          style: const TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Text(
                                          'Drag to reorder • Tap to trade',
                                          textAlign: TextAlign.right,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: AppTheme.textMuted,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: ReorderableListView.builder(
                                    key: ValueKey<String>(
                                      'reorder_list_${active.id}',
                                    ),
                                    padding: const EdgeInsets.only(bottom: 16),
                                    buildDefaultDragHandles: false,
                                    itemCount: active.symbols.length,
                                    onReorderItem: (oldIndex, newIndex) {
                                      controller.reorderStocks(
                                        active.id,
                                        oldIndex,
                                        newIndex,
                                      );
                                    },
                                    proxyDecorator: (child, index, animation) {
                                      return Material(
                                        color: Colors.transparent,
                                        elevation: 10,
                                        shadowColor: AppTheme.accent
                                            .withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(14),
                                        child: child,
                                      );
                                    },
                                    itemBuilder: (context, index) {
                                      final symbol = active.symbols[index];
                                      return _WatchlistStockRow(
                                        key: ValueKey<String>(
                                          'wl_row_${active.id}_$symbol',
                                        ),
                                        watchlistId: active.id,
                                        symbol: symbol,
                                        index: index,
                                        onTap: () => OrderTicketScreen.open(
                                          context,
                                          symbol: symbol,
                                          onNavigateToHoldings:
                                              onNavigateToHoldings,
                                        ),
                                        onRemove: () => controller.removeStock(
                                          active.id,
                                          symbol,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _showWatchlistNameDialog(
    BuildContext context, {
    Watchlist? existing,
  }) async {
    final controller = AppScope.read(context).watchlistController;
    final textController = TextEditingController(text: existing?.name ?? '');
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void submit() {
              final err = existing == null
                  ? controller.createWatchlist(textController.text)
                  : controller.renameWatchlist(
                      existing.id,
                      textController.text,
                    );
              if (err != null) {
                setDialogState(() => errorText = err);
              } else {
                Navigator.of(dialogContext).pop();
              }
            }

            return AlertDialog(
              title: Text(
                existing == null ? 'Create Watchlist' : 'Rename Watchlist',
              ),
              content: TextField(
                controller: textController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  hintText: 'e.g. Nifty Leaders',
                  errorText: errorText,
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: const Color(0xFF041421),
                  ),
                  child: Text(existing == null ? 'Create' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
    textController.dispose();
  }

  Future<void> _confirmDeleteWatchlist(
    BuildContext context,
    Watchlist watchlist,
  ) async {
    final controller = AppScope.read(context).watchlistController;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Watchlist?'),
        content: Text(
          'Delete "${watchlist.name}"? Stocks inside will be removed from this list.',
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      controller.deleteWatchlist(watchlist.id);
    }
  }
}

class _WatchlistStockRow extends StatelessWidget {
  const _WatchlistStockRow({
    super.key,
    required this.watchlistId,
    required this.symbol,
    required this.index,
    required this.onTap,
    required this.onRemove,
  });

  final String watchlistId;
  final String symbol;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final stock = StockCatalog.find(symbol);

    return Dismissible(
      key: ValueKey<String>('dismiss_${watchlistId}_$symbol'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.lossSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.loss.withValues(alpha: 0.4)),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: AppTheme.loss),
      ),
      onDismissed: (_) => onRemove(),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
              padding: const EdgeInsets.fromLTRB(4, 11, 6, 11),
              child: Row(
                children: <Widget>[
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 8,
                      ),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: AppTheme.textMuted,
                        size: 17,
                      ),
                    ),
                  ),
                  StockAvatar(symbol: symbol, size: 34),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stock?.name ?? symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  LiveQuotePriceBlock(
                    key: ValueKey<String>('wl_price_${watchlistId}_$symbol'),
                    symbol: symbol,
                    showSparkline: true,
                    compact: true,
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    key: ValueKey<String>('remove_${watchlistId}_$symbol'),
                    tooltip: 'Remove $symbol',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    onPressed: onRemove,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

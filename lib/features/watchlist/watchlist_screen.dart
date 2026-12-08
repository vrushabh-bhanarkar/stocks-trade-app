import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/watchlist.dart';
import '../../state/app_scope.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/flash_price_text.dart';
import '../../widgets/stock_avatar.dart';
import '../trade/order_ticket_screen.dart';
import 'stock_picker_sheet.dart';

/// Multi-watchlist manager with drag reordering, stock removal, and live quotes.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key, this.onNavigateToHoldings});

  final VoidCallback? onNavigateToHoldings;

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
            title: const Text('Watchlist'),
            actions: <Widget>[
              if (active != null)
                IconButton(
                  tooltip: 'Add stocks',
                  onPressed: () =>
                      StockPickerSheet.show(context, watchlistId: active.id),
                  icon: const Icon(Icons.playlist_add_rounded),
                ),
              IconButton(
                tooltip: 'New watchlist',
                onPressed: () => _showWatchlistNameDialog(context),
                icon: const Icon(Icons.add_rounded),
              ),
              if (active != null)
                PopupMenuButton<String>(
                  tooltip: 'Watchlist options',
                  color: AppTheme.surfaceElevated,
                  onSelected: (action) {
                    if (action == 'rename') {
                      _showWatchlistNameDialog(context, existing: active);
                    } else if (action == 'delete') {
                      _confirmDeleteWatchlist(context, active);
                    }
                  },
                  itemBuilder: (_) => const <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'rename',
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 10),
                          Text('Rename watchlist'),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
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
                    // Watchlist selector tabs
                    SizedBox(
                      height: 46,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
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
                                    ? Colors.white
                                    : AppTheme.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontSize: 12.5,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppTheme.accent,
                            backgroundColor: AppTheme.surface,
                            side: BorderSide(
                              color:
                                  isSelected ? AppTheme.accent : AppTheme.border,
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
                                      Text(
                                        '${active.symbols.length} / ${StockCatalog.stocks.length} stocks',
                                        style: const TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      const Text(
                                        'Drag to reorder • Tap to trade',
                                        style: TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 11.5,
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
                                        color: AppTheme.surfaceElevated,
                                        elevation: 6,
                                        borderRadius: BorderRadius.circular(12),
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
                    foregroundColor: Colors.white,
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
        color: AppTheme.lossSoft,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: AppTheme.loss),
      ),
      onDismissed: (_) => onRemove(),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 10, 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.border)),
          ),
          child: Row(
            children: <Widget>[
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    color: AppTheme.textMuted,
                    size: 20,
                  ),
                ),
              ),
              StockAvatar(symbol: symbol, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      symbol,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stock?.name ?? symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              LiveQuotePriceBlock(
                key: ValueKey<String>('wl_price_${watchlistId}_$symbol'),
                symbol: symbol,
              ),
              const SizedBox(width: 4),
              IconButton(
                key: ValueKey<String>('remove_${watchlistId}_$symbol'),
                tooltip: 'Remove $symbol',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

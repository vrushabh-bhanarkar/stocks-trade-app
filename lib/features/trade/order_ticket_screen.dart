import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/order.dart';
import '../../domain/models/stock_quote.dart';
import '../../state/app_scope.dart';
import '../../state/portfolio_controller.dart';
import '../../widgets/flash_price_text.dart';
import '../../widgets/stock_avatar.dart';
import 'order_confirmation_screen.dart';

/// Simulated market Buy/Sell order ticket bound to the live quote feed.
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.initialSymbol,
    this.initialSide = OrderSide.buy,
    this.onNavigateToHoldings,
  });

  final String initialSymbol;
  final OrderSide initialSide;
  final VoidCallback? onNavigateToHoldings;

  static Future<void> open(
    BuildContext context, {
    required String symbol,
    OrderSide initialSide = OrderSide.buy,
    VoidCallback? onNavigateToHoldings,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OrderTicketScreen(
          initialSymbol: symbol,
          initialSide: initialSide,
          onNavigateToHoldings: onNavigateToHoldings,
        ),
      ),
    );
  }

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late String _symbol;
  late OrderSide _side;
  late final TextEditingController _qtyController;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _symbol = widget.initialSymbol;
    _side = widget.initialSide;
    _qtyController = TextEditingController(text: '1');
    _qtyController.addListener(_onQtyChanged);
  }

  void _onQtyChanged() {
    if (_submitError != null) {
      _submitError = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _qtyController.removeListener(_onQtyChanged);
    _qtyController.dispose();
    super.dispose();
  }

  void _setSide(OrderSide side) {
    if (_side == side) return;
    setState(() {
      _side = side;
      _submitError = null;
    });
  }

  void _setQuickQty(int qty) {
    _qtyController.text = qty.toString();
    _qtyController.selection = TextSelection.collapsed(
      offset: _qtyController.text.length,
    );
  }

  void _setMaxQty(Decimal ltp, Decimal walletBalance, int heldQty) {
    if (_side == OrderSide.sell) {
      _setQuickQty(heldQty > 0 ? heldQty : 1);
      return;
    }
    if (ltp <= Decimal.zero) return;
    final maxAffordable = (walletBalance.toRational() / ltp.toRational())
        .floor()
        .toInt();
    _setQuickQty(maxAffordable > 0 ? maxAffordable : 1);
  }

  Future<void> _submitOrder() async {
    if (_submitting) return;
    final scope = AppScope.read(context);
    final portfolio = scope.portfolioController;

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    final result = await portfolio.placeOrder(
      symbol: _symbol,
      side: _side,
      rawQuantity: _qtyController.text,
    );

    if (!mounted) return;

    if (!result.isSuccess || result.order == null) {
      setState(() {
        _submitting = false;
        _submitError = result.errorMessage ?? 'Order could not be placed.';
      });
      return;
    }

    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationScreen(
          order: result.order!,
          updatedWalletBalance: portfolio.walletBalance,
          onViewHoldings: widget.onNavigateToHoldings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final feed = scope.marketFeed;
    final portfolio = scope.portfolioController;
    final stock = StockCatalog.find(_symbol)!;
    final isBuy = _side == OrderSide.buy;
    final sideColor = isBuy ? AppTheme.gain : AppTheme.loss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Ticket'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _symbol,
                dropdownColor: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.textSecondary,
                ),
                items: StockCatalog.allSymbols
                    .map(
                      (sym) => DropdownMenuItem<String>(
                        value: sym,
                        child: Text(
                          sym,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (next) {
                  if (next == null || next == _symbol) return;
                  setState(() {
                    _symbol = next;
                    _submitError = null;
                  });
                },
              ),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<StockQuote>(
        valueListenable: feed.quoteListenable(_symbol),
        builder: (context, quote, _) {
          final walletBalance = portfolio.walletBalance;
          final holding = portfolio.holdingFor(_symbol);
          final heldQty = holding?.quantity ?? 0;

          final qtyValidationError =
              PortfolioController.validateQuantityInput(_qtyController.text);
          final parsedQty =
              qtyValidationError == null ? int.parse(_qtyController.text.trim()) : 0;
          final projectedValue = quote.ltp * Decimal.fromInt(parsedQty);

          final fullValidationError = portfolio.validateOrder(
            symbol: _symbol,
            side: _side,
            rawQuantity: _qtyController.text,
            priceOverride: quote.ltp,
          );
          final activeError = _submitError ?? fullValidationError;
          final canSubmit = !_submitting && fullValidationError == null;

          return SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      // Stock & Live LTP card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: <Widget>[
                              StockAvatar(symbol: _symbol, size: 42),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Text(
                                          _symbol,
                                          style: const TextStyle(
                                            color: AppTheme.textPrimary,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.surfaceElevated,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: const Text(
                                            'NSE',
                                            style: TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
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
                                key: ValueKey<String>('ticket_ltp_$_symbol'),
                                symbol: _symbol,
                                showDirectionIcon: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Side Segmented Toggle
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: _SideButton(
                                label: 'BUY',
                                selected: isBuy,
                                color: AppTheme.gain,
                                onTap: () => _setSide(OrderSide.buy),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _SideButton(
                                label: 'SELL',
                                selected: !isBuy,
                                color: AppTheme.loss,
                                onTap: () => _setSide(OrderSide.sell),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Available Wallet & Holding Strip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'Available Balance',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    MoneyMath.formatInr(walletBalance),
                                    style: AppTheme.tabular.copyWith(
                                      color: AppTheme.textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 28,
                              color: AppTheme.border,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: <Widget>[
                                  const Text(
                                    'Shares Held',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$heldQty qty',
                                    style: AppTheme.tabular.copyWith(
                                      color: heldQty > 0
                                          ? AppTheme.textPrimary
                                          : AppTheme.textMuted,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Quantity Input
                      const Text(
                        'Quantity (Shares)',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const ValueKey<String>('order_qty_field'),
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        style: AppTheme.tabular.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Enter whole shares (e.g. 10)',
                          suffixIcon: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const <Widget>[
                                Text(
                                  'MARKET',
                                  style: TextStyle(
                                    color: AppTheme.accent,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final preset in const <int>[1, 5, 10, 25, 50])
                            ActionChip(
                              label: Text(
                                '$preset',
                                style: AppTheme.tabular.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                              backgroundColor: AppTheme.surfaceElevated,
                              side: const BorderSide(color: AppTheme.border),
                              onPressed: () => _setQuickQty(preset),
                            ),
                          ActionChip(
                            label: Text(
                              isBuy ? 'Max Buy' : 'Sell All',
                              style: const TextStyle(
                                color: AppTheme.accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            backgroundColor: AppTheme.accentSoft,
                            side: BorderSide(
                              color: AppTheme.accent.withValues(alpha: 0.4),
                            ),
                            onPressed: () =>
                                _setMaxQty(quote.ltp, walletBalance, heldQty),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Live Projected Order Value Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: <Widget>[
                              _SummaryLine(
                                label: 'Order Type',
                                value: 'Market Order (Instant LTP)',
                              ),
                              const SizedBox(height: 10),
                              _SummaryLine(
                                label: 'Live LTP',
                                value: MoneyMath.formatInr(quote.ltp),
                              ),
                              const SizedBox(height: 10),
                              _SummaryLine(
                                label: 'Quantity',
                                value: parsedQty > 0 ? '$parsedQty shares' : '—',
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  const Text(
                                    'Estimated Order Value',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    key: const ValueKey<String>(
                                      'projected_order_value',
                                    ),
                                    parsedQty > 0
                                        ? MoneyMath.formatInr(projectedValue)
                                        : '₹0.00',
                                    style: AppTheme.tabular.copyWith(
                                      color: AppTheme.textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),
                    ],
                  ),
                ),

                // Sticky Validation & Submit Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(top: BorderSide(color: AppTheme.border)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (activeError != null) ...<Widget>[
                        Container(
                          key: const ValueKey<String>('order_validation_error'),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.lossSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.loss.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppTheme.loss,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  activeError,
                                  style: const TextStyle(
                                    color: AppTheme.loss,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      FilledButton(
                        key: const ValueKey<String>('submit_order_button'),
                        onPressed: canSubmit ? _submitOrder : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: sideColor,
                          disabledBackgroundColor: AppTheme.surfaceElevated,
                          foregroundColor:
                              isBuy ? const Color(0xFF041D11) : Colors.white,
                          disabledForegroundColor: AppTheme.textMuted,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                'PLACE ${isBuy ? 'BUY' : 'SELL'} ORDER',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  letterSpacing: 0.4,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.7) : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : AppTheme.textSecondary,
            fontWeight: FontWeight.w800,
            fontSize: 14,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
        Text(
          value,
          style: AppTheme.tabular.copyWith(
            color: AppTheme.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

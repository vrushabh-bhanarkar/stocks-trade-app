import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../core/money/money.dart';
import '../core/theme/app_theme.dart';
import '../domain/models/stock_quote.dart';
import '../state/app_scope.dart';
import 'sparkline_chart.dart';

/// Displays live LTP, change, change %, and optional sparkline for [symbol].
///
/// Subscribes directly to `MarketFeed.quoteListenable(symbol)` so only this
/// price cell rebuilds and flashes when [symbol] ticks.
class LiveQuotePriceBlock extends StatefulWidget {
  const LiveQuotePriceBlock({
    super.key,
    required this.symbol,
    this.showDirectionIcon = false,
    this.showSparkline = false,
    this.compact = false,
  });

  final String symbol;
  final bool showDirectionIcon;
  final bool showSparkline;
  final bool compact;

  @override
  State<LiveQuotePriceBlock> createState() => _LiveQuotePriceBlockState();
}

class _LiveQuotePriceBlockState extends State<LiveQuotePriceBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flashController;
  late StockQuote _quote;
  TickDirection _flashDirection = TickDirection.flat;
  ValueNotifier<StockQuote>? _attachedListenable;

  @override
  void initState() {
    super.initState();
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscribeToSymbol();
  }

  @override
  void didUpdateWidget(covariant LiveQuotePriceBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) {
      _unsubscribe();
      _subscribeToSymbol();
    }
  }

  void _subscribeToSymbol() {
    final feed = AppScope.read(context).marketFeed;
    final listenable =
        feed.quoteListenable(widget.symbol) as ValueNotifier<StockQuote>;
    if (_attachedListenable == listenable) return;
    _unsubscribe();
    _attachedListenable = listenable;
    _quote = listenable.value;
    listenable.addListener(_onQuoteUpdated);
  }

  void _unsubscribe() {
    _attachedListenable?.removeListener(_onQuoteUpdated);
    _attachedListenable = null;
  }

  void _onQuoteUpdated() {
    final listenable = _attachedListenable;
    if (listenable == null || !mounted) return;
    final next = listenable.value;
    final prevLtp = _quote.ltp;
    setState(() {
      _quote = next;
      if (next.ltp > prevLtp) {
        _flashDirection = TickDirection.up;
        _flashController.forward(from: 0);
      } else if (next.ltp < prevLtp) {
        _flashDirection = TickDirection.down;
        _flashController.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _unsubscribe();
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isGain = _quote.isGain;
    final changeColor = isGain ? AppTheme.gain : AppTheme.loss;
    final flashBaseColor = switch (_flashDirection) {
      TickDirection.up => AppTheme.gain,
      TickDirection.down => AppTheme.loss,
      TickDirection.flat => Colors.transparent,
    };

    final priceBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        AnimatedBuilder(
          animation: _flashController,
          builder: (context, child) {
            final t = 1.0 - Curves.easeOutCubic.transform(_flashController.value);
            final bgAlpha = _flashController.isAnimating ? t * 0.26 : 0.0;
            final borderAlpha = _flashController.isAnimating ? t * 0.55 : 0.0;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: flashBaseColor.withValues(alpha: bgAlpha),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: flashBaseColor.withValues(alpha: borderAlpha),
                  width: 0.8,
                ),
              ),
              child: child,
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (widget.showDirectionIcon &&
                  _quote.lastDirection != TickDirection.flat)
                Icon(
                  _quote.lastDirection == TickDirection.up
                      ? Icons.arrow_drop_up_rounded
                      : Icons.arrow_drop_down_rounded,
                  size: 18,
                  color: _quote.lastDirection == TickDirection.up
                      ? AppTheme.gain
                      : AppTheme.loss,
                ),
              Text(
                MoneyMath.formatInr(_quote.ltp),
                style: AppTheme.tabular.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: widget.compact ? 14.5 : 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              MoneyMath.formatInr(
                _quote.change,
                showSign: true,
                includeSymbol: false,
              ),
              style: AppTheme.tabular.copyWith(
                color: changeColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
              decoration: BoxDecoration(
                color: isGain ? AppTheme.gainSoft : AppTheme.lossSoft,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: changeColor.withValues(alpha: 0.25),
                  width: 0.6,
                ),
              ),
              child: Text(
                MoneyMath.formatPercent(_quote.changePercent),
                style: AppTheme.tabular.copyWith(
                  color: changeColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    if (!widget.showSparkline) {
      return priceBlock;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: widget.compact ? 38 : 46,
          height: 22,
          child: SparklineChart(
            points: _quote.history,
            isGain: isGain,
            strokeWidth: 1.5,
          ),
        ),
        SizedBox(width: widget.compact ? 7 : 10),
        priceBlock,
      ],
    );
  }
}

/// Compact inline LTP pill used inside pickers and secondary surfaces.
class InlineLivePrice extends StatelessWidget {
  const InlineLivePrice({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.read(context).marketFeed;
    return ValueListenableBuilder<StockQuote>(
      valueListenable: feed.quoteListenable(symbol),
      builder: (context, quote, _) {
        final color = quote.change >= Decimal.zero
            ? AppTheme.gain
            : AppTheme.loss;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(
              MoneyMath.formatInr(quote.ltp),
              style: AppTheme.tabular.copyWith(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              MoneyMath.formatPercent(quote.changePercent),
              style: AppTheme.tabular.copyWith(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
      },
    );
  }
}

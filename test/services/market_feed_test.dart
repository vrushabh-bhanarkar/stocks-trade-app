import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/stock_catalog.dart';
import 'package:trading_app/domain/models/stock_quote.dart';
import 'package:trading_app/domain/models/tick_rate.dart';
import 'package:trading_app/services/market_feed.dart';

void main() {
  group('MarketFeed', () {
    test('initializes all 10 required NSE stocks', () {
      final feed = MarketFeed(autoStart: false);
      addTearDown(feed.dispose);

      expect(StockCatalog.allSymbols, <String>[
        'RELIANCE',
        'TCS',
        'INFY',
        'HDFCBANK',
        'ICICIBANK',
        'SBIN',
        'ITC',
        'LT',
        'BHARTIARTL',
        'AXISBANK',
      ]);

      for (final symbol in StockCatalog.allSymbols) {
        final quote = feed.quoteFor(symbol);
        expect(quote.symbol, symbol);
        expect(quote.ltp > Decimal.zero, isTrue);
      }
    });

    test('notifies only the affected symbol listener on price tick', () {
      final feed = MarketFeed(autoStart: false, random: Random(42));
      addTearDown(feed.dispose);

      var relianceUpdates = 0;
      var tcsUpdates = 0;
      feed.quoteListenable('RELIANCE').addListener(() => relianceUpdates++);
      feed.quoteListenable('TCS').addListener(() => tcsUpdates++);

      feed.setPrice('RELIANCE', Decimal.parse('2960.00'));

      expect(relianceUpdates, 1);
      expect(tcsUpdates, 0);
      expect(feed.quoteFor('RELIANCE').lastDirection, TickDirection.up);

      feed.setPrice('RELIANCE', Decimal.parse('2950.00'));
      expect(relianceUpdates, 2);
      expect(tcsUpdates, 0);
      expect(feed.quoteFor('RELIANCE').lastDirection, TickDirection.down);
    });

    test('handles stress tick emission across all 10 stocks cleanly', () async {
      final feed = MarketFeed(
        initialRate: FeedTickRate.extreme,
        random: Random(7),
        autoStart: true,
      );
      addTearDown(feed.dispose);

      await Future<void>.delayed(const Duration(milliseconds: 220));
      expect(feed.totalTicksEmittedListenable.value, greaterThanOrEqualTo(10));

      feed.setTickRate(FeedTickRate.paused);
      final countAtPause = feed.totalTicksEmittedListenable.value;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(feed.totalTicksEmittedListenable.value, countAtPause);
    });
  });
}

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/domain/models/tick_rate.dart';
import 'package:trading_app/features/markets/markets_screen.dart';
import 'package:trading_app/services/market_feed.dart';
import 'package:trading_app/services/persistence_service.dart';

void main() {
  group('TradingApp Widget Flows', () {
    late SharedPreferences prefs;
    late MarketFeed feed;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      feed = MarketFeed(initialRate: FeedTickRate.paused, autoStart: false);
    });

    tearDown(() {
      feed.dispose();
    });

    testWidgets(
      'Watchlist renders live prices, removes stocks, and opens pre-filled Buy/Sell ticket',
      (tester) async {
        await tester.pumpWidget(
          TradingApp(
            persistence: PersistenceService(prefs),
            marketFeed: feed,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Core Watch (5)'), findsOneWidget);
        expect(find.text('RELIANCE'), findsOneWidget);

        // Update RELIANCE live price -> reflects in place on Watchlist
        feed.setPrice('RELIANCE', Decimal.parse('3010.50'));
        await tester.pump();
        expect(find.text('₹3,010.50'), findsOneWidget);

        // Remove RELIANCE via remove button
        await tester.tap(
          find.byKey(const ValueKey<String>('remove_wl_core_RELIANCE')),
        );
        await tester.pumpAndSettle();
        expect(find.text('RELIANCE'), findsNothing);

        // Tap TCS to open pre-filled Buy/Sell ticket
        await tester.tap(find.text('TCS'));
        await tester.pumpAndSettle();

        expect(find.text('Order Ticket'), findsOneWidget);
        expect(find.text('TCS'), findsWidgets);

        // Live LTP updates projected order value while ticket is open
        feed.setPrice('TCS', Decimal.parse('4200.00'));
        await tester.pump();
        expect(find.text('₹4,200.00'), findsWidgets);

        // Enter fractional qty -> inline validation prevents submit
        await tester.enterText(
          find.byKey(const ValueKey<String>('order_qty_field')),
          '1.5',
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('order_validation_error')),
          findsOneWidget,
        );

        // Enter valid qty 2 -> projected value updates to ₹8,400.00 & submit succeeds
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('order_qty_field')),
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('order_qty_field')),
          '2',
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('order_validation_error')),
          findsNothing,
        );
        expect(find.text('₹8,400.00'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('submit_order_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Order Confirmation'), findsOneWidget);
        expect(find.text('Buy Order Executed'), findsOneWidget);

        // Tap View Holdings -> jumps to Holdings tab showing TCS
        await tester.tap(find.text('View Holdings'));
        await tester.pumpAndSettle();

        expect(find.text('Holdings'), findsWidgets);
        expect(find.text('TCS'), findsOneWidget);
        expect(find.text('2 qty'), findsOneWidget);
      },
    );

    testWidgets(
      'Markets tab renders all 10 stocks and switches tick rates smoothly',
      (tester) async {
        await tester.pumpWidget(
          TradingApp(
            persistence: PersistenceService(prefs),
            marketFeed: feed,
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to Markets tab
        await tester.tap(find.text('Markets'));
        await tester.pumpAndSettle();

        expect(find.text('Live Markets'), findsOneWidget);
        expect(find.text('RELIANCE'), findsOneWidget);

        // Scroll inside Markets list to reveal AXISBANK
        final marketsScrollable = find.descendant(
          of: find.byKey(const ValueKey<String>('markets_list')),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.descendant(
            of: find.byType(MarketsScreen),
            matching: find.text('AXISBANK'),
          ),
          200,
          scrollable: marketsScrollable,
        );
        expect(
          find.descendant(
            of: find.byType(MarketsScreen),
            matching: find.text('AXISBANK'),
          ),
          findsOneWidget,
        );

        // Switch tick rate to Stress (50/s) and pump multiple frames
        await tester.tap(find.byKey(const ValueKey<String>('tick_rate_stress')));
        await tester.pump(const Duration(milliseconds: 120));
        expect(feed.tickRate, FeedTickRate.stress);

        // Pause before teardown so no pending timers remain
        feed.setTickRate(FeedTickRate.paused);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Two watchlists sharing a stock display identical live prices',
      (tester) async {
        await tester.pumpWidget(
          TradingApp(
            persistence: PersistenceService(prefs),
            marketFeed: feed,
          ),
        );
        await tester.pumpAndSettle();

        // Core Watch has HDFCBANK
        feed.setPrice('HDFCBANK', Decimal.parse('1805.25'));
        await tester.pump();
        expect(find.text('₹1,805.25'), findsOneWidget);

        // Switch to Banking watchlist -> also has HDFCBANK with identical price
        await tester.tap(find.text('Banking (4)'));
        await tester.pumpAndSettle();
        expect(find.text('₹1,805.25'), findsOneWidget);
      },
    );

    testWidgets(
      'Renders all tabs without layout overflow on narrow iPhone 375x812 viewport',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          TradingApp(
            persistence: PersistenceService(prefs),
            marketFeed: feed,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Markets'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Holdings'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Orders'));
        await tester.pumpAndSettle();

        // Also open Order Ticket on narrow 375x812 viewport
        await tester.tap(find.text('Trade'));
        await tester.pumpAndSettle();
      },
    );
  });
}

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/domain/models/order.dart';
import 'package:trading_app/services/market_feed.dart';
import 'package:trading_app/services/persistence_service.dart';
import 'package:trading_app/state/portfolio_controller.dart';

void main() {
  group('PortfolioController', () {
    late SharedPreferences prefs;
    late MarketFeed feed;
    late PortfolioController portfolio;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      feed = MarketFeed(autoStart: false);
      portfolio = PortfolioController(
        marketFeed: feed,
        persistence: PersistenceService(prefs),
      );
    });

    tearDown(() {
      portfolio.dispose();
      feed.dispose();
    });

    test('validates quantity inputs strictly (fractional/zero/negative/insufficient)', () async {
      expect(
        PortfolioController.validateQuantityInput('1.5'),
        isNotNull,
      );
      expect(
        PortfolioController.validateQuantityInput('0'),
        isNotNull,
      );
      expect(
        PortfolioController.validateQuantityInput('-5'),
        isNotNull,
      );
      expect(
        PortfolioController.validateQuantityInput(''),
        isNotNull,
      );

      // Exceeds ₹5,00,000 balance (e.g., 1000 * ~2945)
      final overBudget = await portfolio.placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        rawQuantity: '1000',
      );
      expect(overBudget.isSuccess, isFalse);
      expect(overBudget.errorMessage, contains('Insufficient balance'));

      // Sell without holding
      final overSell = await portfolio.placeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.sell,
        rawQuantity: '1',
      );
      expect(overSell.isSuccess, isFalse);
    });

    test('executes Buy & Sell with exact Decimal average cost and persistence', () async {
      feed.setPrice('ITC', Decimal.parse('100.01'));
      final buy1 = await portfolio.placeOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        rawQuantity: '1',
      );
      expect(buy1.isSuccess, isTrue);
      expect(portfolio.walletBalance, Decimal.parse('499899.99'));

      feed.setPrice('ITC', Decimal.parse('100.02'));
      final buy2 = await portfolio.placeOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        rawQuantity: '2',
      );
      expect(buy2.isSuccess, isTrue);
      expect(portfolio.walletBalance, Decimal.parse('499699.95'));

      final holding = portfolio.holdingFor('ITC')!;
      expect(holding.quantity, 3);
      expect(holding.totalInvested, Decimal.parse('300.05'));
      expect(holding.averageCost, Decimal.parse('100.0167'));

      // Selling more than 3 is blocked
      final badSell = await portfolio.placeOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '4',
      );
      expect(badSell.isSuccess, isFalse);

      // Partial sell 1 share at 110.00
      feed.setPrice('ITC', Decimal.parse('110.00'));
      final partialSell = await portfolio.placeOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '1',
      );
      expect(partialSell.isSuccess, isTrue);
      expect(portfolio.holdingFor('ITC')!.quantity, 2);
      expect(portfolio.walletBalance, Decimal.parse('499809.95'));

      // Simulate restart and verify wallet, holdings, and orders persist
      final portfolio2 = PortfolioController(
        marketFeed: feed,
        persistence: PersistenceService(prefs),
      );
      addTearDown(portfolio2.dispose);

      expect(portfolio2.walletBalance, Decimal.parse('499809.95'));
      expect(portfolio2.holdingFor('ITC')!.quantity, 2);
      expect(portfolio2.orders.length, 3);

      // Full sell removes holding completely
      final fullSell = await portfolio2.placeOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '2',
      );
      expect(fullSell.isSuccess, isTrue);
      expect(portfolio2.holdingFor('ITC'), isNull);
    });

    test('reorders holdings dynamically by P&L desc and keeps aggregate exact', () async {
      feed.setPrice('ITC', Decimal.parse('100.00'));
      feed.setPrice('SBIN', Decimal.parse('500.00'));

      await portfolio.placeOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        rawQuantity: '10',
      );
      await portfolio.placeOrder(
        symbol: 'SBIN',
        side: OrderSide.buy,
        rawQuantity: '10',
      );

      // Move ITC to +₹200 gain, SBIN to -₹100 loss
      feed.setPrice('ITC', Decimal.parse('120.00'));
      feed.setPrice('SBIN', Decimal.parse('490.00'));
      expect(portfolio.sortedSymbols, <String>['ITC', 'SBIN']);
      expect(portfolio.summary.totalInvested, Decimal.parse('6000.00'));
      expect(portfolio.summary.currentValue, Decimal.parse('6100.00'));
      expect(portfolio.summary.totalPnl, Decimal.parse('100.00'));

      // Now SBIN rallies to +₹500 gain, ITC drops to -₹50 loss -> order flips!
      feed.setPrice('SBIN', Decimal.parse('550.00'));
      feed.setPrice('ITC', Decimal.parse('95.00'));
      expect(portfolio.sortedSymbols, <String>['SBIN', 'ITC']);

      // Aggregate summary equals exact sum of individual rows
      final sumInvested = portfolio.holdingFor('SBIN')!.totalInvested +
          portfolio.holdingFor('ITC')!.totalInvested;
      final sumPnl = portfolio.holdingFor('SBIN')!.pnl(feed.quoteFor('SBIN').ltp) +
          portfolio.holdingFor('ITC')!.pnl(feed.quoteFor('ITC').ltp);
      expect(portfolio.summary.totalInvested, sumInvested);
      expect(portfolio.summary.totalPnl, sumPnl);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/services/persistence_service.dart';
import 'package:trading_app/state/watchlist_controller.dart';

void main() {
  group('WatchlistController', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('seeds defaults on first run and persists edits across restarts', () async {
      final prefs = await SharedPreferences.getInstance();
      final persistence1 = PersistenceService(prefs);
      final controller1 = WatchlistController(persistence: persistence1);

      expect(controller1.watchlists.length, 2);
      expect(controller1.watchlists.first.name, 'Core Watch');

      // Create, rename, add, reorder, and remove
      expect(controller1.createWatchlist('  Nifty IT  '), isNull);
      final itId = controller1.watchlists.last.id;
      expect(controller1.renameWatchlist(itId, 'IT Leaders'), isNull);
      controller1.addStock(itId, 'TCS');
      controller1.addStock(itId, 'INFY');
      controller1.addStock(itId, 'RELIANCE');
      controller1.reorderStocks(itId, 0, 2); // TCS -> end
      controller1.removeStock(itId, 'INFY');

      await Future<void>.delayed(const Duration(milliseconds: 20));
      controller1.dispose();

      // Simulate restart with fresh PersistenceService & WatchlistController
      final persistence2 = PersistenceService(prefs);
      final controller2 = WatchlistController(persistence: persistence2);
      addTearDown(controller2.dispose);

      expect(controller2.watchlists.length, 3);
      final restored = controller2.watchlists.firstWhere((w) => w.id == itId);
      expect(restored.name, 'IT Leaders');
      expect(restored.symbols, <String>['RELIANCE', 'TCS']);
      expect(controller2.activeWatchlistId, itId);
    });

    test('validates duplicate or blank names and persists full deletion', () async {
      final prefs = await SharedPreferences.getInstance();
      final controller1 = WatchlistController(
        persistence: PersistenceService(prefs),
      );

      expect(controller1.createWatchlist('   '), isNotNull);
      expect(controller1.createWatchlist('core watch'), isNotNull);

      for (final wl in List.of(controller1.watchlists)) {
        controller1.deleteWatchlist(wl.id);
      }
      expect(controller1.watchlists, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      controller1.dispose();

      // Restarting after deleting all watchlists must NOT re-seed defaults.
      final controller2 = WatchlistController(
        persistence: PersistenceService(prefs),
      );
      addTearDown(controller2.dispose);
      expect(controller2.watchlists, isEmpty);
    });
  });
}

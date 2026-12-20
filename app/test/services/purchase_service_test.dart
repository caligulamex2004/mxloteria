import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/purchase_service.dart';
import 'package:mxloteria/services/settings_storage.dart';

void main() {
  group('DeckCatalog', () {
    test('defines metadata for every DeckThemeId with unique SKUs', () {
      expect(DeckCatalog.entries.length, equals(DeckThemeId.values.length));

      final classic = DeckCatalog.entryFor(DeckThemeId.classic);
      expect(classic.isFree, isTrue);
      expect(classic.productId, isNull);
      expect(classic.entitlementId, isNull);

      final premiumEntries =
          DeckCatalog.entries.where((DeckCatalogEntry e) => !e.isFree).toList();
      final productIds =
          premiumEntries.map((e) => e.productId).whereType<String>().toSet();
      final entitlementIds = premiumEntries
          .map((e) => e.entitlementId)
          .whereType<String>()
          .toSet();

      expect(productIds.length, equals(premiumEntries.length));
      expect(entitlementIds.length, equals(premiumEntries.length));
    });
  });

  group('LocalPurchaseService', () {
    test('strictly denies purchases and entitlements when simulation is off',
        () async {
      final storage = InMemorySettingsStorage(
        initialEntitlements: const <String>{'deck_dia_de_muertos'},
      );
      final service = LocalPurchaseService(storage: storage);
      addTearDown(service.dispose);

      await service.initialize();

      expect(service.isStoreAvailable, isFalse);
      expect(service.hasEntitlement('deck_dia_de_muertos'), isFalse);

      final buy = await service.purchaseProduct(
        DeckCatalog.entryFor(DeckThemeId.diaDeMuertos).productId!,
      );
      expect(buy.status, equals(PurchaseStatus.unavailable));
      expect(service.hasEntitlement('deck_dia_de_muertos'), isFalse);

      final restore = await service.restorePurchases();
      expect(restore.status, equals(RestoreStatus.nothingToRestore));
    });

    test('persists single-deck purchases and restores them on fresh instance',
        () async {
      final storage = InMemorySettingsStorage();
      final firstSession = LocalPurchaseService(
        storage: storage,
        allowDebugSimulation: true,
      );
      addTearDown(firstSession.dispose);

      await firstSession.initialize();
      final diaEntry = DeckCatalog.entryFor(DeckThemeId.diaDeMuertos);
      final luchaEntry = DeckCatalog.entryFor(DeckThemeId.luchaLibre);

      final result = await firstSession.purchaseProduct(diaEntry.productId!);
      expect(result.isSuccess, isTrue);
      expect(firstSession.hasEntitlement(diaEntry.entitlementId!), isTrue);
      expect(firstSession.hasEntitlement(luchaEntry.entitlementId!), isFalse);

      // Fresh app launch against the same persistent storage keeps permanent access.
      final secondSession = LocalPurchaseService(
        storage: storage,
        allowDebugSimulation: true,
      );
      addTearDown(secondSession.dispose);

      await secondSession.initialize();
      expect(secondSession.hasEntitlement(diaEntry.entitlementId!), isTrue);
      expect(secondSession.hasEntitlement(luchaEntry.entitlementId!), isFalse);

      final restore = await secondSession.restorePurchases();
      expect(restore.status, equals(RestoreStatus.restored));
      expect(
        restore.restoredEntitlements,
        contains(diaEntry.entitlementId),
      );
    });

    test('All-Decks Bundle unlocks every premium deck entitlement permanently',
        () async {
      final storage = InMemorySettingsStorage();
      final service = LocalPurchaseService(
        storage: storage,
        allowDebugSimulation: true,
      );
      addTearDown(service.dispose);

      await service.initialize();
      final result = await service.purchaseProduct(
        DeckCatalog.allDecksBundleProductId,
      );
      expect(result.isSuccess, isTrue);

      for (final entitlement in DeckCatalog.allPremiumEntitlementIds) {
        expect(service.hasEntitlement(entitlement), isTrue);
      }
    });
  });
}

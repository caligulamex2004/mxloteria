import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/purchase_service.dart';
import 'package:mxloteria/services/revenuecat_purchase_service.dart';
import 'package:mxloteria/services/settings_storage.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;

class _FakeRevenueCatClient implements RevenueCatClient {
  bool configured = false;
  rc.LogLevel? lastLogLevel;
  rc.PurchasesConfiguration? lastConfiguration;
  rc.ProductCategory? lastFetchedCategory;
  final Set<rc.CustomerInfoUpdateListener> listeners =
      <rc.CustomerInfoUpdateListener>{};

  rc.CustomerInfo currentCustomerInfo = _customerInfo();
  List<rc.StoreProduct> storeProducts = <rc.StoreProduct>[];
  PlatformException? purchaseError;
  bool getCustomerInfoShouldThrow = false;

  @override
  Future<void> setLogLevel(rc.LogLevel level) async {
    lastLogLevel = level;
  }

  @override
  Future<bool> isConfigured() async => configured;

  @override
  Future<void> configure(rc.PurchasesConfiguration configuration) async {
    configured = true;
    lastConfiguration = configuration;
  }

  @override
  void addCustomerInfoUpdateListener(rc.CustomerInfoUpdateListener listener) {
    listeners.add(listener);
  }

  @override
  void removeCustomerInfoUpdateListener(
    rc.CustomerInfoUpdateListener listener,
  ) {
    listeners.remove(listener);
  }

  @override
  Future<rc.CustomerInfo> getCustomerInfo() async {
    if (getCustomerInfoShouldThrow) {
      throw PlatformException(
        code: '${rc.PurchasesErrorCode.networkError.index}',
        message: 'Offline',
      );
    }
    return currentCustomerInfo;
  }

  @override
  Future<List<rc.StoreProduct>> getProducts(
    List<String> productIdentifiers, {
    required rc.ProductCategory productCategory,
  }) async {
    lastFetchedCategory = productCategory;
    return storeProducts
        .where((p) => productIdentifiers.contains(p.identifier))
        .toList(growable: false);
  }

  @override
  Future<rc.PurchaseResult> purchaseStoreProduct(
    rc.StoreProduct product,
  ) async {
    if (purchaseError != null) {
      throw purchaseError!;
    }
    final nextPurchased = <String>{
      ...currentCustomerInfo.allPurchasedProductIdentifiers,
      product.identifier,
    };
    final nextActive = <String>{
      ...currentCustomerInfo.entitlements.active.keys,
    };
    if (product.identifier == DeckCatalog.allDecksBundleProductId) {
      nextActive.add(DeckCatalog.allDecksBundleEntitlementId);
    } else {
      final entry = DeckCatalog.entryForProductId(product.identifier);
      if (entry?.entitlementId != null) {
        nextActive.add(entry!.entitlementId!);
      }
    }
    currentCustomerInfo = _customerInfo(
      activeEntitlements: nextActive,
      purchasedProductIds: nextPurchased,
    );
    return rc.PurchaseResult(
      currentCustomerInfo,
      rc.StoreTransaction(
        'tx_${product.identifier}',
        product.identifier,
        '2026-12-29T16:45:00Z',
      ),
    );
  }

  @override
  Future<rc.CustomerInfo> restorePurchases() async => currentCustomerInfo;

  void emitCustomerInfo(rc.CustomerInfo info) {
    currentCustomerInfo = info;
    for (final listener in listeners.toList()) {
      listener(info);
    }
  }
}

rc.CustomerInfo _customerInfo({
  Set<String> activeEntitlements = const <String>{},
  Set<String> purchasedProductIds = const <String>{},
}) {
  final entitlementsMap = <String, rc.EntitlementInfo>{
    for (final id in activeEntitlements)
      id: rc.EntitlementInfo(
        id,
        true,
        false,
        '2026-12-29T16:45:00Z',
        '2026-12-29T16:45:00Z',
        'com.bearmoose.mxloteria.deck.dia_de_muertos',
        false,
      ),
  };
  return rc.CustomerInfo(
    rc.EntitlementInfos(entitlementsMap, entitlementsMap),
    const <String, String?>{},
    const <String>[],
    purchasedProductIds.toList(growable: false),
    const <rc.StoreTransaction>[],
    '2026-12-29T16:45:00Z',
    'rc_anonymous_user',
    const <String, String?>{},
    '2026-12-29T16:45:00Z',
  );
}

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
      expect(
        DeckCatalog.purchasableProductIds,
        containsAll(<String>[
          ...productIds,
          DeckCatalog.allDecksBundleProductId,
        ]),
      );
      expect(DeckCatalog.purchasableProductIds.length, equals(7));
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

      final products = await firstSession.fetchProducts(<String>{
        diaEntry.productId!,
        DeckCatalog.allDecksBundleProductId,
      });
      expect(products[diaEntry.productId!]?.priceLabel, equals(r'$2.99'));
      expect(
        products[DeckCatalog.allDecksBundleProductId]?.priceLabel,
        equals(r'$9.99'),
      );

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

  group('RevenueCatPurchaseService', () {
    test('hydrates cached entitlements offline even if getCustomerInfo fails',
        () async {
      final storage = InMemorySettingsStorage(
        initialEntitlements: const <String>{'deck_lucha_libre'},
      );
      final client = _FakeRevenueCatClient()..getCustomerInfoShouldThrow = true;
      final service = RevenueCatPurchaseService(
        storage: storage,
        apiKey: 'appl_test_key',
        client: client,
      );
      addTearDown(service.dispose);

      await service.initialize();

      expect(client.configured, isTrue);
      expect(client.lastConfiguration?.apiKey, equals('appl_test_key'));
      expect(service.isStoreAvailable, isTrue);
      expect(service.hasEntitlement('deck_lucha_libre'), isTrue);
      expect(service.hasEntitlement('deck_dia_de_muertos'), isFalse);
    });

    test('fetches non-subscription products and strips Play Store app suffix',
        () async {
      final storage = InMemorySettingsStorage();
      final client = _FakeRevenueCatClient()
        ..storeProducts = const <rc.StoreProduct>[
          rc.StoreProduct(
            'com.bearmoose.mxloteria.deck.dia_de_muertos',
            'Midnight indigo, antique gold & marigold calavera edition',
            'Día de Muertos Deck (Loteria MX)',
            2.99,
            r'$2.99',
            'USD',
            productCategory: rc.ProductCategory.nonSubscription,
          ),
          rc.StoreProduct(
            DeckCatalog.allDecksBundleProductId,
            'Unlock all 6 premium decks + 3 bonus heritage themes.',
            'All Decks Bundle (6 Decks) (Loteria MX)',
            9.99,
            r'$9.99',
            'USD',
            productCategory: rc.ProductCategory.nonSubscription,
          ),
        ];
      final service = RevenueCatPurchaseService(
        storage: storage,
        apiKey: 'goog_test_key',
        client: client,
      );
      addTearDown(service.dispose);

      await service.initialize();
      final products = await service.fetchProducts(<String>{
        'com.bearmoose.mxloteria.deck.dia_de_muertos',
        DeckCatalog.allDecksBundleProductId,
      });

      expect(
        client.lastFetchedCategory,
        equals(rc.ProductCategory.nonSubscription),
      );
      expect(
        products['com.bearmoose.mxloteria.deck.dia_de_muertos']?.title,
        equals('Día de Muertos Deck'),
      );
      expect(
        products['com.bearmoose.mxloteria.deck.dia_de_muertos']?.priceLabel,
        equals(r'$2.99'),
      );
      expect(
        products[DeckCatalog.allDecksBundleProductId]?.title,
        equals('All Decks Bundle (6 Decks)'),
      );
      expect(
        products[DeckCatalog.allDecksBundleProductId]?.priceLabel,
        equals(r'$9.99'),
      );
    });

    test('purchases All-Decks Bundle, caches entitlements, and supports restore',
        () async {
      final storage = InMemorySettingsStorage();
      final client = _FakeRevenueCatClient()
        ..storeProducts = const <rc.StoreProduct>[
          rc.StoreProduct(
            DeckCatalog.allDecksBundleProductId,
            'All 6 decks',
            'All Decks Bundle (6 Decks)',
            9.99,
            r'$9.99',
            'USD',
            productCategory: rc.ProductCategory.nonSubscription,
          ),
        ];
      final service = RevenueCatPurchaseService(
        storage: storage,
        apiKey: 'appl_test_key',
        client: client,
      );
      addTearDown(service.dispose);

      await service.initialize();

      // Purchase lazily fetches the StoreProduct if fetchProducts wasn't called yet.
      final buy = await service.purchaseProduct(
        DeckCatalog.allDecksBundleProductId,
      );
      expect(buy.isSuccess, isTrue);
      expect(
        service.hasEntitlement(DeckCatalog.allDecksBundleEntitlementId),
        isTrue,
      );
      for (final entitlement in DeckCatalog.allPremiumEntitlementIds) {
        expect(service.hasEntitlement(entitlement), isTrue);
      }
      expect(
        await storage.loadCachedEntitlements(),
        contains(DeckCatalog.allDecksBundleEntitlementId),
      );

      final restore = await service.restorePurchases();
      expect(restore.status, equals(RestoreStatus.restored));
      expect(
        restore.restoredEntitlements,
        contains(DeckCatalog.allDecksBundleEntitlementId),
      );
    });

    test('maps cancellation, pending approval, and live CustomerInfo updates',
        () async {
      final storage = InMemorySettingsStorage();
      final client = _FakeRevenueCatClient()
        ..storeProducts = const <rc.StoreProduct>[
          rc.StoreProduct(
            'com.bearmoose.mxloteria.deck.maya_aztec',
            'Maya y Azteca',
            'Maya y Azteca Deck',
            2.99,
            r'$2.99',
            'USD',
            productCategory: rc.ProductCategory.nonSubscription,
          ),
        ];
      final service = RevenueCatPurchaseService(
        storage: storage,
        apiKey: 'appl_test_key',
        client: client,
      );
      addTearDown(service.dispose);

      await service.initialize();

      client.purchaseError = PlatformException(
        code: '${rc.PurchasesErrorCode.purchaseCancelledError.index}',
        message: 'User cancelled',
      );
      final cancelled = await service.purchaseProduct(
        'com.bearmoose.mxloteria.deck.maya_aztec',
      );
      expect(cancelled.status, equals(PurchaseStatus.cancelled));

      client.purchaseError = PlatformException(
        code: '${rc.PurchasesErrorCode.paymentPendingError.index}',
        message: 'Pending Ask to Buy',
      );
      final pending = await service.purchaseProduct(
        'com.bearmoose.mxloteria.deck.maya_aztec',
      );
      expect(pending.status, equals(PurchaseStatus.pending));

      // Simulate delayed Ask-to-Buy approval arriving via CustomerInfo listener.
      final emitted = <Set<String>>[];
      final sub = service.entitlementsStream.listen(emitted.add);
      addTearDown(sub.cancel);

      client.emitCustomerInfo(
        _customerInfo(
          activeEntitlements: const <String>{'deck_maya_aztec'},
          purchasedProductIds: const <String>{
            'com.bearmoose.mxloteria.deck.maya_aztec',
          },
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(service.hasEntitlement('deck_maya_aztec'), isTrue);
      expect(emitted.last, contains('deck_maya_aztec'));
    });
  });
}

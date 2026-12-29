import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;

import '../models/deck_catalog.dart';
import 'purchase_service.dart';
import 'settings_storage.dart';

/// Compile-time RevenueCat Public SDK API Keys supplied via `--dart-define`:
/// - `--dart-define=REVENUECAT_APPLE_API_KEY=appl_...`
/// - `--dart-define=REVENUECAT_GOOGLE_API_KEY=goog_...`
///
/// Keys are never hardcoded or committed to source control.
class RevenueCatConfig {
  const RevenueCatConfig._();

  static const String appleApiKey = String.fromEnvironment(
    'REVENUECAT_APPLE_API_KEY',
  );

  static const String googleApiKey = String.fromEnvironment(
    'REVENUECAT_GOOGLE_API_KEY',
  );

  /// Returns the public RevenueCat SDK key for the active platform, or `null`
  /// when running on an unsupported platform (e.g., Web/Linux/Windows) or when
  /// no key was provided at build time.
  static String? apiKeyForPlatform({TargetPlatform? platform, bool? isWeb}) {
    if (isWeb ?? kIsWeb) {
      return null;
    }
    final target = platform ?? defaultTargetPlatform;
    final key = switch (target) {
      TargetPlatform.iOS || TargetPlatform.macOS => appleApiKey.trim(),
      TargetPlatform.android => googleApiKey.trim(),
      _ => '',
    };
    return key.isEmpty ? null : key;
  }
}

/// Thin injectable wrapper over the static [rc.Purchases] plugin API so
/// [RevenueCatPurchaseService] can be thoroughly unit-tested without native
/// MethodChannel bindings.
abstract interface class RevenueCatClient {
  Future<void> setLogLevel(rc.LogLevel level);
  Future<bool> isConfigured();
  Future<void> configure(rc.PurchasesConfiguration configuration);
  void addCustomerInfoUpdateListener(rc.CustomerInfoUpdateListener listener);
  void removeCustomerInfoUpdateListener(rc.CustomerInfoUpdateListener listener);
  Future<rc.CustomerInfo> getCustomerInfo();
  Future<List<rc.StoreProduct>> getProducts(
    List<String> productIdentifiers, {
    required rc.ProductCategory productCategory,
  });
  Future<rc.PurchaseResult> purchaseStoreProduct(rc.StoreProduct product);
  Future<rc.CustomerInfo> restorePurchases();
}

/// Default production [RevenueCatClient] backed by `purchases_flutter`.
class FlutterRevenueCatClient implements RevenueCatClient {
  const FlutterRevenueCatClient();

  @override
  Future<void> setLogLevel(rc.LogLevel level) => rc.Purchases.setLogLevel(level);

  @override
  Future<bool> isConfigured() => rc.Purchases.isConfigured;

  @override
  Future<void> configure(rc.PurchasesConfiguration configuration) =>
      rc.Purchases.configure(configuration);

  @override
  void addCustomerInfoUpdateListener(rc.CustomerInfoUpdateListener listener) =>
      rc.Purchases.addCustomerInfoUpdateListener(listener);

  @override
  void removeCustomerInfoUpdateListener(
    rc.CustomerInfoUpdateListener listener,
  ) =>
      rc.Purchases.removeCustomerInfoUpdateListener(listener);

  @override
  Future<rc.CustomerInfo> getCustomerInfo() => rc.Purchases.getCustomerInfo();

  @override
  Future<List<rc.StoreProduct>> getProducts(
    List<String> productIdentifiers, {
    required rc.ProductCategory productCategory,
  }) =>
      rc.Purchases.getProducts(
        productIdentifiers,
        productCategory: productCategory,
      );

  @override
  Future<rc.PurchaseResult> purchaseStoreProduct(rc.StoreProduct product) =>
      rc.Purchases.purchase(rc.PurchaseParams.storeProduct(product));

  @override
  Future<rc.CustomerInfo> restorePurchases() =>
      rc.Purchases.restorePurchases();
}

/// Production [PurchaseService] backed by RevenueCat (`purchases_flutter`) for
/// Apple App Store and Google Play Non-Consumable deck unlocks.
class RevenueCatPurchaseService implements PurchaseService {
  RevenueCatPurchaseService({
    required this.storage,
    required this.apiKey,
    RevenueCatClient? client,
  }) : _client = client ?? const FlutterRevenueCatClient();

  final SettingsStorage storage;
  final String apiKey;
  final RevenueCatClient _client;

  final StreamController<Set<String>> _controller =
      StreamController<Set<String>>.broadcast();
  final Set<String> _unlockedEntitlements = <String>{};
  final Map<String, rc.StoreProduct> _storeProducts =
      <String, rc.StoreProduct>{};

  bool _initialized = false;
  bool _configured = false;
  bool _disposed = false;

  @override
  bool get isStoreAvailable => _configured;

  @override
  Set<String> get unlockedEntitlements =>
      Set<String>.unmodifiable(_unlockedEntitlements);

  @override
  Stream<Set<String>> get entitlementsStream => _controller.stream;

  @override
  Future<void> initialize() async {
    if (_initialized || _disposed) {
      return;
    }
    _initialized = true;

    // 1) Hydrate locally cached verified entitlements immediately so families
    // playing offline keep uninterrupted access to purchased decks.
    final cached = await storage.loadCachedEntitlements();
    if (_disposed) {
      return;
    }
    if (cached.isNotEmpty) {
      _unlockedEntitlements
        ..clear()
        ..addAll(cached);
      _emit();
    }

    if (apiKey.trim().isEmpty) {
      return;
    }

    try {
      if (kDebugMode) {
        await _client.setLogLevel(rc.LogLevel.debug);
      } else {
        await _client.setLogLevel(rc.LogLevel.warn);
      }

      if (!await _client.isConfigured()) {
        final config = rc.PurchasesConfiguration(apiKey.trim());
        await _client.configure(config);
      }
      if (_disposed) {
        return;
      }

      _configured = true;
      _client.addCustomerInfoUpdateListener(_onCustomerInfoUpdated);

      final info = await _client.getCustomerInfo();
      if (_disposed) {
        return;
      }
      await _applyCustomerInfo(info);
    } catch (error) {
      debugPrint('RevenueCat initialization error: $error');
      // Keep locally cached verified entitlements intact if offline.
    }
  }

  @override
  bool hasEntitlement(String entitlementId) {
    return _unlockedEntitlements.contains(entitlementId) ||
        _unlockedEntitlements.contains(DeckCatalog.allDecksBundleEntitlementId);
  }

  @override
  Future<Map<String, StoreProductInfo>> fetchProducts(
    Set<String> productIds,
  ) async {
    if (!_configured || productIds.isEmpty) {
      return const <String, StoreProductInfo>{};
    }

    try {
      // Android one-time Non-Consumable IAPs require
      // `ProductCategory.nonSubscription` or Google Play returns empty results.
      final fetched = await _client.getProducts(
        productIds.toList(growable: false),
        productCategory: rc.ProductCategory.nonSubscription,
      );

      final results = <String, StoreProductInfo>{};
      for (final product in fetched) {
        _storeProducts[product.identifier] = product;
        results[product.identifier] = _toStoreProductInfo(product);
      }
      return Map<String, StoreProductInfo>.unmodifiable(results);
    } catch (error) {
      debugPrint('RevenueCat fetchProducts error: $error');
      return const <String, StoreProductInfo>{};
    }
  }

  @override
  Future<PurchaseResult> purchaseProduct(String productId) async {
    if (!_configured) {
      return const PurchaseResult(
        status: PurchaseStatus.unavailable,
        message: 'Store is currently unavailable. Please try again later.',
      );
    }

    var product = _storeProducts[productId];
    if (product == null) {
      await fetchProducts(<String>{productId});
      product = _storeProducts[productId];
    }

    if (product == null) {
      return const PurchaseResult(
        status: PurchaseStatus.unavailable,
        message: 'This deck is not yet available from the store.',
      );
    }

    try {
      final result = await _client.purchaseStoreProduct(product);
      final entitlements = await _applyCustomerInfo(result.customerInfo);
      return PurchaseResult(
        status: PurchaseStatus.purchased,
        unlockedEntitlements: entitlements,
        message: productId == DeckCatalog.allDecksBundleProductId
            ? 'All Decks Bundle unlocked permanently!'
            : 'Deck unlocked permanently!',
      );
    } on PlatformException catch (error) {
      final code = rc.PurchasesErrorHelper.getErrorCode(error);
      return _mapPlatformPurchaseError(code, productId, error);
    } catch (error) {
      debugPrint('RevenueCat purchase error: $error');
      return const PurchaseResult(
        status: PurchaseStatus.failed,
        message: 'Purchase could not be completed. Please try again.',
      );
    }
  }

  @override
  Future<RestoreResult> restorePurchases() async {
    if (!_configured) {
      return const RestoreResult(
        status: RestoreStatus.unavailable,
        message: 'Store restore is unavailable right now.',
      );
    }

    try {
      final info = await _client.restorePurchases();
      final entitlements = await _applyCustomerInfo(info);
      if (entitlements.isEmpty) {
        return const RestoreResult(
          status: RestoreStatus.nothingToRestore,
          message: 'No previous purchases found for this store account.',
        );
      }
      return RestoreResult(
        status: RestoreStatus.restored,
        restoredEntitlements: entitlements,
        message: 'Your purchased decks have been restored!',
      );
    } on PlatformException catch (error) {
      debugPrint('RevenueCat restore PlatformException: $error');
      return const RestoreResult(
        status: RestoreStatus.failed,
        message: 'Could not restore purchases. Please try again.',
      );
    } catch (error) {
      debugPrint('RevenueCat restore error: $error');
      return const RestoreResult(
        status: RestoreStatus.failed,
        message: 'Could not restore purchases. Please try again.',
      );
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    if (_configured) {
      _client.removeCustomerInfoUpdateListener(_onCustomerInfoUpdated);
    }
    unawaited(_controller.close());
  }

  void _onCustomerInfoUpdated(rc.CustomerInfo info) {
    if (_disposed) {
      return;
    }
    unawaited(_applyCustomerInfo(info));
  }

  Future<Set<String>> _applyCustomerInfo(rc.CustomerInfo info) async {
    final extracted = extractEntitlementsFromCustomerInfo(info);
    final changed = !setEquals(_unlockedEntitlements, extracted);
    _unlockedEntitlements
      ..clear()
      ..addAll(extracted);
    await storage.saveCachedEntitlements(_unlockedEntitlements);
    if (changed) {
      _emit();
    }
    return Set<String>.unmodifiable(_unlockedEntitlements);
  }

  Future<PurchaseResult> _mapPlatformPurchaseError(
    rc.PurchasesErrorCode code,
    String productId,
    PlatformException error,
  ) async {
    switch (code) {
      case rc.PurchasesErrorCode.purchaseCancelledError:
        return const PurchaseResult(status: PurchaseStatus.cancelled);
      case rc.PurchasesErrorCode.paymentPendingError:
        return const PurchaseResult(
          status: PurchaseStatus.pending,
          message:
              'Purchase is pending approval. Your deck will unlock automatically once approved.',
        );
      case rc.PurchasesErrorCode.productAlreadyPurchasedError:
        final restored = await restorePurchases();
        if (restored.status == RestoreStatus.restored) {
          return PurchaseResult(
            status: PurchaseStatus.purchased,
            unlockedEntitlements: restored.restoredEntitlements,
            message: 'Already purchased — your deck has been restored!',
          );
        }
        return const PurchaseResult(
          status: PurchaseStatus.failed,
          message:
              'You already own this item. Tap Restore in the top right to sync.',
        );
      case rc.PurchasesErrorCode.purchaseNotAllowedError:
        return const PurchaseResult(
          status: PurchaseStatus.unavailable,
          message: 'In-app purchases are restricted on this device.',
        );
      case rc.PurchasesErrorCode.networkError:
      case rc.PurchasesErrorCode.offlineConnectionError:
        return const PurchaseResult(
          status: PurchaseStatus.unavailable,
          message: 'Please connect to the internet to complete your purchase.',
        );
      case rc.PurchasesErrorCode.storeProblemError:
      case rc.PurchasesErrorCode.productNotAvailableForPurchaseError:
        return const PurchaseResult(
          status: PurchaseStatus.unavailable,
          message: 'The store is temporarily unavailable. Please try again.',
        );
      default:
        debugPrint(
          'RevenueCat purchase error ($code) for $productId: ${error.message}',
        );
        return const PurchaseResult(
          status: PurchaseStatus.failed,
          message: 'Purchase could not be completed. Please try again.',
        );
    }
  }

  StoreProductInfo _toStoreProductInfo(rc.StoreProduct product) {
    final isBundle = product.identifier == DeckCatalog.allDecksBundleProductId;
    final entry = DeckCatalog.entryForProductId(product.identifier);

    // Google Play appends "(Loteria MX)" to product titles; keep clean catalog
    // fallback titles when store strings are blank.
    final cleanTitle = product.title.trim().isNotEmpty
        ? _stripPlayStoreAppSuffix(product.title)
        : (isBundle
            ? 'All Decks Bundle (6 Decks)'
            : (entry?.themeId.displayName ?? product.identifier));

    final cleanDescription = product.description.trim().isNotEmpty
        ? product.description.trim()
        : (isBundle
            ? 'Save 44% — unlock all 6 themed 54-card decks + 3 bonus heritage themes permanently.'
            : (entry?.subtitle ?? 'Permanent 54-card deck unlock.'));

    return StoreProductInfo(
      productId: product.identifier,
      title: cleanTitle,
      description: cleanDescription,
      priceLabel: product.priceString,
      rawPrice: product.price,
      currencyCode: product.currencyCode,
    );
  }

  static String _stripPlayStoreAppSuffix(String title) {
    final trimmed = title.trim();
    const suffix = ' (Loteria MX)';
    if (trimmed.endsWith(suffix) && trimmed.length > suffix.length) {
      return trimmed.substring(0, trimmed.length - suffix.length).trim();
    }
    return trimmed;
  }

  /// Extracts all valid Loteria MX entitlement IDs from [info], combining
  /// RevenueCat active entitlements with a fallback check on
  /// `allPurchasedProductIdentifiers` for permanent non-consumables.
  @visibleForTesting
  static Set<String> extractEntitlementsFromCustomerInfo(
    rc.CustomerInfo info,
  ) {
    final granted = <String>{};

    for (final entitlementId in info.entitlements.active.keys) {
      if (entitlementId == DeckCatalog.allDecksBundleEntitlementId) {
        granted.add(DeckCatalog.allDecksBundleEntitlementId);
        granted.addAll(DeckCatalog.allPremiumEntitlementIds);
      } else if (DeckCatalog.allPremiumEntitlementIds.contains(entitlementId)) {
        granted.add(entitlementId);
      }
    }

    // Safety fallback for permanent Non-Consumables purchased on the store.
    for (final productId in info.allPurchasedProductIdentifiers) {
      if (productId == DeckCatalog.allDecksBundleProductId) {
        granted.add(DeckCatalog.allDecksBundleEntitlementId);
        granted.addAll(DeckCatalog.allPremiumEntitlementIds);
      } else {
        final entry = DeckCatalog.entryForProductId(productId);
        if (entry?.entitlementId != null) {
          granted.add(entry!.entitlementId!);
        }
      }
    }

    return Set<String>.unmodifiable(granted);
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(Set<String>.unmodifiable(_unlockedEntitlements));
    }
  }
}

/// Creates the production [RevenueCatPurchaseService] when a platform-matching
/// RevenueCat public SDK key is compiled in via `--dart-define`, or falls back
/// safely to [LocalPurchaseService] (strictly denying unpaid access in release
/// builds without keys).
PurchaseService createDefaultPurchaseService({
  required SettingsStorage storage,
}) {
  final apiKey = RevenueCatConfig.apiKeyForPlatform();
  if (apiKey != null) {
    return RevenueCatPurchaseService(storage: storage, apiKey: apiKey);
  }
  return LocalPurchaseService(storage: storage);
}

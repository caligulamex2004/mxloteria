import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/deck_catalog.dart';
import 'settings_storage.dart';

/// Storefront product details fetched dynamically from Apple App Store or
/// Google Play (localized price, title, description).
@immutable
class StoreProductInfo {
  const StoreProductInfo({
    required this.productId,
    required this.title,
    required this.description,
    required this.priceLabel,
    required this.rawPrice,
    required this.currencyCode,
  });

  final String productId;
  final String title;
  final String description;
  final String priceLabel;
  final double rawPrice;
  final String currencyCode;
}

enum PurchaseStatus {
  purchased,
  cancelled,
  pending,
  unavailable,
  failed,
}

@immutable
class PurchaseResult {
  const PurchaseResult({
    required this.status,
    this.unlockedEntitlements = const <String>{},
    this.message,
  });

  final PurchaseStatus status;
  final Set<String> unlockedEntitlements;
  final String? message;

  bool get isSuccess => status == PurchaseStatus.purchased;
}

enum RestoreStatus {
  restored,
  nothingToRestore,
  unavailable,
  failed,
}

@immutable
class RestoreResult {
  const RestoreResult({
    required this.status,
    this.restoredEntitlements = const <String>{},
    this.message,
  });

  final RestoreStatus status;
  final Set<String> restoredEntitlements;
  final String? message;
}

/// Contract for Non-Consumable In-App Purchases & permanent deck entitlements.
///
/// Swap the implementation in `main.dart` to `RevenueCatPurchaseService` or
/// `StoreKitPlayPurchaseService` when ready for App Store / Play Store cutover
/// without modifying [GameController] or UI screens.
abstract interface class PurchaseService {
  /// Whether a billing store backend is currently configured and available.
  bool get isStoreAvailable;

  /// Currently verified entitlement IDs (cached locally for offline access).
  Set<String> get unlockedEntitlements;

  /// Broadcasts updated entitlement sets whenever purchases or restores occur.
  Stream<Set<String>> get entitlementsStream;

  /// Loads locally cached entitlements for immediate offline access and
  /// connects to the billing SDK if available.
  Future<void> initialize();

  /// Returns `true` if [entitlementId] is owned directly or via the
  /// [DeckCatalog.allDecksBundleEntitlementId] master entitlement.
  bool hasEntitlement(String entitlementId);

  /// Queries localized prices & descriptions for [productIds].
  Future<Map<String, StoreProductInfo>> fetchProducts(Set<String> productIds);

  /// Initiates a Non-Consumable purchase flow for [productId].
  Future<PurchaseResult> purchaseProduct(String productId);

  /// Re-syncs permanent purchases tied to the user's Apple ID / Google Account
  /// (required by Apple App Store Review Guideline 3.1.1).
  Future<RestoreResult> restorePurchases();

  void dispose();
}

/// Pre-cutover [PurchaseService] implementation backed by [SettingsStorage].
///
/// - **Release builds (`!kDebugMode`):** Strictly denies all unpaid deck
///   entitlements and reports the store as unavailable until a live StoreKit 2
///   / Google Play Billing / RevenueCat implementation is wired up.
/// - **Debug builds (`kDebugMode`) & tests:** Optionally allows simulating
///   purchase, bundle unlock, and restore flows via [allowDebugSimulation] to
///   verify the end-to-end UI and persistence before App Store Connect setup.
class LocalPurchaseService implements PurchaseService {
  LocalPurchaseService({
    required this.storage,
    this.allowDebugSimulation = false,
  });

  final SettingsStorage storage;

  /// Enables local simulated buy/restore flows in debug builds & unit tests.
  /// Always ignored in release builds (`!kDebugMode`).
  final bool allowDebugSimulation;

  final StreamController<Set<String>> _controller =
      StreamController<Set<String>>.broadcast();
  final Set<String> _unlockedEntitlements = <String>{};
  bool _initialized = false;

  bool get _canSimulate => kDebugMode && allowDebugSimulation;

  @override
  bool get isStoreAvailable => _canSimulate;

  @override
  Set<String> get unlockedEntitlements =>
      Set<String>.unmodifiable(_unlockedEntitlements);

  @override
  Stream<Set<String>> get entitlementsStream => _controller.stream;

  @override
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    // Only hydrate locally cached entitlements when a billing source or debug
    // simulator is active so release pre-cutover builds never grant access.
    if (_canSimulate) {
      final cached = await storage.loadCachedEntitlements();
      _unlockedEntitlements
        ..clear()
        ..addAll(cached);
      _emit();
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
    if (!_canSimulate) {
      return const <String, StoreProductInfo>{};
    }

    final results = <String, StoreProductInfo>{};
    for (final productId in productIds) {
      if (productId == DeckCatalog.allDecksBundleProductId) {
        results[productId] = const StoreProductInfo(
          productId: DeckCatalog.allDecksBundleProductId,
          title: 'All Decks Bundle (6 Decks)',
          description:
              'Save 44% — unlock all 6 themed 54-card decks + 3 bonus heritage themes permanently.',
          priceLabel: r'$9.99',
          rawPrice: 9.99,
          currencyCode: 'USD',
        );
        continue;
      }
      final entry = DeckCatalog.entryForProductId(productId);
      if (entry != null) {
        results[productId] = StoreProductInfo(
          productId: productId,
          title: entry.themeId.displayName,
          description: entry.subtitle,
          priceLabel: r'$2.99',
          rawPrice: 2.99,
          currencyCode: 'USD',
        );
      }
    }
    return Map<String, StoreProductInfo>.unmodifiable(results);
  }

  @override
  Future<PurchaseResult> purchaseProduct(String productId) async {
    if (!_canSimulate) {
      return const PurchaseResult(
        status: PurchaseStatus.unavailable,
        message: 'Store purchases are not enabled yet.',
      );
    }

    final granted = <String>{};
    if (productId == DeckCatalog.allDecksBundleProductId) {
      granted.add(DeckCatalog.allDecksBundleEntitlementId);
      granted.addAll(DeckCatalog.allPremiumEntitlementIds);
    } else {
      final entry = DeckCatalog.entryForProductId(productId);
      if (entry == null || entry.entitlementId == null) {
        return PurchaseResult(
          status: PurchaseStatus.failed,
          message: 'Unknown product: $productId',
        );
      }
      granted.add(entry.entitlementId!);
    }

    _unlockedEntitlements.addAll(granted);
    await storage.saveCachedEntitlements(_unlockedEntitlements);
    _emit();

    return PurchaseResult(
      status: PurchaseStatus.purchased,
      unlockedEntitlements: Set<String>.unmodifiable(granted),
      message: 'Deck unlocked!',
    );
  }

  @override
  Future<RestoreResult> restorePurchases() async {
    if (!_canSimulate) {
      return const RestoreResult(
        status: RestoreStatus.nothingToRestore,
        message: 'No previous purchases found.',
      );
    }

    final cached = await storage.loadCachedEntitlements();
    _unlockedEntitlements
      ..clear()
      ..addAll(cached);
    _emit();

    if (_unlockedEntitlements.isEmpty) {
      return const RestoreResult(
        status: RestoreStatus.nothingToRestore,
        message: 'No previous purchases found.',
      );
    }

    return RestoreResult(
      status: RestoreStatus.restored,
      restoredEntitlements: Set<String>.unmodifiable(_unlockedEntitlements),
      message: 'Purchases restored.',
    );
  }

  /// Debug-only helper to clear locally simulated purchases during testing.
  Future<void> clearSimulatedPurchases() async {
    if (!_canSimulate) {
      return;
    }
    _unlockedEntitlements.clear();
    await storage.saveCachedEntitlements(const <String>{});
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(Set<String>.unmodifiable(_unlockedEntitlements));
    }
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

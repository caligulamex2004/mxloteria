import 'package:flutter/foundation.dart';

import 'theme_deck.dart';

/// Release/availability state of a card deck in the catalog.
enum DeckReleaseStatus {
  /// Included free with the app (e.g., Clásica).
  free,

  /// Artwork complete and available for one-time Non-Consumable purchase.
  available,

  /// Planned deck whose artwork is still in production.
  comingSoon,
}

/// Store and entitlement metadata for a single themed 54-card deck.
@immutable
class DeckCatalogEntry {
  const DeckCatalogEntry({
    required this.themeId,
    required this.subtitle,
    required this.status,
    this.hasArtwork = false,
    this.entitlementId,
    this.productId,
    this.previewCardIds = const <int>[1, 23, 27],
  });

  final DeckThemeId themeId;
  final String subtitle;
  final DeckReleaseStatus status;

  /// Whether complete 54-card illustrated artwork exists for visual showcase
  /// rendering in the Decks catalog.
  final bool hasArtwork;

  /// Permanent entitlement key granted by buying either this deck's single SKU
  /// or [DeckCatalog.allDecksBundleProductId]. Null for free decks.
  final String? entitlementId;

  /// StoreKit / Google Play Non-Consumable product ID. Null for free decks.
  final String? productId;

  /// Representative card IDs shown in the Deck Preview sheet (default:
  /// El Gallo #1, La Luna #23, El Corazón #27).
  final List<int> previewCardIds;

  bool get isFree => status == DeckReleaseStatus.free;
  bool get isAvailableForPurchase => status == DeckReleaseStatus.available;
  bool get isComingSoon => status == DeckReleaseStatus.comingSoon;
}

/// Central catalog mapping every [DeckThemeId] to its store SKU, entitlement,
/// and release status.
class DeckCatalog {
  const DeckCatalog._();

  /// Optional Non-Consumable bundle SKU unlocking every premium deck.
  static const String allDecksBundleProductId =
      'com.bearmoose.mxloteria.bundle.all_decks';

  /// Master entitlement granted by [allDecksBundleProductId].
  static const String allDecksBundleEntitlementId = 'all_decks';

  static const List<DeckCatalogEntry> entries = <DeckCatalogEntry>[
    DeckCatalogEntry(
      themeId: DeckThemeId.classic,
      subtitle: 'Traditional 19th-century chromolithograph 54-card deck',
      status: DeckReleaseStatus.free,
      hasArtwork: true,
      previewCardIds: <int>[1, 25, 48],
    ),
    DeckCatalogEntry(
      themeId: DeckThemeId.diaDeMuertos,
      subtitle: 'Midnight indigo, antique gold & marigold calavera edition',
      status: DeckReleaseStatus.comingSoon,
      hasArtwork: true,
      entitlementId: 'deck_dia_de_muertos',
      productId: 'com.bearmoose.mxloteria.deck.dia_de_muertos',
      previewCardIds: <int>[1, 27, 41],
    ),
    DeckCatalogEntry(
      themeId: DeckThemeId.luchaLibre,
      subtitle: 'Peacock-vibrant Chibi luchadores, ring ropes & arena nostalgia',
      status: DeckReleaseStatus.comingSoon,
      hasArtwork: true,
      entitlementId: 'deck_lucha_libre',
      productId: 'com.bearmoose.mxloteria.deck.lucha_libre',
      previewCardIds: <int>[12, 41, 50],
    ),
    DeckCatalogEntry(
      themeId: DeckThemeId.retro8Bit,
      subtitle: 'Vibrant 8-bit NES arcade pixel-art edition of the classic deck',
      status: DeckReleaseStatus.comingSoon,
      hasArtwork: true,
      entitlementId: 'deck_retro_8bit',
      productId: 'com.bearmoose.mxloteria.deck.retro_8bit',
      previewCardIds: <int>[1, 42, 48],
    ),
    DeckCatalogEntry(
      themeId: DeckThemeId.regionalFood,
      subtitle: 'Sunlit fonda & mercado gouache portraits of iconic Mexican dishes',
      status: DeckReleaseStatus.comingSoon,
      hasArtwork: true,
      entitlementId: 'deck_regional_food',
      productId: 'com.bearmoose.mxloteria.deck.regional_food',
      previewCardIds: <int>[1, 17, 47],
    ),
    DeckCatalogEntry(
      themeId: DeckThemeId.landmarks,
      subtitle: 'Golden-age vintage travel posters of Mexican monuments, plazas & wonders',
      status: DeckReleaseStatus.comingSoon,
      hasArtwork: true,
      entitlementId: 'deck_landmarks',
      productId: 'com.bearmoose.mxloteria.deck.landmarks',
      previewCardIds: <int>[1, 14, 37],
    ),
    DeckCatalogEntry(
      themeId: DeckThemeId.mayaAztec,
      subtitle: 'Illuminated Mesoamerican codex, jade & gold stone-relief edition',
      status: DeckReleaseStatus.comingSoon,
      hasArtwork: true,
      entitlementId: 'deck_maya_aztec',
      productId: 'com.bearmoose.mxloteria.deck.maya_aztec',
      previewCardIds: <int>[1, 8, 22],
    ),
  ];

  static DeckCatalogEntry entryFor(DeckThemeId themeId) {
    return entries.firstWhere((DeckCatalogEntry e) => e.themeId == themeId);
  }

  static DeckCatalogEntry? entryForProductId(String productId) {
    for (final entry in entries) {
      if (entry.productId == productId) {
        return entry;
      }
    }
    return null;
  }

  /// All entitlement IDs across paid decks.
  static Set<String> get allPremiumEntitlementIds => Set<String>.unmodifiable(
        entries
            .map((DeckCatalogEntry e) => e.entitlementId)
            .whereType<String>(),
      );

  /// Store product IDs currently marked [DeckReleaseStatus.available].
  static Set<String> get purchasableProductIds {
    final ids = entries
        .where((DeckCatalogEntry e) => e.isAvailableForPurchase)
        .map((DeckCatalogEntry e) => e.productId)
        .whereType<String>()
        .toSet();
    if (ids.length >= 2) {
      ids.add(allDecksBundleProductId);
    }
    return Set<String>.unmodifiable(ids);
  }
}

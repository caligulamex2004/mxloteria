import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../services/purchase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';

/// Card **Decks** catalog under Settings.
///
/// Supports all four IAP deck states:
/// - **Active** (selected & playable)
/// - **Owned** (free or permanently purchased via Non-Consumable IAP)
/// - **Available** (purchasable with localized store price)
/// - **Coming Soon** (artwork in production)
///
/// Includes a mandatory **Restore Purchases** action (Apple Guideline 3.1.1)
/// and a read-only 3-card **Deck Preview** sheet.
class DecksPage extends StatelessWidget {
  const DecksPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  Future<void> _handleRestore(BuildContext context) async {
    HapticFeedback.selectionClick();
    final result = await controller.restorePurchases();
    if (!context.mounted) {
      return;
    }

    final text = switch (result.status) {
      RestoreStatus.restored =>
        result.message ?? 'Your purchased decks have been restored.',
      RestoreStatus.nothingToRestore =>
        result.message ?? 'No previous purchases found.',
      RestoreStatus.unavailable =>
        result.message ?? 'Store restore is not available yet.',
      RestoreStatus.failed =>
        result.message ?? 'Could not restore purchases. Please try again.',
    };

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _handlePurchaseDeck(
    BuildContext context,
    DeckCatalogEntry entry,
  ) async {
    HapticFeedback.selectionClick();
    final result = await controller.purchaseDeck(entry.themeId);
    if (!context.mounted) {
      return;
    }

    if (result.status == PurchaseStatus.cancelled) {
      return;
    }

    if (result.isSuccess) {
      HapticFeedback.mediumImpact();
    }

    final text = result.message ??
        (result.isSuccess
            ? '${entry.themeId.displayName} unlocked permanently!'
            : 'Purchase could not be completed.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _handlePurchaseBundle(BuildContext context) async {
    HapticFeedback.selectionClick();
    final result = await controller.purchaseAllDecksBundle();
    if (!context.mounted || result.status == PurchaseStatus.cancelled) {
      return;
    }
    if (result.isSuccess) {
      HapticFeedback.mediumImpact();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.message ??
              (result.isSuccess
                  ? 'All premium decks unlocked permanently!'
                  : 'Bundle purchase could not be completed.'),
        ),
      ),
    );
  }

  Future<void> _handleSelectDeck(
    BuildContext context,
    DeckThemeId themeId,
  ) async {
    if (controller.activeDeckTheme == themeId) {
      return;
    }
    if (controller.isRoundInProgress) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            title: Text('Switch to ${themeId.displayName}?'),
            content: const Text(
              'Switching decks starts a fresh round and deals a new 4×4 Tabla.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('confirm_switch_deck_button'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Switch Deck'),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !context.mounted) {
        return;
      }
    }
    HapticFeedback.selectionClick();
    await controller.loadDeck(themeId);
  }

  Future<void> _showDeckPreview(
    BuildContext context,
    DeckCatalogEntry entry,
  ) async {
    HapticFeedback.selectionClick();
    final previewDeck = await controller.loadDeckPreview(entry.themeId);
    if (!context.mounted) {
      return;
    }

    final style = DeckThemeStyle.fromDeckId(entry.themeId.id);
    final sampleCards = entry.previewCardIds
        .map(previewDeck.cardById)
        .whereType<LoteriaCard>()
        .toList(growable: false);
    final isUnlocked = controller.isDeckUnlocked(entry.themeId);
    final isActive = controller.activeDeckTheme == entry.themeId;
    final storeProduct = controller.storeProductFor(entry.themeId);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          child: Padding(
            key: Key('deck_preview_sheet_${entry.themeId.id}'),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  entry.themeId.displayName,
                  style: AppTheme.displaySerif(sheetContext, fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.subtitle,
                  style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 170,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < sampleCards.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: Center(
                            child: LoteriaCardWidget(
                              cardNumber: sampleCards[i].id,
                              title: sampleCards[i].name,
                              imagePath: sampleCards[i].imagePath,
                              fallbackImagePath: kDebugMode &&
                                      entry.themeId != DeckThemeId.classic &&
                                      sampleCards[i].id == 1
                                  ? 'assets/decks/classic/01.webp'
                                  : null,
                              themeStyle: style,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (isActive)
                  FilledButton.tonal(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Currently Active'),
                  )
                else if (isUnlocked)
                  FilledButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _handleSelectDeck(context, entry.themeId);
                    },
                    child: const Text('Use This Deck'),
                  )
                else if (entry.isAvailableForPurchase && storeProduct != null)
                  FilledButton.icon(
                    onPressed: controller.isPurchaseBusy
                        ? null
                        : () {
                            Navigator.of(sheetContext).pop();
                            _handlePurchaseDeck(context, entry);
                          },
                    icon: const Icon(Icons.lock_open_outlined, size: 18),
                    label: Text(
                      'Unlock Deck — ${storeProduct.priceLabel}',
                    ),
                  )
                else if (entry.isAvailableForPurchase)
                  Text(
                    'Connect to the App Store or Google Play to view pricing and unlock this deck permanently.',
                    textAlign: TextAlign.center,
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  )
                else
                  Text(
                    'Coming soon — one-time purchase with permanent access across your devices.',
                    textAlign: TextAlign.center,
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final bundleProduct = controller.allDecksBundleProduct;
        final ownsAllPremium = DeckCatalog.entries
            .where((DeckCatalogEntry e) => !e.isFree)
            .every((DeckCatalogEntry e) => controller.isDeckOwned(e.themeId));
        final featuredEntries = DeckCatalog.entries
            .where((DeckCatalogEntry e) => e.hasArtwork)
            .toList(growable: false);
        final upcomingEntries = DeckCatalog.entries
            .where((DeckCatalogEntry e) => !e.hasArtwork)
            .toList(growable: false);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Decks'),
            actions: [
              TextButton(
                key: const Key('restore_purchases_button'),
                onPressed: controller.isPurchaseBusy
                    ? null
                    : () => _handleRestore(context),
                child: const Text('Restore'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Card Artwork Decks',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Switch the illustrated 54-card deck used across Gritón and Tabla. Tap any deck to preview.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              if (bundleProduct != null && !ownsAllPremium) ...[
                const SizedBox(height: 14),
                Card(
                  key: const Key('all_decks_bundle_card'),
                  margin: EdgeInsets.zero,
                  shape: LoteriaThemeColors.of(context).cardShape(
                    borderColor: LoteriaThemeColors.of(context).secondaryAccent,
                    borderWidth: 1.5,
                  ),
                  child: ListTile(
                    leading: Icon(
                      Icons.auto_awesome,
                      color: LoteriaThemeColors.of(context).secondaryAccent,
                    ),
                    title: Text(
                      bundleProduct.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(bundleProduct.description),
                    trailing: FilledButton(
                      onPressed: controller.isPurchaseBusy
                          ? null
                          : () => _handlePurchaseBundle(context),
                      child: Text(bundleProduct.priceLabel),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              for (final entry in featuredEntries) ...[
                _VisualDeckShowcaseCard(
                  entry: entry,
                  isActive: controller.activeDeckTheme == entry.themeId,
                  isOwned: controller.isDeckOwned(entry.themeId),
                  isUnlocked: controller.isDeckUnlocked(entry.themeId),
                  isBusy: controller.isPurchaseBusy,
                  storeProduct: controller.storeProductFor(entry.themeId),
                  onPreview: () => _showDeckPreview(context, entry),
                  onSelect: () => _handleSelectDeck(context, entry.themeId),
                  onPurchase: () => _handlePurchaseDeck(context, entry),
                ),
                const SizedBox(height: 12),
              ],
              if (upcomingEntries.isNotEmpty) ...[
                const SizedBox(height: 6),
                Padding(
                  key: const Key('decks_coming_soon_header'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Text(
                        'Coming Soon',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurfaceVariant,
                              letterSpacing: 0.4,
                            ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Divider(
                          color: colorScheme.outlineVariant,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final entry in upcomingEntries) ...[
                  _CompactUpcomingDeckTile(
                    entry: entry,
                    isActive: controller.activeDeckTheme == entry.themeId,
                    isOwned: controller.isDeckOwned(entry.themeId),
                    isUnlocked: controller.isDeckUnlocked(entry.themeId),
                    isBusy: controller.isPurchaseBusy,
                    storeProduct: controller.storeProductFor(entry.themeId),
                    onPreview: () => _showDeckPreview(context, entry),
                    onSelect: () => _handleSelectDeck(context, entry.themeId),
                    onPurchase: () => _handlePurchaseDeck(context, entry),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Premium decks are one-time purchases tied permanently to your App Store or Google Play account—never a subscription. Owning any premium deck also unlocks all 3 Bonus Heritage Appearance themes. Use Restore above on a new device.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              if (GameController.isDevPreviewEnabled) ...[
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: SwitchListTile(
                    key: const Key('debug_unlock_decks_switch'),
                    secondary: Icon(
                      Icons.bug_report_outlined,
                      color: colorScheme.primary,
                    ),
                    title: const Text('Developer Preview: Unlock All Decks'),
                    subtitle: const Text(
                      'Visible in debug or DEV_PREVIEW_UNLOCK builds only so you can preview upcoming deck art locally.',
                    ),
                    value: controller.debugUnlockAllDecks,
                    onChanged: controller.setDebugUnlockAllDecks,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

String _deckStatusSubtitle({
  required DeckCatalogEntry entry,
  required bool isOwned,
  required bool isUnlocked,
}) {
  if (entry.isFree) {
    return 'Free • ${entry.subtitle}';
  }
  if (isOwned) {
    return 'Owned • ${entry.subtitle}';
  }
  if (isUnlocked) {
    return 'Developer Preview • ${entry.subtitle}';
  }
  if (entry.isAvailableForPurchase) {
    return 'One-time unlock • ${entry.subtitle}';
  }
  return 'Coming soon • ${entry.subtitle}';
}

Widget _buildDeckActionWidget({
  required BuildContext context,
  required DeckCatalogEntry entry,
  required bool isActive,
  required bool isUnlocked,
  required bool isBusy,
  required StoreProductInfo? storeProduct,
  required VoidCallback onSelect,
  required VoidCallback onPurchase,
}) {
  final deckId = entry.themeId;
  final colorScheme = Theme.of(context).colorScheme;

  if (isActive) {
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: colorScheme.primaryContainer,
      side: BorderSide.none,
      label: Text(
        'Active',
        style: TextStyle(
          color: colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
  if (isUnlocked) {
    return OutlinedButton(
      key: Key('use_deck_${deckId.id}'),
      onPressed: onSelect,
      child: const Text('Use'),
    );
  }
  if (entry.isAvailableForPurchase && storeProduct != null) {
    return FilledButton(
      key: Key('buy_deck_${deckId.id}'),
      onPressed: isBusy ? null : onPurchase,
      child: Text(storeProduct.priceLabel),
    );
  }
  if (entry.isAvailableForPurchase) {
    return const Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(Icons.lock_outline, size: 15),
      label: Text('Locked'),
    );
  }
  return const Chip(
    visualDensity: VisualDensity.compact,
    avatar: Icon(Icons.lock_outline, size: 15),
    label: Text('Coming Soon'),
  );
}

class _VisualDeckShowcaseCard extends StatelessWidget {
  const _VisualDeckShowcaseCard({
    required this.entry,
    required this.isActive,
    required this.isOwned,
    required this.isUnlocked,
    required this.isBusy,
    required this.storeProduct,
    required this.onPreview,
    required this.onSelect,
    required this.onPurchase,
  });

  final DeckCatalogEntry entry;
  final bool isActive;
  final bool isOwned;
  final bool isUnlocked;
  final bool isBusy;
  final StoreProductInfo? storeProduct;
  final VoidCallback onPreview;
  final VoidCallback onSelect;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) {
    final deckId = entry.themeId;
    final style = DeckThemeStyle.fromDeckId(deckId.id);
    final colorScheme = Theme.of(context).colorScheme;
    final isLightDeck = style.backgroundColor.computeLuminance() > 0.5;
    final stageStart = isLightDeck
        ? style.backgroundColor
        : style.backgroundColor;
    final stageEnd = isLightDeck
        ? AppTheme.linenMat
        : Color.lerp(style.backgroundColor, Colors.black, 0.32)!;
    final previewIds = entry.previewCardIds.length >= 3
        ? entry.previewCardIds.take(3).toList(growable: false)
        : const <int>[1, 23, 27];

    final themeColors = LoteriaThemeColors.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: themeColors.cardShape(
        borderColor: isActive ? colorScheme.primary : colorScheme.outlineVariant,
        borderWidth: isActive ? 2.0 : themeColors.borderWidth,
      ),
      child: InkWell(
        key: Key('deck_tile_${deckId.id}'),
        onTap: onPreview,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Visual 3-card fan artwork banner
            Container(
              height: 118,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[stageStart, stageEnd],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: style.outerBorderColor.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 0.85,
                          colors: <Color>[
                            style.cornerAccentColor.withValues(alpha: 0.22),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  _MiniCardFan(
                    key: Key('deck_fan_${deckId.id}'),
                    deckId: deckId.id,
                    cardIds: previewIds,
                    style: style,
                  ),
                ],
              ),
            ),
            // Deck metadata & action footer
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          deckId.displayName,
                          style: AppTheme.displaySerif(context, fontSize: 18),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _deckStatusSubtitle(
                            entry: entry,
                            isOwned: isOwned,
                            isUnlocked: isUnlocked,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _buildDeckActionWidget(
                    context: context,
                    entry: entry,
                    isActive: isActive,
                    isUnlocked: isUnlocked,
                    isBusy: isBusy,
                    storeProduct: storeProduct,
                    onSelect: onSelect,
                    onPurchase: onPurchase,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniCardFan extends StatelessWidget {
  const _MiniCardFan({
    super.key,
    required this.deckId,
    required this.cardIds,
    required this.style,
  });

  final String deckId;
  final List<int> cardIds;
  final DeckThemeStyle style;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      height: 106,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: const Offset(-54, 4),
            child: Transform.rotate(
              angle: -7.5 * math.pi / 180,
              child: _FanCardThumb(
                deckId: deckId,
                cardId: cardIds[0],
                style: style,
                width: 58,
                height: 87,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(54, 4),
            child: Transform.rotate(
              angle: 7.5 * math.pi / 180,
              child: _FanCardThumb(
                deckId: deckId,
                cardId: cardIds[2],
                style: style,
                width: 58,
                height: 87,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -1),
            child: _FanCardThumb(
              deckId: deckId,
              cardId: cardIds[1],
              style: style,
              width: 64,
              height: 96,
              elevated: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _FanCardThumb extends StatelessWidget {
  const _FanCardThumb({
    required this.deckId,
    required this.cardId,
    required this.style,
    required this.width,
    required this.height,
    this.elevated = false,
  });

  final String deckId;
  final int cardId;
  final DeckThemeStyle style;
  final double width;
  final double height;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final padded = cardId.toString().padLeft(2, '0');
    final imagePath = 'assets/decks/$deckId/$padded.webp';

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: style.backgroundColor,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: style.outerBorderColor,
          width: elevated ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevated ? 0.30 : 0.20),
            blurRadius: elevated ? 10 : 6,
            offset: Offset(0, elevated ? 4 : 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5.2),
        child: Image.asset(
          imagePath,
          fit: BoxFit.cover,
          cacheWidth: 160,
          errorBuilder: (_, _, _) => Center(
            child: DeckTokenEmblem(
              kind: style.tokenKind,
              color: style.cornerAccentColor,
              cutoutColor: style.backgroundColor,
              size: elevated ? 22 : 18,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactUpcomingDeckTile extends StatelessWidget {
  const _CompactUpcomingDeckTile({
    required this.entry,
    required this.isActive,
    required this.isOwned,
    required this.isUnlocked,
    required this.isBusy,
    required this.storeProduct,
    required this.onPreview,
    required this.onSelect,
    required this.onPurchase,
  });

  final DeckCatalogEntry entry;
  final bool isActive;
  final bool isOwned;
  final bool isUnlocked;
  final bool isBusy;
  final StoreProductInfo? storeProduct;
  final VoidCallback onPreview;
  final VoidCallback onSelect;
  final VoidCallback onPurchase;

  @override
  Widget build(BuildContext context) {
    final deckId = entry.themeId;
    final style = DeckThemeStyle.fromDeckId(deckId.id);
    final colorScheme = Theme.of(context).colorScheme;

    final themeColors = LoteriaThemeColors.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: themeColors.mat.withValues(alpha: 0.55),
      shape: themeColors.cardShape(
        borderColor: isActive ? colorScheme.primary : colorScheme.outlineVariant,
        borderWidth: isActive ? 1.8 : themeColors.borderWidth,
      ),
      child: ListTile(
        key: Key('deck_tile_${deckId.id}'),
        dense: true,
        leading: Container(
          width: 36,
          height: 48,
          decoration: BoxDecoration(
            color: style.backgroundColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: style.outerBorderColor, width: 2.0),
          ),
          child: Center(
            child: DeckTokenEmblem(
              kind: style.tokenKind,
              color: style.cornerAccentColor,
              cutoutColor: style.backgroundColor,
              size: 16,
            ),
          ),
        ),
        title: Text(
          deckId.displayName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          _deckStatusSubtitle(
            entry: entry,
            isOwned: isOwned,
            isUnlocked: isUnlocked,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _buildDeckActionWidget(
          context: context,
          entry: entry,
          isActive: isActive,
          isUnlocked: isUnlocked,
          isBusy: isBusy,
          storeProduct: storeProduct,
          onSelect: onSelect,
          onPurchase: onPurchase,
        ),
        onTap: onPreview,
      ),
    );
  }
}

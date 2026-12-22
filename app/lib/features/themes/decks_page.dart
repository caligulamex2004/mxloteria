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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(
                      color: AppTheme.ochreGold,
                      width: 1.5,
                    ),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.auto_awesome,
                      color: AppTheme.ochreGold,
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
              const SizedBox(height: 16),
              for (final entry in DeckCatalog.entries) ...[
                _DeckTile(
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
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Premium decks are one-time purchases tied permanently to your App Store or Google Play account—never a subscription. Use Restore above on a new device.',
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

class _DeckTile extends StatelessWidget {
  const _DeckTile({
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

  String get _statusSubtitle {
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

  @override
  Widget build(BuildContext context) {
    final deckId = entry.themeId;
    final style = DeckThemeStyle.fromDeckId(deckId.id);
    final colorScheme = Theme.of(context).colorScheme;

    Widget trailing;
    if (isActive) {
      trailing = Chip(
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
    } else if (isUnlocked) {
      trailing = OutlinedButton(
        key: Key('use_deck_${deckId.id}'),
        onPressed: onSelect,
        child: const Text('Use'),
      );
    } else if (entry.isAvailableForPurchase && storeProduct != null) {
      trailing = FilledButton(
        key: Key('buy_deck_${deckId.id}'),
        onPressed: isBusy ? null : onPurchase,
        child: Text(storeProduct!.priceLabel),
      );
    } else {
      trailing = const Chip(
        visualDensity: VisualDensity.compact,
        avatar: Icon(Icons.lock_outline, size: 15),
        label: Text('Coming Soon'),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isActive ? colorScheme.primary : colorScheme.outlineVariant,
          width: isActive ? 1.8 : 1,
        ),
      ),
      child: ListTile(
        key: Key('deck_tile_${deckId.id}'),
        leading: Container(
          width: 42,
          height: 54,
          decoration: BoxDecoration(
            color: style.backgroundColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: style.outerBorderColor, width: 2.5),
          ),
          child: Center(
            child: Icon(
              style.tokenIcon,
              size: 18,
              color: style.cornerAccentColor,
            ),
          ),
        ),
        title: Text(
          deckId.displayName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          _statusSubtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: trailing,
        onTap: onPreview,
      ),
    );
  }
}

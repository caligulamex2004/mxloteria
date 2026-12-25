import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import 'decks_page.dart';

/// Fast one-tap **Quick Deck Picker** modal bottom sheet launched directly from
/// the Gritón header pill. Shows every unlocked deck with a live 2:3 card
/// thumbnail and a shortcut to browse all decks in [DecksPage].
Future<void> showQuickDeckPickerSheet(
  BuildContext context, {
  required GameController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      final unlockedEntries = DeckCatalog.entries
          .where((DeckCatalogEntry e) => controller.isDeckUnlocked(e.themeId))
          .toList(growable: false);
      final lockedCount = DeckCatalog.entries.length - unlockedEntries.length;
      final colorScheme = Theme.of(sheetContext).colorScheme;

      Future<void> selectDeck(DeckThemeId themeId) async {
        if (controller.activeDeckTheme == themeId) {
          Navigator.of(sheetContext).pop();
          return;
        }
        Navigator.of(sheetContext).pop();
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

      return SafeArea(
        child: Padding(
          key: const Key('quick_deck_picker_sheet'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Switch Deck',
                    style: AppTheme.displaySerif(sheetContext, fontSize: 22),
                  ),
                  Text(
                    '${unlockedEntries.length} ready',
                    style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: unlockedEntries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    final entry = unlockedEntries[index];
                    final isActive =
                        controller.activeDeckTheme == entry.themeId;
                    final style = DeckThemeStyle.fromDeckId(entry.themeId.id);
                    final anchorId = entry.previewCardIds.isNotEmpty
                        ? entry.previewCardIds.first
                        : 1;
                    final paddedId = anchorId.toString().padLeft(2, '0');
                    final thumbPath =
                        'assets/decks/${entry.themeId.id}/$paddedId.webp';

                    final themeColors = LoteriaThemeColors.of(context);
                    return Material(
                      color: isActive
                          ? themeColors.accent.withValues(
                              alpha: themeColors.isDark ? 0.16 : 0.06,
                            )
                          : themeColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        key: Key('quick_deck_option_${entry.themeId.id}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => selectDeck(entry.themeId),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isActive
                                  ? colorScheme.primary
                                  : themeColors.border,
                              width: isActive ? 1.8 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: style.backgroundColor,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: style.outerBorderColor,
                                    width: 1.6,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4.5),
                                  child: Image.asset(
                                    thumbPath,
                                    fit: BoxFit.cover,
                                    cacheWidth: 140,
                                    errorBuilder: (_, _, _) => Center(
                                      child: DeckTokenEmblem(
                                        kind: style.tokenKind,
                                        color: style.cornerAccentColor,
                                        cutoutColor: style.backgroundColor,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      entry.themeId.displayName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      entry.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (isActive)
                                Icon(
                                  Icons.check_circle,
                                  color: colorScheme.primary,
                                  size: 22,
                                )
                              else
                                Icon(
                                  Icons.chevron_right,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const Key('quick_deck_browse_all_button'),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          DecksPage(controller: controller),
                    ),
                  );
                },
                icon: const Icon(Icons.style_outlined, size: 18),
                label: Text(
                  lockedCount > 0
                      ? 'Browse All Decks ($lockedCount more)'
                      : 'Browse All Decks & Previews',
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

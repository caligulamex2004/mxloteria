import 'package:material_ui/material_ui.dart';

import '../../models/deck_theme_style.dart';
import '../../models/loteria_card.dart';
import '../../theme/app_theme.dart';

/// Displays the full ordered list of cards called in the current round with
/// 2:3 card artwork thumbnails so players can visually scan history and settle
/// "¡Buenas!" / "¡Lotería!" disputes at a glance.
Future<void> showCalledHistorySheet(
  BuildContext context, {
  required List<LoteriaCard> drawnCards,
  DeckThemeStyle themeStyle = DeckThemeStyle.classic,
  String? Function(int cardId)? fallbackImagePathForCard,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) {
      final newestFirst = drawnCards.reversed.toList(growable: false);
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        builder: (BuildContext context, ScrollController scrollController) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Called Cards (${drawnCards.length})',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Newest first',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: newestFirst.isEmpty
                    ? Center(
                        child: Text(
                          'No cards called yet.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        itemCount: newestFirst.length,
                        separatorBuilder: (_, _) => const Divider(height: 16),
                        itemBuilder: (BuildContext context, int index) {
                          final card = newestFirst[index];
                          final drawOrder = drawnCards.length - index;
                          final paddedId = card.id.toString().padLeft(2, '0');
                          final isLatest = index == 0;
                          final colorScheme = Theme.of(context).colorScheme;

                          return Row(
                            key: Key('called_history_row_${card.id}'),
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _HistoryCardThumbnail(
                                key: Key('called_history_thumb_${card.id}'),
                                card: card,
                                themeStyle: themeStyle,
                                fallbackImagePath:
                                    fallbackImagePathForCard?.call(card.id),
                                isLatest: isLatest,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isLatest
                                                ? colorScheme.primary
                                                : colorScheme
                                                    .surfaceContainerHigh,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '#$paddedId',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: isLatest
                                                  ? colorScheme.onPrimary
                                                  : colorScheme.onSurface,
                                              fontFeatures:
                                                  AppTheme.tabularFigures,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            card.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      card.dicho,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontStyle: FontStyle.italic,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Draw #$drawOrder',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: isLatest
                                          ? colorScheme.primary
                                          : colorScheme.onSurfaceVariant,
                                      fontWeight: isLatest
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      );
    },
  );
}

class _HistoryCardThumbnail extends StatelessWidget {
  const _HistoryCardThumbnail({
    super.key,
    required this.card,
    required this.themeStyle,
    required this.fallbackImagePath,
    required this.isLatest,
  });

  final LoteriaCard card;
  final DeckThemeStyle themeStyle;
  final String? fallbackImagePath;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        isLatest ? Theme.of(context).colorScheme.primary : themeStyle.outerBorderColor;

    return Container(
      width: 48,
      height: 72,
      decoration: BoxDecoration(
        color: themeStyle.backgroundColor,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: borderColor,
          width: isLatest ? 2.0 : 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isLatest ? 0.22 : 0.12),
            blurRadius: isLatest ? 8 : 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5.5),
        child: Image.asset(
          card.imagePath,
          fit: BoxFit.cover,
          cacheWidth: 160,
          errorBuilder: (_, _, _) {
            final fallback = fallbackImagePath;
            if (fallback != null && fallback != card.imagePath) {
              return Image.asset(
                fallback,
                fit: BoxFit.cover,
                cacheWidth: 160,
                errorBuilder: (_, _, _) => _thumbPlaceholder(),
              );
            }
            return _thumbPlaceholder();
          },
        ),
      ),
    );
  }

  Widget _thumbPlaceholder() {
    return ColoredBox(
      color: themeStyle.backgroundColor,
      child: Center(
        child: Text(
          '#${card.id}',
          style: TextStyle(
            color: themeStyle.outerBorderColor,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

/// Shared confirmation prompt before reshuffling an active round.
Future<bool> confirmReshuffleDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Start a New Round?'),
        content: const Text(
          'This will reshuffle all 54 cards and clear placed frijolitos on the Tabla.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_reshuffle_button'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reshuffle'),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

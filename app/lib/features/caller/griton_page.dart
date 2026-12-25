import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loteria_card_widget.dart';
import '../themes/quick_deck_picker_sheet.dart';
import 'called_history_sheet.dart';
import 'griton_card_back.dart';

/// Main **Gritón** (caller) tab with manual draw, Play/Pause auto-draw timer,
/// subtle 220ms card transitions, haptics, recent cards strip, and full-screen
/// charcoal spotlight mode.
class GritonPage extends StatelessWidget {
  const GritonPage({
    super.key,
    required this.controller,
  });

  final GameController controller;

  static const List<Duration> _quickSpeedOptions = <Duration>[
    Duration(seconds: 3),
    Duration(seconds: 4),
    Duration(seconds: 6),
    Duration(seconds: 8),
  ];

  void _drawWithHaptics() {
    HapticFeedback.lightImpact();
    controller.drawNext();
  }

  void _toggleAutoPlayWithHaptics() {
    HapticFeedback.selectionClick();
    controller.toggleAutoPlay();
  }

  Future<void> _handleReshuffle(BuildContext context) async {
    if (!controller.isRoundInProgress) {
      HapticFeedback.selectionClick();
      controller.reshuffleRound();
      return;
    }
    final confirmed = await confirmReshuffleDialog(context);
    if (confirmed) {
      HapticFeedback.mediumImpact();
      controller.reshuffleRound();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final card = controller.currentCard;
        final colorScheme = Theme.of(context).colorScheme;
        final themeColors = LoteriaThemeColors.of(context);
        final isRapidFire = controller.isRapidFire;
        final recentCards = controller.drawnCards.reversed.toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Slim interactive Deck Switcher pill + remaining counter
              Row(
                children: [
                  Flexible(
                    child: Material(
                      color: themeColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        key: const Key('griton_deck_switcher_button'),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          showQuickDeckPickerSheet(
                            context,
                            controller: controller,
                          );
                        },
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: themeColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: controller.deckStyle.outerBorderColor,
                                  border: Border.all(
                                    color: controller.deckStyle.cornerAccentColor,
                                    width: 1.4,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  controller.activeDeckTheme.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: themeColors.ink,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down,
                                size: 16,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: themeColors.mat.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: themeColors.border),
                    ),
                    child: Text(
                      '${controller.remainingCount} / ${controller.totalCards} left',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: themeColors.ink,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Main spotlight card area with tap or swipe-left to draw next
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: (DragEndDetails details) {
                    if ((details.primaryVelocity ?? 0) < -250 &&
                        controller.hasNextCard) {
                      _drawWithHaptics();
                    }
                  },
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                        final slide = Tween<Offset>(
                          begin: const Offset(0, 0.035),
                          end: Offset.zero,
                        ).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(position: slide, child: child),
                        );
                      },
                      child: card == null
                          ? GritonCardBack(
                              key: const Key('griton_card_back'),
                              deckName: controller.deck.name,
                              deckStyle: controller.deckStyle,
                              totalCards: controller.totalCards,
                              onTap: controller.hasNextCard
                                  ? _drawWithHaptics
                                  : null,
                            )
                          : Container(
                              key: ValueKey<int>(card.id),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: themeColors.isDark ? 0.36 : 0.14,
                                    ),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: LoteriaCardWidget(
                                key: const Key('griton_active_card'),
                                cardNumber: card.id,
                                title: card.name,
                                imagePath: card.imagePath,
                                fallbackImagePath: controller
                                    .fallbackImagePathForCard(card.id),
                                themeStyle: controller.deckStyle,
                                onTap: controller.hasNextCard
                                    ? _drawWithHaptics
                                    : null,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Compact unified caption, primary Play/Pause & quick-settings dock
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Auto-draw countdown progress bar flush along dock top edge
                    if (isRapidFire)
                      _RapidFirePulseBar(
                        isAutoPlaying: controller.isAutoPlaying,
                      )
                    else
                      ValueListenableBuilder<double>(
                        valueListenable: controller.autoDrawProgress,
                        builder: (BuildContext context, double progress, _) {
                          return LinearProgressIndicator(
                            key: const Key('griton_countdown_bar'),
                            value: controller.isAutoPlaying ? progress : 0.0,
                            minHeight: 3.5,
                            backgroundColor: themeColors.mat,
                            color: themeColors.accent,
                          );
                        },
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  card != null
                                      ? '#${card.id.toString().padLeft(2, '0')} — ${card.name}'
                                      : controller.isAutoPlaying
                                          ? '¡Corre y se va corriendo!'
                                          : 'Ready to Call',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.displaySerif(
                                    context,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              if (card != null &&
                                  !isRapidFire &&
                                  controller.effectiveAudioMode !=
                                      AudioMode.mute) ...[
                                const SizedBox(width: 2),
                                IconButton(
                                  key: const Key('griton_replay_audio_button'),
                                  tooltip: 'Replay Call',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 34,
                                    height: 34,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    controller.replayCurrentCardAudio();
                                  },
                                  icon: const Icon(
                                    Icons.volume_up_outlined,
                                    size: 19,
                                  ),
                                ),
                              ],
                              const SizedBox(width: 6),
                              if (controller.isDeckExhausted)
                                FilledButton.icon(
                                  key: const Key('griton_play_pause_button'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () => _handleReshuffle(context),
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: const Text('New Round'),
                                )
                              else if (controller.isAutoPlaying)
                                FilledButton.tonalIcon(
                                  key: const Key('griton_play_pause_button'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: _toggleAutoPlayWithHaptics,
                                  icon: const Icon(Icons.pause, size: 18),
                                  label: const Text('Pause'),
                                )
                              else
                                FilledButton.icon(
                                  key: const Key('griton_play_pause_button'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: _toggleAutoPlayWithHaptics,
                                  icon: const Icon(Icons.play_arrow, size: 18),
                                  label: Text(
                                    isRapidFire
                                        ? 'Play (¡Pilas!)'
                                        : 'Play (${controller.settings.drawInterval.inSeconds}s)',
                                    style: const TextStyle(
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (card != null && !isRapidFire) ...[
                            const SizedBox(height: 3),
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
                          ] else if (card == null) ...[
                            const SizedBox(height: 3),
                            Text(
                              controller.isAutoPlaying
                                  ? 'Starting the round…'
                                  : isRapidFire
                                      ? '¡Ponte las pilas! Names only, back-to-back, no history.'
                                      : 'Tap or swipe the card to draw, or press Play.',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Divider(
                            height: 1,
                            color: themeColors.border,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _RapidFirePill(
                                isActive: isRapidFire,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.toggleRapidFire();
                                },
                              ),
                              if (isRapidFire)
                                Container(
                                  key: const Key('griton_rapid_fire_summary'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        themeColors.mat.withValues(alpha: 0.75),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: themeColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    'Name Only • No Timer',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                )
                              else ...[
                                _QuickAudioModePill(
                                  audioMode: controller.settings.audioMode,
                                  onSelected: (AudioMode mode) {
                                    HapticFeedback.selectionClick();
                                    controller.setAudioMode(mode);
                                  },
                                ),
                                _QuickSpeedPill(
                                  currentInterval:
                                      controller.settings.drawInterval,
                                  options: _quickSpeedOptions,
                                  onSelected: (Duration interval) {
                                    HapticFeedback.selectionClick();
                                    controller.setDrawInterval(interval);
                                  },
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // Recent called cards strip (hidden in Rapid Fire mode)
              if (isRapidFire)
                SizedBox(
                  key: const Key('griton_rapid_fire_no_history_note'),
                  height: 32,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.bolt,
                        size: 16,
                        color: themeColors.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '¡Ponte las pilas! — Recently Called hidden',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                )
              else
                _RecentCardsStrip(
                  recentCards: recentCards,
                  onViewAll: recentCards.isEmpty
                      ? null
                      : () => showCalledHistorySheet(
                            context,
                            drawnCards: controller.drawnCards,
                            themeStyle: controller.deckStyle,
                            fallbackImagePathForCard:
                                controller.fallbackImagePathForCard,
                          ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RecentCardsStrip extends StatelessWidget {
  const _RecentCardsStrip({
    required this.recentCards,
    required this.onViewAll,
  });

  final List<LoteriaCard> recentCards;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          InkWell(
            key: const Key('griton_history_button'),
            onTap: onViewAll,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history,
                    size: 16,
                    color: onViewAll == null
                        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
                        : colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Recent',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: onViewAll == null
                              ? colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.45)
                              : colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: recentCards.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'No cards called yet',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  )
                : ListView.separated(
                    key: const Key('griton_recent_list'),
                    scrollDirection: Axis.horizontal,
                    itemCount: recentCards.length.clamp(0, 12),
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (BuildContext context, int index) {
                      final item = recentCards[index];
                      return ActionChip(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        label: Text(
                          '#${item.id.toString().padLeft(2, '0')} ${item.name}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        onPressed: onViewAll,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _RapidFirePill extends StatelessWidget {
  const _RapidFirePill({
    required this.isActive,
    required this.onTap,
  });

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = LoteriaThemeColors.of(context);
    return Semantics(
      button: true,
      toggled: isActive,
      label: '¡Ponte las pilas! mode',
      child: Material(
        color: isActive
            ? themeColors.accent
            : themeColors.mat.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          key: const Key('griton_rapid_fire_button'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isActive ? themeColors.accent : themeColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bolt,
                  size: 15,
                  color:
                      isActive ? themeColors.onAccent : colorScheme.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  '¡Ponte las pilas!',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isActive
                            ? themeColors.onAccent
                            : themeColors.ink,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RapidFirePulseBar extends StatelessWidget {
  const _RapidFirePulseBar({required this.isAutoPlaying});

  final bool isAutoPlaying;

  @override
  Widget build(BuildContext context) {
    final themeColors = LoteriaThemeColors.of(context);
    return SizedBox(
      key: const Key('griton_rapid_fire_bar'),
      height: 3.5,
      child: isAutoPlaying
          ? LinearProgressIndicator(
              minHeight: 3.5,
              backgroundColor: themeColors.mat,
              color: themeColors.accent,
            )
          : ColoredBox(
              color: themeColors.accent.withValues(alpha: 0.25),
            ),
    );
  }
}

class _QuickAudioModePill extends StatelessWidget {
  const _QuickAudioModePill({
    required this.audioMode,
    required this.onSelected,
  });

  final AudioMode audioMode;
  final ValueChanged<AudioMode> onSelected;

  IconData _iconFor(AudioMode mode) {
    return switch (mode) {
      AudioMode.dicho => Icons.record_voice_over_outlined,
      AudioMode.nameOnly => Icons.volume_up_outlined,
      AudioMode.mute => Icons.volume_off_outlined,
    };
  }

  String _shortLabelFor(AudioMode mode) {
    return switch (mode) {
      AudioMode.dicho => 'Dicho',
      AudioMode.nameOnly => 'Name Only',
      AudioMode.mute => 'Muted',
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isMuted = audioMode == AudioMode.mute;

    return PopupMenuButton<AudioMode>(
      key: const Key('griton_quick_audio_button'),
      tooltip: 'Quick Audio Mode',
      onSelected: onSelected,
      itemBuilder: (BuildContext context) {
        return AudioMode.values.map((AudioMode mode) {
          final selected = mode == audioMode;
          return PopupMenuItem<AudioMode>(
            key: Key('quick_audio_option_${mode.name}'),
            value: mode,
            child: Row(
              children: [
                Icon(
                  _iconFor(mode),
                  size: 18,
                  color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(mode.label)),
                if (selected)
                  Icon(Icons.check, size: 18, color: colorScheme.primary),
              ],
            ),
          );
        }).toList(growable: false);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: LoteriaThemeColors.of(context).mat.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: LoteriaThemeColors.of(context).border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _iconFor(audioMode),
              size: 15,
              color: isMuted
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.primary,
            ),
            const SizedBox(width: 5),
            Text(
              _shortLabelFor(audioMode),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isMuted
                        ? colorScheme.onSurfaceVariant
                        : LoteriaThemeColors.of(context).ink,
                  ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickSpeedPill extends StatelessWidget {
  const _QuickSpeedPill({
    required this.currentInterval,
    required this.options,
    required this.onSelected,
  });

  final Duration currentInterval;
  final List<Duration> options;
  final ValueChanged<Duration> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<Duration>(
      key: const Key('griton_quick_speed_button'),
      tooltip: 'Quick Auto-Draw Speed',
      onSelected: onSelected,
      itemBuilder: (BuildContext context) {
        return options.map((Duration duration) {
          final selected = duration == currentInterval;
          return PopupMenuItem<Duration>(
            key: Key('quick_speed_option_${duration.inSeconds}s'),
            value: duration,
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text('${duration.inSeconds} seconds')),
                if (selected)
                  Icon(Icons.check, size: 18, color: colorScheme.primary),
              ],
            ),
          );
        }).toList(growable: false);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: LoteriaThemeColors.of(context).mat.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: LoteriaThemeColors.of(context).border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer_outlined,
              size: 15,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 5),
            Text(
              '${currentInterval.inSeconds}s',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: LoteriaThemeColors.of(context).ink,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

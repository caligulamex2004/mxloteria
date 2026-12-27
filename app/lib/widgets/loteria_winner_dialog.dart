import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/deck_theme_style.dart';
import '../models/loteria_card.dart';
import '../theme/app_theme.dart';

/// Shows a celebratory **¡Buenas! — ¡Lotería!** win verification modal with
/// animated deck-tinted confetti and visual 2:3 thumbnails of the winning
/// cards so players across the table can verify the win at a glance.
Future<void> showLoteriaWinnerDialog(
  BuildContext context, {
  Key? dialogKey,
  required String summaryLabel,
  required List<LoteriaCard> winningCards,
  List<String> fallbackCardNames = const <String>[],
  required DeckThemeStyle deckStyle,
  String? Function(int cardId)? fallbackImagePathForCard,
  required VoidCallback onKeepPlaying,
  required VoidCallback onNewRound,
  String newRoundLabel = 'Play Again',
  Key? keepPlayingKey,
  Key? newRoundKey,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _LoteriaWinnerDialog(
        key: dialogKey,
        summaryLabel: summaryLabel,
        winningCards: winningCards,
        fallbackCardNames: fallbackCardNames,
        deckStyle: deckStyle,
        fallbackImagePathForCard: fallbackImagePathForCard,
        onKeepPlaying: onKeepPlaying,
        onNewRound: onNewRound,
        newRoundLabel: newRoundLabel,
        keepPlayingKey: keepPlayingKey,
        newRoundKey: newRoundKey,
      );
    },
  );
}

class _LoteriaWinnerDialog extends StatefulWidget {
  const _LoteriaWinnerDialog({
    super.key,
    required this.summaryLabel,
    required this.winningCards,
    required this.fallbackCardNames,
    required this.deckStyle,
    required this.fallbackImagePathForCard,
    required this.onKeepPlaying,
    required this.onNewRound,
    required this.newRoundLabel,
    required this.keepPlayingKey,
    required this.newRoundKey,
  });

  final String summaryLabel;
  final List<LoteriaCard> winningCards;
  final List<String> fallbackCardNames;
  final DeckThemeStyle deckStyle;
  final String? Function(int cardId)? fallbackImagePathForCard;
  final VoidCallback onKeepPlaying;
  final VoidCallback onNewRound;
  final String newRoundLabel;
  final Key? keepPlayingKey;
  final Key? newRoundKey;

  @override
  State<_LoteriaWinnerDialog> createState() => _LoteriaWinnerDialogState();
}

class _LoteriaWinnerDialogState extends State<_LoteriaWinnerDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.maybeOf(context)?.disableAnimations ??
        false;
    if (!disableAnimations && !_confettiController.isAnimating) {
      _confettiController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = LoteriaThemeColors.of(context);
    final disableAnimations = MediaQuery.maybeOf(context)?.disableAnimations ??
        false;
    final visibleCards = widget.winningCards.take(8).toList(growable: false);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (!disableAnimations)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confettiController,
                  builder: (BuildContext context, _) {
                    return CustomPaint(
                      painter: _ConfettiBurstPainter(
                        progress: _confettiController.value,
                        palette: <Color>[
                          themeColors.secondaryAccent,
                          themeColors.accent,
                          widget.deckStyle.outerBorderColor,
                          widget.deckStyle.cornerAccentColor,
                          const Color(0xFF2E9E6E),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: ShapeDecoration(
                    color: themeColors.secondaryAccent.withValues(alpha: 0.16),
                    shape: themeColors.shapeStyle ==
                            ThemeShapeStyle.carvedStoneBevel
                        ? BeveledRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: themeColors.secondaryAccent
                                  .withValues(alpha: 0.7),
                              width: 1.8,
                            ),
                          )
                        : CircleBorder(
                            side: BorderSide(
                              color: themeColors.secondaryAccent
                                  .withValues(alpha: 0.7),
                              width: 1.8,
                            ),
                          ),
                  ),
                  child: Icon(
                    themeColors.icons.trophy,
                    size: 32,
                    color: themeColors.secondaryAccent,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '¡BUENAS!',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: themeColors.accent,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '¡Lotería!',
                  textAlign: TextAlign.center,
                  style: AppTheme.displaySerif(context, fontSize: 30),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.summaryLabel,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 16),
                if (visibleCards.isNotEmpty) ...[
                  Wrap(
                    key: const Key('winner_cards_thumbnails'),
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      for (final card in visibleCards)
                        _WinnerCardThumb(
                          card: card,
                          deckStyle: widget.deckStyle,
                          fallbackImagePath:
                              widget.fallbackImagePathForCard?.call(card.id),
                        ),
                    ],
                  ),
                  if (widget.winningCards.length > visibleCards.length) ...[
                    const SizedBox(height: 6),
                    Text(
                      '+${widget.winningCards.length - visibleCards.length} more winning cards',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ] else if (widget.fallbackCardNames.isNotEmpty)
                  Text(
                    widget.fallbackCardNames.join(' • '),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: widget.keepPlayingKey,
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onKeepPlaying();
                        },
                        child: const Text('Keep Playing'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: widget.newRoundKey,
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          Navigator.of(context).pop();
                          widget.onNewRound();
                        },
                        child: Text(widget.newRoundLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WinnerCardThumb extends StatelessWidget {
  const _WinnerCardThumb({
    required this.card,
    required this.deckStyle,
    required this.fallbackImagePath,
  });

  final LoteriaCard card;
  final DeckThemeStyle deckStyle;
  final String? fallbackImagePath;

  @override
  Widget build(BuildContext context) {
    final paddedId = card.id.toString().padLeft(2, '0');
    return SizedBox(
      width: 66,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 93,
            decoration: BoxDecoration(
              color: deckStyle.backgroundColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: deckStyle.outerBorderColor,
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    card.imagePath,
                    fit: BoxFit.cover,
                    cacheWidth: 180,
                    errorBuilder: (_, _, _) {
                      final fallback = fallbackImagePath;
                      if (fallback != null && fallback != card.imagePath) {
                        return Image.asset(
                          fallback,
                          fit: BoxFit.cover,
                          cacheWidth: 180,
                          errorBuilder: (_, _, _) => _placeholder(),
                        );
                      }
                      return _placeholder();
                    },
                  ),
                  Positioned(
                    top: 3,
                    left: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: deckStyle.badgeBackgroundColor
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: deckStyle.outerBorderColor,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        paddedId,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: deckStyle.badgeTextColor,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            card.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 10.5,
                ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return ColoredBox(
      color: deckStyle.backgroundColor,
      child: Center(
        child: Text(
          '#${card.id}',
          style: TextStyle(
            color: deckStyle.outerBorderColor,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _ConfettiBurstPainter extends CustomPainter {
  const _ConfettiBurstPainter({
    required this.progress,
    required this.palette,
  });

  final double progress;
  final List<Color> palette;

  static const int _pieceCount = 26;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) {
      return;
    }
    final opacity = (1.0 - progress).clamp(0.0, 1.0);

    for (var i = 0; i < _pieceCount; i++) {
      final seed = (i * 73 + 17) % 100 / 100.0;
      final startX = size.width * (0.08 + 0.84 * seed);
      final drift = math.sin(progress * math.pi * 3 + i) * 18.0;
      final fallY = -12.0 + (size.height + 36.0) * (progress * (0.7 + 0.5 * ((i * 29 % 10) / 10.0)));
      if (fallY > size.height + 16) {
        continue;
      }

      final color = palette[i % palette.length].withValues(alpha: opacity * 0.85);
      final paint = Paint()..color = color;

      canvas.save();
      canvas.translate(startX + drift, fallY);
      canvas.rotate(progress * math.pi * 4 * (i.isEven ? 1 : -1) + i);
      final w = i % 3 == 0 ? 7.0 : 5.0;
      final h = i % 2 == 0 ? 10.0 : 6.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

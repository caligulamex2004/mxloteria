import 'package:material_ui/material_ui.dart';

import '../../models/deck_theme_style.dart';
import '../../widgets/loteria_card_widget.dart';

/// Deck-bespoke 2:3 card back displayed in Gritón mode before the first card
/// of a round is drawn.
///
/// Adapts automatically to each deck's [DeckThemeStyle] — palette, inner frame
/// (`classicDouble` vs Lucha Libre triple green/white/red ring ropes & circular
/// turnbuckle posts), and central [DeckTokenEmblem] medallion.
class GritonCardBack extends StatelessWidget {
  const GritonCardBack({
    super.key,
    required this.deckName,
    required this.deckStyle,
    required this.totalCards,
    this.onTap,
  });

  final String deckName;
  final DeckThemeStyle deckStyle;
  final int totalCards;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isClassicLight = deckStyle == DeckThemeStyle.classic;
    final topColor = isClassicLight
        ? const Color(0xFF1F3A5F)
        : Color.lerp(deckStyle.backgroundColor, deckStyle.outerBorderColor, 0.14)!;
    final bottomColor = isClassicLight
        ? const Color(0xFF142640)
        : Color.lerp(deckStyle.backgroundColor, Colors.black, 0.25)!;
    final inkOnBack = isClassicLight
        ? const Color(0xFFF4EAD5)
        : deckStyle.badgeTextColor == const Color(0xFF1E1A18)
            ? const Color(0xFFFDF7EA)
            : const Color(0xFFF7F2E8);

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final w = constraints.maxWidth;
            final outerRadius = w * 0.05;
            final frameInset = w * 0.05;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(outerRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[topColor, bottomColor],
                ),
                border: Border.all(
                  color: deckStyle.outerBorderColor,
                  width: (w * 0.016).clamp(1.5, 4.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.36),
                    blurRadius: w * 0.08,
                    offset: Offset(0, w * 0.03),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(outerRadius - 1),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Subtle radial spotlight glow matching deck accent
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.1),
                          radius: 0.82,
                          colors: <Color>[
                            deckStyle.cornerAccentColor.withValues(alpha: 0.2),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),

                    // Deck-matching inner perimeter frame (classic double or Lucha ring ropes)
                    Padding(
                      padding: EdgeInsets.all(frameInset),
                      child: CustomPaint(
                        painter: CardBorderPainter(
                          outerColor: deckStyle.outerBorderColor,
                          innerColor: deckStyle.innerBorderColor,
                          accentColor: deckStyle.cornerAccentColor,
                          strokeWidth: (w * 0.011).clamp(1.1, 3.0),
                          frameStyle: deckStyle.frameStyle,
                        ),
                      ),
                    ),

                    // Centered deck emblem medallion & title
                    Padding(
                      padding: EdgeInsets.all(w * 0.14),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: (w * 0.72).clamp(145.0, 270.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 78,
                                  height: 78,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: deckStyle.tokenColor,
                                    border: Border.all(
                                      color: deckStyle.tokenBorderColor,
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.35),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: DeckTokenEmblem(
                                      kind: deckStyle.tokenKind,
                                      color: deckStyle.tokenIconColor,
                                      cutoutColor: deckStyle.tokenColor,
                                      size: 48,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'LOTERÍA MEXICANA',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: inkOnBack,
                                    fontFamily: deckStyle.fontFamily,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                    fontSize: 17,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: deckStyle.cornerAccentColor
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: deckStyle.cornerAccentColor
                                          .withValues(alpha: 0.65),
                                    ),
                                  ),
                                  child: Text(
                                    '$deckName • $totalCards Cards',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: deckStyle.cornerAccentColor,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Tap, swipe, or press Play',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: inkOnBack.withValues(alpha: 0.78),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

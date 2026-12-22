import 'package:material_ui/material_ui.dart';

import '../../models/deck_theme_style.dart';

/// Vintage-inspired 2:3 card back displayed in Gritón mode before the first
/// card of a round is drawn.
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
    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final w = constraints.maxWidth;
            final outerRadius = w * 0.05;
            final inset = w * 0.06;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(outerRadius),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color(0xFF1F3A5F),
                    Color(0xFF152843),
                  ],
                ),
                border: Border.all(
                  color: deckStyle.cornerAccentColor,
                  width: (w * 0.018).clamp(1.5, 4.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: w * 0.08,
                    offset: Offset(0, w * 0.03),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(inset),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(outerRadius * 0.6),
                    border: Border.all(
                      color: const Color(0xFFF4EAD5).withValues(alpha: 0.55),
                      width: (w * 0.008).clamp(1.0, 2.0),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(w * 0.08),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: (w * 0.72).clamp(140.0, 280.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFFB8292F),
                                  border: Border.all(
                                    color: deckStyle.cornerAccentColor,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.campaign,
                                  color: Color(0xFFF4EAD5),
                                  size: 36,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'LOTERÍA MEXICANA',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: const Color(0xFFF4EAD5),
                                  fontFamily: deckStyle.fontFamily,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.4,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$deckName • $totalCards Cards',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: deckStyle.cornerAccentColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Tap Next or Play to begin',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: const Color(0xFFF4EAD5)
                                      .withValues(alpha: 0.8),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

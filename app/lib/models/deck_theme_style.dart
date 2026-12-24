import 'package:material_ui/material_ui.dart';

/// Shared token emblem identifier synced identically across Flutter
/// (`LoteriaCardWidget`) and the Party Play web Tabla (`play.js`).
enum DeckTokenKind {
  /// Stylized pinto bean ("frijolito") for the Clásica deck.
  bean('bean'),

  /// Five-petal cempasúchil marigold for the Día de Muertos deck.
  marigold('marigold'),

  /// Five-point championship star for the Lucha Libre deck.
  star('star'),

  /// Crisp 8-bit pixel-art gold coin for the Retro 8-Bit deck.
  coin('coin');

  const DeckTokenKind(this.wireId);

  final String wireId;
}

class DeckThemeStyle {
  final Color backgroundColor;
  final Color outerBorderColor;
  final Color innerBorderColor;
  final Color cornerAccentColor;
  final Color badgeBackgroundColor;
  final Color badgeTextColor;
  final Color bannerBackgroundColor;
  final Color bannerTextColor;
  final Color tokenColor;
  final Color tokenBorderColor;
  final Color tokenIconColor;
  final IconData tokenIcon;
  final DeckTokenKind tokenKind;
  final String fontFamily;

  const DeckThemeStyle({
    required this.backgroundColor,
    required this.outerBorderColor,
    required this.innerBorderColor,
    required this.cornerAccentColor,
    required this.badgeBackgroundColor,
    required this.badgeTextColor,
    required this.bannerBackgroundColor,
    required this.bannerTextColor,
    required this.tokenColor,
    required this.tokenBorderColor,
    required this.tokenIconColor,
    required this.tokenIcon,
    this.tokenKind = DeckTokenKind.bean,
    this.fontFamily = 'serif',
  });

  /// Vintage 19th-century chromolithograph palette + classic frijolito token
  static const DeckThemeStyle classic = DeckThemeStyle(
    backgroundColor: Color(0xFFF4EAD5), // Aged parchment
    outerBorderColor: Color(0xFFB8292F), // Vermilion red
    innerBorderColor: Color(0xFF1F3A5F), // Cobalt blue
    cornerAccentColor: Color(0xFFD99B26), // Ochre gold
    badgeBackgroundColor: Color(0xFFF4EAD5),
    badgeTextColor: Color(0xFF1E1A18),
    bannerBackgroundColor: Color(0xFFFDF7EA),
    bannerTextColor: Color(0xFF1E1A18),
    tokenColor: Color(0xFF6B3E26), // Pinto bean brown
    tokenBorderColor: Color(0xFFFDF7EA),
    tokenIconColor: Color(0xFFD9B382),
    tokenIcon: Icons.spa,
    tokenKind: DeckTokenKind.bean,
    fontFamily: 'serif',
  );

  /// Midnight indigo, antique gold, and marigold cempasúchil palette
  static const DeckThemeStyle diaDeMuertos = DeckThemeStyle(
    backgroundColor: Color(0xFF141124), // Midnight indigo
    outerBorderColor: Color(0xFFD4A349), // Antique gold
    innerBorderColor: Color(0xFFF7EFE1), // Warm cream
    cornerAccentColor: Color(0xFFF28500), // Marigold orange
    badgeBackgroundColor: Color(0xFF141124),
    badgeTextColor: Color(0xFFF7EFE1),
    bannerBackgroundColor: Color(0xFFF7EFE1),
    bannerTextColor: Color(0xFF1E1A24),
    tokenColor: Color(0xFFF28500),
    tokenBorderColor: Color(0xFFF7EFE1),
    tokenIconColor: Color(0xFF141124),
    tokenIcon: Icons.local_florist,
    tokenKind: DeckTokenKind.marigold,
    fontFamily: 'serif',
  );

  /// Example future theme: Bold arena colors
  static const DeckThemeStyle luchaLibre = DeckThemeStyle(
    backgroundColor: Color(0xFF0D1B4C), // Arena royal blue
    outerBorderColor: Color(0xFFE63946), // Crimson mask red
    innerBorderColor: Color(0xFFFFD166), // Championship gold
    cornerAccentColor: Color(0xFFFFD166),
    badgeBackgroundColor: Color(0xFFE63946),
    badgeTextColor: Color(0xFFFFFFFF),
    bannerBackgroundColor: Color(0xFFFFD166),
    bannerTextColor: Color(0xFF0D1B4C),
    tokenColor: Color(0xFFE63946),
    tokenBorderColor: Color(0xFFFFD166),
    tokenIconColor: Color(0xFFFFD166),
    tokenIcon: Icons.star,
    tokenKind: DeckTokenKind.star,
    fontFamily: 'sans-serif-condensed',
  );

  /// Vibrant 1980s NES / Famicom arcade pixel-art palette + 8-bit gold coin
  static const DeckThemeStyle retro8Bit = DeckThemeStyle(
    backgroundColor: Color(0xFF121629), // Deep arcade navy
    outerBorderColor: Color(0xFF38E8FF), // Arcade CRT cyan
    innerBorderColor: Color(0xFFFF4D7D), // Pixel magenta accent
    cornerAccentColor: Color(0xFFF7C631), // 8-bit arcade gold
    badgeBackgroundColor: Color(0xFF121629),
    badgeTextColor: Color(0xFF38E8FF),
    bannerBackgroundColor: Color(0xFFF7C631),
    bannerTextColor: Color(0xFF121629),
    tokenColor: Color(0xFFF7C631), // 8-bit gold coin
    tokenBorderColor: Color(0xFFFFF5D6),
    tokenIconColor: Color(0xFF7A4800),
    tokenIcon: Icons.monetization_on,
    tokenKind: DeckTokenKind.coin,
    fontFamily: 'monospace',
  );

  /// Maps directly to the `deckId` field in deck.json
  static DeckThemeStyle fromDeckId(String deckId) {
    switch (deckId) {
      case 'dia_de_muertos':
        return diaDeMuertos;
      case 'lucha_libre':
        return luchaLibre;
      case 'retro_8bit':
        return retro8Bit;
      case 'classic':
      default:
        return classic;
    }
  }
}

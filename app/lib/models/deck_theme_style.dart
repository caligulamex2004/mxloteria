import 'package:material_ui/material_ui.dart';

/// Shared token emblem identifier synced identically across Flutter
/// (`LoteriaCardWidget`) and the Party Play web Tabla (`play.js`).
enum DeckTokenKind {
  /// Stylized pinto bean ("frijolito") for the Clásica deck.
  bean('bean'),

  /// Five-petal cempasúchil marigold for the Día de Muertos deck.
  marigold('marigold'),

  /// Five-point championship star emblem.
  star('star'),

  /// Stylized Mexican Lucha Libre mask for the Lucha Libre deck.
  mask('mask'),

  /// Crisp 8-bit pixel-art gold coin for the Retro 8-Bit deck.
  coin('coin'),

  /// Carved Mesoamerican jade sun medallion for the Maya y Azteca deck.
  jadeSun('jade_sun'),

  /// Vintage travel passport compass stamp for the Monumentos deck.
  compassStamp('compass_stamp'),

  /// Stylized Mexican chile pepper emblem for the Comida Regional deck.
  chilePepper('chile_pepper');

  const DeckTokenKind(this.wireId);

  final String wireId;
}

/// Perimeter frame geometry shared across Flutter, Big Screen, Guest `/play`,
/// and Printable Tablas PDF.
enum CardFrameStyle {
  /// Traditional double-line Lotería border with 4 corner diamonds.
  classicDouble('classic'),

  /// Lucha Libre wrestling ring: triple green/white/red ropes + 4 circular
  /// turnbuckle corner posts.
  luchaRing('lucha_ring'),

  /// Carved Mesoamerican step-fret (Xicalcoliuhqui / Greca) stone & gold
  /// perimeter border for Maya y Azteca.
  mesoamericanGreca('mesoamerican_greca'),

  /// Golden-age Mexican travel-poster double frame with notched Art Deco
  /// compass corners for the Monumentos deck.
  vintagePostcard('vintage_postcard'),

  /// Warm Mexican fonda & Talavera ceramic kitchen tile border with corner
  /// azulejo rosettes for the Comida Regional deck.
  talaveraKitchen('talavera_kitchen');

  const CardFrameStyle(this.wireId);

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
  final CardFrameStyle frameStyle;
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
    this.frameStyle = CardFrameStyle.classicDouble,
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

  /// Vibrant peacock-colorful Chibi Lucha Libre arena palette + triple
  /// green-white-red ring ropes, circular turnbuckle posts, and Lucha Mask token
  static const DeckThemeStyle luchaLibre = DeckThemeStyle(
    backgroundColor: Color(0xFF0D1B4C), // Deep arena royal navy
    outerBorderColor: Color(0xFFE63946), // Crimson mask red
    innerBorderColor: Color(0xFFFFD166), // Championship gold
    cornerAccentColor: Color(0xFFFFD166), // Circular gold ring posts
    badgeBackgroundColor: Color(0xFFE63946),
    badgeTextColor: Color(0xFFFFFFFF),
    bannerBackgroundColor: Color(0xFFFFD166),
    bannerTextColor: Color(0xFF0D1B4C),
    tokenColor: Color(0xFFE63946),
    tokenBorderColor: Color(0xFFFFD166),
    tokenIconColor: Color(0xFFFFD166),
    tokenIcon: Icons.masks,
    tokenKind: DeckTokenKind.mask,
    frameStyle: CardFrameStyle.luchaRing,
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

  /// Illuminated Mesoamerican codex & carved stone-relief palette + stepped
  /// Greca border & carved Jade Sun medallion token
  static const DeckThemeStyle mayaAztec = DeckThemeStyle(
    backgroundColor: Color(0xFFEFE0BE), // Sun-baked amate parchment
    outerBorderColor: Color(0xFF196F52), // Imperial Maya jade
    innerBorderColor: Color(0xFFC98E23), // Burnished temple gold
    cornerAccentColor: Color(0xFFD49B2A), // Carved temple gold grecas
    badgeBackgroundColor: Color(0xFF142A24), // Deep obsidian-jade
    badgeTextColor: Color(0xFFF6D377), // Gilded numerals
    bannerBackgroundColor: Color(0xFF142A24), // Deep obsidian-jade banner
    bannerTextColor: Color(0xFFF9ECCD), // Warm amate ivory text
    tokenColor: Color(0xFF1B7A58), // Royal jade disc
    tokenBorderColor: Color(0xFFE6B44C), // Temple gold rim
    tokenIconColor: Color(0xFFF6D377), // Carved gold sun rays
    tokenIcon: Icons.wb_sunny_outlined,
    tokenKind: DeckTokenKind.jadeSun,
    frameStyle: CardFrameStyle.mesoamericanGreca,
    fontFamily: 'serif',
  );

  /// Golden-age 1940s–1960s Mexican travel-poster lithograph palette +
  /// notched vintage postcard frame & brass compass passport-stamp token
  static const DeckThemeStyle landmarks = DeckThemeStyle(
    backgroundColor: Color(0xFFF6EBD9), // Sunlit vintage poster ivory
    outerBorderColor: Color(0xFFC1492E), // Sun-baked terracotta red
    innerBorderColor: Color(0xFF1B3B5F), // Deep Pacific indigo
    cornerAccentColor: Color(0xFFD99A2B), // Brass compass gold
    badgeBackgroundColor: Color(0xFF1B3B5F), // Indigo travel-stamp badge
    badgeTextColor: Color(0xFFF8E8C8), // Warm cream numerals
    bannerBackgroundColor: Color(0xFF1B3B5F), // Deep indigo poster title bar
    bannerTextColor: Color(0xFFFCF3E2), // Sunlit ivory text
    tokenColor: Color(0xFFC1492E), // Terracotta passport stamp
    tokenBorderColor: Color(0xFFF6EBD9), // Ivory postmark rim
    tokenIconColor: Color(0xFFF7D58B), // Brass compass rose
    tokenIcon: Icons.explore_outlined,
    tokenKind: DeckTokenKind.compassStamp,
    frameStyle: CardFrameStyle.vintagePostcard,
    fontFamily: 'serif',
  );

  /// Warm sunlit Mexican fonda & mercado gouache palette + Talavera ceramic
  /// kitchen tile border & stylized Chile Pepper token
  static const DeckThemeStyle regionalFood = DeckThemeStyle(
    backgroundColor: Color(0xFFFDF3E1), // Handmade tortilla cream
    outerBorderColor: Color(0xFFC84323), // Chile guajillo terracotta
    innerBorderColor: Color(0xFF1F6F50), // Fresh cilantro green
    cornerAccentColor: Color(0xFFE5A024), // Sunlit corn gold
    badgeBackgroundColor: Color(0xFFC84323), // Terracotta clay badge
    badgeTextColor: Color(0xFFFFF8EC), // Warm cream numerals
    bannerBackgroundColor: Color(0xFF8C2D19), // Deep mole barro clay
    bannerTextColor: Color(0xFFFFF6E6), // Crisp cream text
    tokenColor: Color(0xFF1F6F50), // Fresh cilantro/lime green disc
    tokenBorderColor: Color(0xFFFDF3E1), // Cream ceramic rim
    tokenIconColor: Color(0xFFFFD166), // Golden chile pepper emblem
    tokenIcon: Icons.local_fire_department_outlined,
    tokenKind: DeckTokenKind.chilePepper,
    frameStyle: CardFrameStyle.talaveraKitchen,
    fontFamily: 'serif',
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
      case 'maya_aztec':
        return mayaAztec;
      case 'landmarks':
        return landmarks;
      case 'regional_food':
        return regionalFood;
      case 'classic':
      default:
        return classic;
    }
  }
}

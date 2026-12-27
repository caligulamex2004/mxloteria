import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mxloteria/models/app_appearance_theme.dart';
import 'package:mxloteria/theme/app_theme.dart';

void main() {
  group('AppTheme 4-layer theme personalities', () {
    test('each of the 5 appearance themes has a unique bundled font, shape style, and craft accent', () {
      final fontFamilies = <String>{};
      final shapeStyles = <ThemeShapeStyle>{};
      final craftAccents = <ThemeCraftAccent>{};
      final craftLabels = <String>{};

      for (final themeId in AppAppearanceThemeId.values) {
        final colors = AppTheme.colorsFor(themeId);
        fontFamilies.add(colors.displayFontFamily);
        shapeStyles.add(colors.shapeStyle);
        craftAccents.add(colors.craftAccent);
        craftLabels.add(colors.craftLabel);

        final themeData = AppTheme.themeDataFor(themeId);
        expect(themeData.extension<LoteriaThemeColors>(), isNotNull);
        expect(
          themeData.brightness,
          equals(themeId.isDark ? Brightness.dark : Brightness.light),
        );
      }

      expect(fontFamilies.length, equals(AppAppearanceThemeId.values.length));
      expect(shapeStyles.length, equals(AppAppearanceThemeId.values.length));
      expect(craftAccents.length, equals(AppAppearanceThemeId.values.length));
      expect(craftLabels.length, equals(AppAppearanceThemeId.values.length));
    });

    test('Jade Oaxaca uses 45-degree beveled stone geometry, Cinzel font, and sharp icons', () {
      final jade = AppTheme.colorsFor(AppAppearanceThemeId.jadeOaxaca);
      expect(jade.displayFontFamily, equals('Cinzel'));
      expect(jade.shapeStyle, equals(ThemeShapeStyle.carvedStoneBevel));
      expect(jade.craftAccent, equals(ThemeCraftAccent.oaxacaGrecaCarving));
      expect(jade.buttonShape(), isA<BeveledRectangleBorder>());
      expect(jade.cardShape(), isA<BeveledRectangleBorder>());
      expect(jade.pillShape(), isA<BeveledRectangleBorder>());
      expect(jade.dialogShape(), isA<BeveledRectangleBorder>());
      expect(
        jade.tablaMatShape(borderColor: jade.border, borderWidth: 1.5),
        isA<BeveledRectangleBorder>(),
      );
      expect(jade.navIndicatorShape, isA<BeveledRectangleBorder>());
      expect(jade.icons.play, equals(Icons.play_arrow_sharp));
      expect(jade.icons.griton, equals(Icons.campaign_sharp));
      expect(jade.icons.decks, equals(Icons.style_sharp));
    });

    test('Noche de Fiesta uses hanging PapelPicadoBorder flags, 6-color fiesta palette, Fredoka font, and rounded icons', () {
      final fiesta = AppTheme.colorsFor(AppAppearanceThemeId.nocheDeFiesta);
      expect(fiesta.displayFontFamily, equals('Fredoka'));
      expect(fiesta.shapeStyle, equals(ThemeShapeStyle.fiestaPill));
      expect(fiesta.craftAccent, equals(ThemeCraftAccent.fiestaGlowRibbon));
      expect(fiesta.craftLabel, equals('Papel Picado'));
      expect(fiesta.festivePalette.length, equals(6));
      expect(fiesta.buttonShape(), isA<PapelPicadoBorder>());
      expect(fiesta.pillShape(), isA<PapelPicadoBorder>());
      expect(fiesta.navIndicatorShape, isA<PapelPicadoBorder>());
      expect(fiesta.icons.play, equals(Icons.play_arrow_rounded));
      expect(fiesta.icons.griton, equals(Icons.campaign_rounded));
      expect(fiesta.icons.decks, equals(Icons.style_rounded));
    });

    test('Talavera Daylight uses glazed TalaveraTileBorder ceramic tiles and EB Garamond font', () {
      final talavera = AppTheme.colorsFor(AppAppearanceThemeId.talaveraDaylight);
      expect(talavera.displayFontFamily, equals('EBGaramond'));
      expect(talavera.shapeStyle, equals(ThemeShapeStyle.ceramicTile));
      expect(talavera.craftAccent, equals(ThemeCraftAccent.talaveraDoubleGlaze));
      expect(talavera.buttonShape(), isA<TalaveraTileBorder>());
      expect(talavera.cardShape(), isA<TalaveraTileBorder>());
      expect(talavera.pillShape(), isA<TalaveraTileBorder>());
      expect(talavera.dialogShape(), isA<TalaveraTileBorder>());
      expect(
        talavera.tablaMatShape(borderColor: talavera.border, borderWidth: 1.5),
        isA<TalaveraTileBorder>(),
      );
      expect(talavera.navIndicatorShape, isA<TalaveraTileBorder>());
      expect(talavera.icons.play, equals(Icons.play_arrow));
    });
  });
}

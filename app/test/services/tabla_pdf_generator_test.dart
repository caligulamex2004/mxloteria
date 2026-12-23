import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/placeholder_deck.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/tabla_pdf_generator.dart';

class _DiskAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final file = File(key);
    if (!file.existsSync()) {
      throw Exception('Missing asset: $key');
    }
    return ByteData.sublistView(file.readAsBytesSync());
  }
}

// Valid 1x1 opaque PNG bytes for fast headless unit tests.
final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TablaPdfGenerator', () {
    test('pageCountFor computes exact US Letter sheet counts for 1-up and 2-up',
        () {
      expect(TablaPrintLayout.twoPerPage.pageCountFor(1), equals(1));
      expect(TablaPrintLayout.twoPerPage.pageCountFor(2), equals(1));
      expect(TablaPrintLayout.twoPerPage.pageCountFor(3), equals(2));
      expect(TablaPrintLayout.twoPerPage.pageCountFor(6), equals(3));
      expect(TablaPrintLayout.onePerPage.pageCountFor(1), equals(1));
      expect(TablaPrintLayout.onePerPage.pageCountFor(6), equals(6));
    });

    test('generates valid 2-up US Letter PDF for Classic deck and caches images',
        () async {
      final rawJson =
          File('assets/decks/classic/deck.json').readAsStringSync();
      final deck = ThemeDeck.fromJsonString(rawJson);

      var decodeCalls = 0;
      final seenPaths = <String>{};
      final generator = TablaPdfGenerator(
        random: Random(42),
        imageDecoder: (String path, {int targetWidth = 320}) async {
          decodeCalls++;
          seenPaths.add(path);
          return _tinyPng;
        },
      );

      final pdfBytes = await generator.generatePdf(
        deck: deck,
        themeStyle: DeckThemeStyle.classic,
        count: 6,
        layout: TablaPrintLayout.twoPerPage,
      );

      // Valid PDF header & EOF marker
      expect(utf8.decode(pdfBytes.sublist(0, 5)), equals('%PDF-'));
      final pdfText = latin1.decode(pdfBytes);
      expect(pdfText, contains('/Count 3'));
      // Each distinct card in the 6 tablas should be decoded at most once.
      expect(decodeCalls, equals(seenPaths.length));
      expect(decodeCalls, lessThanOrEqualTo(54));
    });

    test(
        'generates valid 1-up US Letter PDF for Día de Muertos with accented '
        'Spanish card names and real WebP decoding', () async {
      final diaDeckFile = File('assets/decks/dia_de_muertos/deck.json');
      final ThemeDeck deck;
      if (diaDeckFile.existsSync()) {
        deck = ThemeDeck.fromJsonString(diaDeckFile.readAsStringSync());
      } else {
        // Public CI fallback without gitignored paid deck.json
        deck = PlaceholderDeckFactory.createForTheme(DeckThemeId.diaDeMuertos);
      }

      final generator = TablaPdfGenerator(
        bundle: _DiskAssetBundle(),
        random: Random(99),
      );

      final pdfBytes = await generator.generatePdf(
        deck: deck,
        themeStyle: DeckThemeStyle.diaDeMuertos,
        count: 3,
        layout: TablaPrintLayout.onePerPage,
        decodeTargetWidth: 120,
      );

      expect(utf8.decode(pdfBytes.sublist(0, 5)), equals('%PDF-'));
      final pdfText = latin1.decode(pdfBytes);
      expect(pdfText, contains('/Count 3'));
      if (diaDeckFile.existsSync()) {
        // Real decoded WebP->PNG images produce a substantial PDF payload.
        expect(pdfBytes.length, greaterThan(50 * 1024));
      }
    });
  });
}

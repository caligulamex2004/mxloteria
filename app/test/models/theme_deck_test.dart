import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/placeholder_deck.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/audio_service.dart';

void main() {
  group('LoteriaCard', () {
    const sampleJson = <String, dynamic>{
      'id': 1,
      'name': 'El Gallo',
      'dicho': 'El que le cantó a San Pedro no le volverá a cantar.',
      'imagePath': 'assets/decks/classic/01.webp',
      'audioNamePath': 'assets/audio/es_mx_names/01.m4a',
      'audioDichoPath': 'assets/audio/es_mx_dichos/01.m4a',
    };

    test('parses from JSON and serializes back identically', () {
      final card = LoteriaCard.fromJson(sampleJson);

      expect(card.id, equals(1));
      expect(card.name, equals('El Gallo'));
      expect(
        card.dicho,
        equals('El que le cantó a San Pedro no le volverá a cantar.'),
      );
      expect(card.imagePath, equals('assets/decks/classic/01.webp'));
      expect(card.audioNamePath, equals('assets/audio/es_mx_names/01.m4a'));
      expect(card.audioDichoPath, equals('assets/audio/es_mx_dichos/01.m4a'));
      expect(card.isPlaceholder, isFalse);
      expect(card.toJson(), equals(sampleJson));
    });

    test('resolves dual audio tracks according to AudioMode', () {
      final card = LoteriaCard.fromJson(sampleJson);

      expect(
        card.audioPathFor(AudioMode.nameOnly),
        equals('assets/audio/es_mx_names/01.m4a'),
      );
      expect(
        card.audioPathFor(AudioMode.dicho),
        equals('assets/audio/es_mx_dichos/01.m4a'),
      );
      expect(card.audioPathFor(AudioMode.mute), isNull);
    });

    test('throws FormatException on invalid card JSON', () {
      expect(
        () => LoteriaCard.fromJson(<String, dynamic>{...sampleJson, 'id': 0}),
        throwsFormatException,
      );
      expect(
        () => LoteriaCard.fromJson(<String, dynamic>{...sampleJson, 'name': ''}),
        throwsFormatException,
      );
      expect(
        () => LoteriaCard.fromJson(const <String, dynamic>{'id': 1}),
        throwsFormatException,
      );
    });
  });

  group('ThemeDeck', () {
    test('loads and validates the bundled classic assets/decks/classic/deck.json',
        () {
      final file = File('assets/decks/classic/deck.json');
      expect(file.existsSync(), isTrue);

      final deck = ThemeDeck.fromJsonString(file.readAsStringSync());

      expect(deck.deckId, equals('classic'));
      expect(deck.name, equals('Clásica'));
      expect(deck.locale, equals('es-MX'));
      expect(deck.version, equals(1));
      expect(deck.cards, hasLength(ThemeDeck.standardCardCount));

      final first = deck.cardById(1);
      final last = deck.cardById(54);
      expect(first?.name, equals('El Gallo'));
      expect(last?.name, equals('La Rana'));
      expect(first?.audioNamePath, isNot(equals(first?.audioDichoPath)));

      // Smoke-verify that all 54 illustrated WebP files exist and have RIFF/WEBP headers.
      for (final card in deck.cards) {
        final imageFile = File(card.imagePath);
        expect(
          imageFile.existsSync(),
          isTrue,
          reason: 'Missing classic deck artwork: ${card.imagePath}',
        );
        final raf = imageFile.openSync();
        late final List<int> header;
        try {
          header = raf.readSync(12);
        } finally {
          raf.closeSync();
        }
        expect(
          String.fromCharCodes(header.sublist(0, 4)),
          equals('RIFF'),
          reason: '${card.imagePath} must be a valid RIFF/WebP container',
        );
        expect(
          String.fromCharCodes(header.sublist(8, 12)),
          equals('WEBP'),
          reason: '${card.imagePath} must have WEBP magic bytes',
        );
      }

      // Verify all 108 card audio clips + 3 Gritón callouts exist and are valid MP4/M4A containers.
      final allAudioPaths = <String>[
        for (final card in deck.cards) ...<String>[
          card.audioNamePath,
          card.audioDichoPath,
        ],
        for (final callout in GritonCallout.values) callout.assetPath,
      ];
      expect(allAudioPaths, hasLength(111));
      for (final audioPath in allAudioPaths) {
        final audioFile = File(audioPath);
        expect(
          audioFile.existsSync(),
          isTrue,
          reason: 'Missing Gritón audio asset: $audioPath',
        );
        expect(
          audioFile.lengthSync(),
          greaterThan(1000),
          reason: 'Audio asset looks empty or truncated: $audioPath',
        );
        final raf = audioFile.openSync();
        late final List<int> header;
        try {
          header = raf.readSync(12);
        } finally {
          raf.closeSync();
        }
        expect(
          String.fromCharCodes(header.sublist(4, 8)),
          equals('ftyp'),
          reason: '$audioPath must be a valid ISO BMFF / M4A container',
        );
      }
    });

    test('round-trips through JSON with placeholder deck', () {
      final deck = PlaceholderDeckFactory.create(deckId: 'dia_de_muertos');
      final reparsed = ThemeDeck.fromJson(deck.toJson());

      expect(reparsed.deckId, equals('dia_de_muertos'));
      expect(reparsed.cards, hasLength(54));
      expect(reparsed.cards.first.imagePath,
          equals('assets/decks/dia_de_muertos/01.webp'));
    });

    test('rejects non-54 card decks when validateStandardDeck is true', () {
      final shortDeck = PlaceholderDeckFactory.create(cardCount: 16);
      expect(
        () => ThemeDeck.fromJson(shortDeck.toJson()),
        throwsFormatException,
      );
      expect(
        () => ThemeDeck.fromJson(
          shortDeck.toJson(),
          validateStandardDeck: false,
        ),
        returnsNormally,
      );
    });

    test('rejects duplicate card IDs', () {
      final deck = PlaceholderDeckFactory.create();
      final json = deck.toJson();
      final cards = List<Map<String, dynamic>>.from(
        (json['cards'] as List<dynamic>).cast<Map<String, dynamic>>(),
      );
      cards[1] = <String, dynamic>{...cards[1], 'id': 1};
      json['cards'] = cards;

      expect(() => ThemeDeck.fromJson(json), throwsFormatException);
    });

    test('creates themed placeholder decks for all built-in themes', () {
      for (final theme in DeckThemeId.values) {
        final deck = PlaceholderDeckFactory.createForTheme(theme);
        expect(deck.deckId, equals(theme.id));
        expect(deck.cards, hasLength(54));
        expect(deck.cards.every((c) => c.isPlaceholder), isTrue);
        expect(theme.manifestAssetPath, equals('assets/decks/${theme.id}/deck.json'));
      }
    });
  });

  group('GameSettings', () {
    test('serializes and deserializes cleanly', () {
      const settings = GameSettings(
        activeDeckId: 'lucha_libre',
        audioMode: AudioMode.nameOnly,
        drawInterval: Duration(milliseconds: 2500),
        enabledWinPatterns: <WinPattern>{
          WinPattern.anyLine,
          WinPattern.fourCorners,
        },
        autoDraw: true,
        strictValidation: false,
        rapidFire: true,
      );

      final roundTripped = GameSettings.fromJson(settings.toJson());
      expect(roundTripped, equals(settings));
      expect(roundTripped.rapidFire, isTrue);
    });
  });

  group('DeckThemeStyle', () {
    test('maps every deck ID to its palette and synced token kind', () {
      expect(
        DeckThemeStyle.fromDeckId('classic').tokenKind,
        equals(DeckTokenKind.bean),
      );
      expect(
        DeckThemeStyle.fromDeckId('dia_de_muertos').tokenKind,
        equals(DeckTokenKind.marigold),
      );
      expect(
        DeckThemeStyle.fromDeckId('lucha_libre').tokenKind,
        equals(DeckTokenKind.mask),
      );
      expect(
        DeckThemeStyle.fromDeckId('lucha_libre').frameStyle,
        equals(CardFrameStyle.luchaRing),
      );
      expect(
        DeckThemeStyle.fromDeckId('classic').frameStyle,
        equals(CardFrameStyle.classicDouble),
      );

      final retro = DeckThemeStyle.fromDeckId('retro_8bit');
      expect(retro, equals(DeckThemeStyle.retro8Bit));
      expect(retro.tokenKind, equals(DeckTokenKind.coin));
      expect(retro.tokenKind.wireId, equals('coin'));
      expect(retro.fontFamily, equals('monospace'));

      final maya = DeckThemeStyle.fromDeckId('maya_aztec');
      expect(maya, equals(DeckThemeStyle.mayaAztec));
      expect(maya.tokenKind, equals(DeckTokenKind.jadeSun));
      expect(maya.frameStyle, equals(CardFrameStyle.mesoamericanGreca));

      final landmarks = DeckThemeStyle.fromDeckId('landmarks');
      expect(landmarks, equals(DeckThemeStyle.landmarks));
      expect(landmarks.tokenKind, equals(DeckTokenKind.compassStamp));
      expect(landmarks.tokenKind.wireId, equals('compass_stamp'));
      expect(landmarks.frameStyle, equals(CardFrameStyle.vintagePostcard));
      expect(landmarks.frameStyle.wireId, equals('vintage_postcard'));

      final food = DeckThemeStyle.fromDeckId('regional_food');
      expect(food, equals(DeckThemeStyle.regionalFood));
      expect(food.tokenKind, equals(DeckTokenKind.chilePepper));
      expect(food.tokenKind.wireId, equals('chile_pepper'));
      expect(food.frameStyle, equals(CardFrameStyle.talaveraKitchen));
      expect(food.frameStyle.wireId, equals('talavera_kitchen'));

      // Unknown deck IDs fall back safely to classic.
      expect(
        DeckThemeStyle.fromDeckId('unknown_deck'),
        equals(DeckThemeStyle.classic),
      );
    });
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/core/core.dart';
import 'package:mxloteria/models/models.dart';
import 'package:mxloteria/services/audio_service.dart';
import 'package:mxloteria/services/settings_storage.dart';
import 'package:mxloteria/services/tv_cast_server.dart';
import 'package:mxloteria/services/wakelock_service.dart';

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

void main() {
  group('LocalTvCastServer', () {
    late LocalTvCastServer server;

    setUp(() {
      server = LocalTvCastServer(
        bundle: _DiskAssetBundle(),
        preferredPort: 0,
      );
    });

    tearDown(() async {
      await server.dispose();
    });

    test('serves receiver HTML/JS/CSS, card WebP artwork, and blocks traversal',
        () async {
      await server.start(
        initialSnapshot: TvCastProtocol.resetMessage(deckName: 'Clásica'),
      );
      expect(server.status.value.isRunning, isTrue);
      final port = server.port!;
      final client = HttpClient();
      addTearDown(client.close);

      // Root HTML
      final htmlReq = await client.get('127.0.0.1', port, '/');
      final htmlRes = await htmlReq.close();
      final htmlBody = await htmlRes.transform(utf8.decoder).join();
      expect(htmlRes.statusCode, equals(HttpStatus.ok));
      expect(htmlRes.headers.contentType?.mimeType, equals('text/html'));
      expect(htmlBody, contains('Lotería Mexicana'));

      // Receiver JS
      final jsReq = await client.get('127.0.0.1', port, '/receiver.js');
      final jsRes = await jsReq.close();
      await jsRes.drain<void>();
      expect(jsRes.statusCode, equals(HttpStatus.ok));

      // Real Classic El Gallo WebP artwork
      final imgReq = await client.get(
        '127.0.0.1',
        port,
        '/assets/decks/classic/01.webp',
      );
      final imgRes = await imgReq.close();
      final imgBytes = await imgRes.fold<List<int>>(
        <int>[],
        (List<int> acc, List<int> chunk) => acc..addAll(chunk),
      );
      expect(imgRes.statusCode, equals(HttpStatus.ok));
      expect(imgRes.headers.contentType?.mimeType, equals('image/webp'));
      expect(imgBytes.length, greaterThan(1000));

      // Real Gritón .m4a audio with HTTP Range request (Safari/Chrome compatibility)
      final audioReq = await client.get(
        '127.0.0.1',
        port,
        '/assets/audio/es_mx_callouts/corre_y_se_va.m4a',
      );
      audioReq.headers.set(HttpHeaders.rangeHeader, 'bytes=0-15');
      final audioRes = await audioReq.close();
      final audioBytes = await audioRes.fold<List<int>>(
        <int>[],
        (List<int> acc, List<int> chunk) => acc..addAll(chunk),
      );
      expect(audioRes.statusCode, equals(HttpStatus.partialContent));
      expect(audioRes.headers.contentType?.mimeType, equals('audio/mp4'));
      expect(audioBytes.length, equals(16));

      // Disallowed path outside decks/branding/audio returns 404
      final badReq = await client.get('127.0.0.1', port, '/assets/pubspec.yaml');
      final badRes = await badReq.close();
      await badRes.drain<void>();
      expect(badRes.statusCode, equals(HttpStatus.notFound));
    });

    test('streams initial snapshot, card_drawn, and winner frames over /ws',
        () async {
      await server.start(
        initialSnapshot: TvCastProtocol.resetMessage(deckName: 'Clásica'),
      );
      final port = server.port!;
      final socket = await WebSocket.connect('ws://127.0.0.1:$port/ws');
      final received = <Map<String, dynamic>>[];
      final completer = Completer<void>();

      socket.listen((dynamic raw) {
        final decoded = jsonDecode(raw as String) as Map<String, dynamic>;
        received.add(decoded);
        if (received.length >= 4 && !completer.isCompleted) {
          completer.complete();
        }
      });

      // Allow initial handshake + client registration to settle.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(server.status.value.connectedClients, equals(1));
      expect(server.status.value.tvAudioReady, isFalse);

      // Browser unlocks TV sound -> server marks tvAudioReady = true.
      socket.add(jsonEncode(<String, Object?>{
        'type': 'tv_audio_state',
        'enabled': true,
      }));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(server.status.value.tvAudioReady, isTrue);

      const gallo = LoteriaCard(
        id: 1,
        name: 'El Gallo',
        dicho: 'El que le cantó a San Pedro no le volverá a cantar.',
        imagePath: 'assets/decks/classic/01.webp',
        audioNamePath: 'assets/audio/es_mx_names/01.m4a',
        audioDichoPath: 'assets/audio/es_mx_dichos/01.m4a',
      );

      final seq = server.broadcastCardDrawn(
        card: gallo,
        deckName: 'Clásica',
        remainingCount: 53,
        history: const <LoteriaCard>[gallo],
        audioUrls: const <String>['/assets/audio/es_mx_dichos/01.m4a'],
      );
      expect(seq, isNotNull);

      final audioWait = server.waitForAudioEnded(
        seq!,
        timeout: const Duration(seconds: 2),
      );
      // Browser reports audio finished -> waitForAudioEnded resolves immediately.
      socket.add(jsonEncode(<String, Object?>{
        'type': 'audio_ended',
        'seq': seq,
      }));
      await audioWait;

      server.broadcastWinner(
        winnerLabel: 'Verified: Any Line',
        audioUrls: const <String>[
          '/assets/audio/es_mx_callouts/buenas.m4a',
          '/assets/audio/es_mx_callouts/loteria.m4a',
        ],
      );

      await completer.future.timeout(const Duration(seconds: 3));

      expect(received[0]['type'], equals('reset'));
      expect(received[1]['type'], equals('room_info'));
      expect(received[1]['roomCode'], isA<String>());
      expect(received[2]['type'], equals('card_drawn'));
      expect(
        (received[2]['card'] as Map<String, dynamic>)['imageUrl'],
        equals('/assets/decks/classic/01.webp'),
      );
      final historyList = received[2]['history'] as List<dynamic>;
      expect(
        (historyList.first as Map<String, dynamic>)['imageUrl'],
        equals('/assets/decks/classic/01.webp'),
      );
      expect(received[3]['type'], equals('winner'));
      expect(received[3]['winnerLabel'], equals('Verified: Any Line'));

      await socket.close();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(server.status.value.connectedClients, equals(0));
      expect(server.status.value.tvAudioReady, isFalse);
    });

    test('serves offline /qr.svg and Party Play /play web app assets',
        () async {
      final partyServer = LocalTvCastServer(
        bundle: _DiskAssetBundle(),
        preferredPort: 0,
        fixedRoomCode: '4K9M',
      );
      addTearDown(partyServer.dispose);

      await partyServer.start(
        initialSnapshot: TvCastProtocol.resetMessage(deckName: 'Clásica'),
      );
      expect(partyServer.status.value.roomCode, equals('4K9M'));
      expect(partyServer.status.value.partyJoinUrl, endsWith('/play?r=4K9M'));

      final port = partyServer.port!;
      final client = HttpClient();
      addTearDown(client.close);

      // Offline SVG QR code
      final qrReq = await client.get('127.0.0.1', port, '/qr.svg');
      final qrRes = await qrReq.close();
      final qrBody = await qrRes.transform(utf8.decoder).join();
      expect(qrRes.statusCode, equals(HttpStatus.ok));
      expect(qrRes.headers.contentType?.mimeType, equals('image/svg+xml'));
      expect(qrBody, contains('<svg'));
      expect(qrBody, contains('<path d="M'));

      // Guest Party Tabla HTML / CSS / JS
      for (final (path, mime) in <(String, String)>[
        ('/play', 'text/html'),
        ('/play.css', 'text/css'),
        ('/play.js', 'application/javascript'),
      ]) {
        final req = await client.get('127.0.0.1', port, path);
        final res = await req.close();
        final body = await res.transform(utf8.decoder).join();
        expect(res.statusCode, equals(HttpStatus.ok), reason: path);
        expect(res.headers.contentType?.mimeType, equals(mime), reason: path);
        expect(body.isNotEmpty, isTrue, reason: path);
      }
    });

    test(
        'Party Play validates room code, deals unique Tablas, rejects false '
        'claims privately, and broadcasts verified ¡Lotería! wins', () async {
      final partyServer = LocalTvCastServer(
        bundle: _DiskAssetBundle(),
        preferredPort: 0,
        fixedRoomCode: 'MX26',
      );
      final controller = GameController(
        settingsStorage: InMemorySettingsStorage(),
        audioService: NoopAudioService(),
        wakelockService: const NoopWakelockService(),
        tvCastService: partyServer,
        randomSeed: 77,
      );
      addTearDown(() async {
        controller.dispose();
        await partyServer.dispose();
      });

      await controller.startTvCast();
      final port = partyServer.port!;

      // 1. Wrong room code is rejected cleanly.
      final badSocket = await WebSocket.connect(
        'ws://127.0.0.1:$port/ws?role=player&r=NOPE',
      );
      final badFrames = <Map<String, dynamic>>[];
      final badClosed = Completer<void>();
      badSocket.listen(
        (dynamic raw) {
          badFrames.add(jsonDecode(raw as String) as Map<String, dynamic>);
        },
        onDone: () {
          if (!badClosed.isCompleted) {
            badClosed.complete();
          }
        },
      );
      await badClosed.future.timeout(const Duration(seconds: 2));
      expect(badFrames.any((m) => m['type'] == 'room_error'), isTrue);

      // 2. Connect a TV display + two guest players with valid room code.
      final tvSocket = await WebSocket.connect('ws://127.0.0.1:$port/ws');
      final tvFrames = <Map<String, dynamic>>[];
      tvSocket.listen((dynamic raw) {
        tvFrames.add(jsonDecode(raw as String) as Map<String, dynamic>);
      });

      final rosaSocket = await WebSocket.connect(
        'ws://127.0.0.1:$port/ws?role=player&r=MX26',
      );
      final rosaFrames = <Map<String, dynamic>>[];
      rosaSocket.listen((dynamic raw) {
        rosaFrames.add(jsonDecode(raw as String) as Map<String, dynamic>);
      });

      final carlosSocket = await WebSocket.connect(
        'ws://127.0.0.1:$port/ws?role=player&r=MX26',
      );
      final carlosFrames = <Map<String, dynamic>>[];
      carlosSocket.listen((dynamic raw) {
        carlosFrames.add(jsonDecode(raw as String) as Map<String, dynamic>);
      });

      addTearDown(() async {
        await tvSocket.close();
        await rosaSocket.close();
        await carlosSocket.close();
      });

      rosaSocket.add(jsonEncode(<String, Object?>{
        'type': 'player_join',
        'playerId': 'guest-rosa',
        'name': 'Abuela Rosa',
        'roomCode': 'MX26',
      }));
      carlosSocket.add(jsonEncode(<String, Object?>{
        'type': 'player_join',
        'playerId': 'guest-carlos',
        'name': 'Carlos',
        'roomCode': 'MX26',
      }));

      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(partyServer.status.value.connectedPlayerCount, equals(2));
      expect(partyServer.status.value.hostIsPlaying, isTrue);
      expect(partyServer.status.value.totalPlayerCount, equals(3));
      expect(partyServer.status.value.tvClientCount, equals(1));
      expect(
        partyServer.status.value.connectedPlayers.map((p) => p.name).toList(),
        equals(<String>['Abuela Rosa', 'Carlos']),
      );

      // Toggling Host is Playing off updates player count (3 -> 2) live.
      controller.setHostIsPlaying(false);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(partyServer.status.value.totalPlayerCount, equals(2));
      final hostOffUpdate = tvFrames.lastWhere(
        (m) => m['type'] == 'players_updated',
      );
      expect(hostOffUpdate['hostPlaying'], isFalse);
      expect(hostOffUpdate['playerCount'], equals(2));
      controller.setHostIsPlaying(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(partyServer.status.value.totalPlayerCount, equals(3));

      final rosaState =
          rosaFrames.firstWhere((m) => m['type'] == 'player_state');
      expect(rosaState['history'], isA<List<dynamic>>());
      expect(
        (rosaState['themeStyle'] as Map<String, dynamic>)['tokenKind'],
        equals('bean'),
      );
      final carlosState =
          carlosFrames.firstWhere((m) => m['type'] == 'player_state');
      final rosaIds = (rosaState['tabla'] as List<dynamic>)
          .map((dynamic c) => (c as Map<String, dynamic>)['id'] as int)
          .toList();
      final carlosIds = (carlosState['tabla'] as List<dynamic>)
          .map((dynamic c) => (c as Map<String, dynamic>)['id'] as int)
          .toList();
      expect(rosaIds.length, equals(16));
      expect(carlosIds.length, equals(16));
      expect(rosaIds.toSet(), isNot(equals(carlosIds.toSet())));
      expect(rosaState['canShuffle'], isTrue);

      // 3. False claim by Rosa stays private (Carlos & TV receive no winner).
      final topRowIds = rosaIds.sublist(0, 4);
      rosaSocket.add(jsonEncode(<String, Object?>{
        'type': 'player_claim_loteria',
        'markedCardIds': topRowIds,
      }));
      await Future<void>.delayed(const Duration(milliseconds: 80));

      final rejection =
          rosaFrames.firstWhere((m) => m['type'] == 'claim_rejected');
      expect(
        (rejection['invalidCardIds'] as List<dynamic>).length,
        equals(4),
      );
      expect(controller.activePartyWinner.value, isNull);
      expect(tvFrames.where((m) => m['type'] == 'winner'), isEmpty);

      // 4. Draw cards until all 4 of Rosa's top-row cards have been called.
      final needed = topRowIds.toSet();
      while (!needed.every(controller.drawnCardIds.contains) &&
          controller.hasNextCard) {
        controller.drawNext();
      }
      expect(needed.every(controller.drawnCardIds.contains), isTrue);

      // 5. Valid claim by Rosa triggers winner broadcast to TV, guests, & host.
      rosaSocket.add(jsonEncode(<String, Object?>{
        'type': 'player_claim_loteria',
        'markedCardIds': topRowIds,
      }));
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final winnerEvent = controller.activePartyWinner.value;
      expect(winnerEvent, isNotNull);
      expect(winnerEvent!.winnerName, equals('Abuela Rosa'));
      expect(winnerEvent.winningCardIds, equals(topRowIds));

      final tvWin = tvFrames.firstWhere((m) => m['type'] == 'winner');
      expect(tvWin['winnerName'], equals('Abuela Rosa'));
      final winCards = tvWin['winningCards'] as List<dynamic>;
      expect(winCards.length, equals(4));
      expect(
        (winCards.first as Map<String, dynamic>)['imageUrl'],
        startsWith('/assets/decks/'),
      );
      expect(carlosFrames.any((m) => m['type'] == 'winner'), isTrue);

      // 6. Toggling win patterns broadcasts patterns_updated to Big Screen.
      final resetFrame = tvFrames.firstWhere((m) => m['type'] == 'reset');
      expect(resetFrame['deckKey'], equals('classic'));
      expect(resetFrame['themeStyle'], isA<Map<String, dynamic>>());
      expect(resetFrame['enabledPatterns'], isA<List<dynamic>>());

      controller.toggleWinPattern(WinPattern.centerSquare);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final patUpdate =
          tvFrames.firstWhere((m) => m['type'] == 'patterns_updated');
      expect(
        patUpdate['enabledPatterns'],
        contains(WinPattern.centerSquare.label),
      );
    });
  });
}

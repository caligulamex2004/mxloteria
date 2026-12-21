import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mxloteria/models/loteria_card.dart';
import 'package:mxloteria/services/tv_cast_server.dart';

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
        if (received.length >= 3 && !completer.isCompleted) {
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
      expect(received[1]['type'], equals('card_drawn'));
      expect(
        (received[1]['card'] as Map<String, dynamic>)['imageUrl'],
        equals('/assets/decks/classic/01.webp'),
      );
      final historyList = received[1]['history'] as List<dynamic>;
      expect(
        (historyList.first as Map<String, dynamic>)['imageUrl'],
        equals('/assets/decks/classic/01.webp'),
      );
      expect(received[2]['type'], equals('winner'));
      expect(received[2]['winnerLabel'], equals('Verified: Any Line'));

      await socket.close();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(server.status.value.connectedClients, equals(0));
      expect(server.status.value.tvAudioReady, isFalse);
    });
  });
}

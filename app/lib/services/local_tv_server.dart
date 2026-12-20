import '../models/loteria_card.dart';

/// Contract for a local Shelf HTTP/WebSocket fallback server that serves
/// `tv_receiver/` to Smart TVs and browsers on the local Wi-Fi network.
abstract interface class LocalTvServer {
  /// Whether the local HTTP/WebSocket server is listening.
  bool get isRunning;

  /// Local URL (e.g., `http://192.168.1.42:8080`) when running, else `null`.
  Uri? get serverUri;

  /// Starts the HTTP static host and WebSocket event endpoint on [port].
  Future<Uri> start({int port = 8080});

  /// Pushes a card-drawn event payload to all connected TV WebSocket clients.
  Future<void> broadcastCardDrawn({
    required LoteriaCard card,
    required List<LoteriaCard> history,
    required String deckId,
    required int remainingCount,
  });

  /// Pushes a round-reset event to all connected TV WebSocket clients.
  Future<void> broadcastReset({required String deckId});

  /// Stops the HTTP/WebSocket server and closes active connections.
  Future<void> stop();
}

/// Placeholder stub for local TV server integration.
class StubLocalTvServer implements LocalTvServer {
  @override
  bool get isRunning => false;

  @override
  Uri? get serverUri => null;

  @override
  Future<Uri> start({int port = 8080}) async {
    throw UnimplementedError('LocalTvServer Shelf implementation pending.');
  }

  @override
  Future<void> broadcastCardDrawn({
    required LoteriaCard card,
    required List<LoteriaCard> history,
    required String deckId,
    required int remainingCount,
  }) async {}

  @override
  Future<void> broadcastReset({required String deckId}) async {}

  @override
  Future<void> stop() async {}
}

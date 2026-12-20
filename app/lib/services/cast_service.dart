import '../models/loteria_card.dart';

/// Bridge interface for casting the active Lotería game to Chromecast devices
/// running `tv_receiver/index.html`.
abstract interface class CastService {
  /// Custom Google Cast namespace shared with `tv_receiver/receiver.js`.
  static const String namespace = 'urn:x-cast:com.bearmoose.mxloteria';

  /// Whether a receiver session is currently connected.
  bool get isConnected;

  /// Broadcasts the newly drawn [card] and recent [history] to the TV receiver.
  Future<void> sendCardDrawn({
    required LoteriaCard card,
    required List<LoteriaCard> history,
    required String deckId,
    required int remainingCount,
  });

  /// Notifies the TV receiver that a new round has started.
  Future<void> sendReset({required String deckId});

  /// Notifies the TV receiver that a player called "¡Lotería!".
  Future<void> sendWinner({required String winnerLabel});

  Future<void> dispose();
}

/// Placeholder no-op implementation used prior to Google Cast SDK integration.
class NoopCastService implements CastService {
  @override
  bool get isConnected => false;

  @override
  Future<void> sendCardDrawn({
    required LoteriaCard card,
    required List<LoteriaCard> history,
    required String deckId,
    required int remainingCount,
  }) async {}

  @override
  Future<void> sendReset({required String deckId}) async {}

  @override
  Future<void> sendWinner({required String winnerLabel}) async {}

  @override
  Future<void> dispose() async {}
}

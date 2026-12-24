import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/loteria_card.dart';
import 'qr_svg_builder.dart';

/// Public summary of a guest player connected to a local Party Play room.
@immutable
class PartyPlayerSummary {
  const PartyPlayerSummary({
    required this.playerId,
    required this.name,
    this.isConnected = true,
  });

  final String playerId;
  final String name;
  final bool isConnected;

  Map<String, Object?> toJson() => <String, Object?>{
        'playerId': playerId,
        'name': name,
        'isConnected': isConnected,
      };

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PartyPlayerSummary &&
            other.playerId == playerId &&
            other.name == name &&
            other.isConnected == isConnected);
  }

  @override
  int get hashCode => Object.hash(playerId, name, isConnected);
}

/// Winner celebration payload emitted when a Party Play guest wins ¡Lotería!.
@immutable
class PartyWinnerEvent {
  const PartyWinnerEvent({
    required this.playerId,
    required this.winnerName,
    required this.patternLabels,
    required this.winningCardNames,
    required this.winningCardIds,
  });

  final String playerId;
  final String winnerName;
  final List<String> patternLabels;
  final List<String> winningCardNames;
  final List<int> winningCardIds;

  String get summaryLabel {
    final patternText = patternLabels.join(', ');
    return '$winnerName won with $patternText!';
  }
}

/// Delegate owned by `GameController` so `LocalTvCastServer` remains decoupled
/// from game rules while validating guest Tablas and ¡Lotería! claims on host.
abstract interface class PartyRoomDelegate {
  /// Registers or restores a guest player and returns their full `player_state`
  /// payload.
  Map<String, Object?> handlePlayerJoin({
    required String playerId,
    required String name,
  });

  /// Persists a guest's tapped marks so browser reloads restore seamlessly.
  void handlePlayerMark({
    required String playerId,
    required List<int> markedCardIds,
  });

  /// Deals a fresh unique 4×4 Tabla for [playerId] before card #1 is drawn.
  /// Returns the updated `player_state` payload, or `null` if shuffling is
  /// currently locked (round already in progress).
  Map<String, Object?>? handlePlayerShuffleTabla({
    required String playerId,
  });

  /// Strictly validates a guest's ¡Lotería! claim against the host's called
  /// cards and active win patterns.
  ///
  /// Returns a private `claim_rejected` payload if not yet valid, or `null`
  /// when valid (in which case the host has already paused auto-play and
  /// broadcast the celebration).
  Map<String, Object?>? handlePlayerClaimLoteria({
    required String playerId,
    required List<int> markedCardIds,
  });

  /// Builds the latest `player_state` payload for [playerId], or `null` if
  /// unknown.
  Map<String, Object?>? buildPlayerState(String playerId);

  /// Marks [playerId] as disconnected while retaining their Tabla for rejoin.
  void handlePlayerDisconnect(String playerId);

  /// Active connected guest players in join order.
  List<PartyPlayerSummary> getConnectedPartyPlayers();

  /// Whether the host phone is playing a Tabla in addition to calling cards.
  bool get isHostPlaying;
}

/// Immutable live status for the unified local Wi-Fi Cast & Party Play server.
@immutable
class TvCastStatus {
  const TvCastStatus({
    this.isRunning = false,
    this.primaryUrl,
    this.localhostUrl,
    this.roomCode,
    this.partyJoinUrl,
    this.isLoopbackOnly = false,
    this.connectedClients = 0,
    this.tvClientCount = 0,
    this.connectedPlayers = const <PartyPlayerSummary>[],
    this.hostIsPlaying = true,
    this.tvAudioReady = false,
    this.errorMessage,
  });

  final bool isRunning;
  final String? primaryUrl;
  final String? localhostUrl;
  final String? roomCode;
  final String? partyJoinUrl;
  final bool isLoopbackOnly;
  final int connectedClients;
  final int tvClientCount;
  final List<PartyPlayerSummary> connectedPlayers;
  final bool hostIsPlaying;

  /// `true` once at least one connected TV browser has unlocked audio playback
  /// (after a one-tap user gesture in the browser).
  final bool tvAudioReady;
  final String? errorMessage;

  int get connectedPlayerCount => connectedPlayers.length;

  int get totalPlayerCount =>
      connectedPlayers.length + (hostIsPlaying ? 1 : 0);

  TvCastStatus copyWith({
    bool? isRunning,
    String? primaryUrl,
    bool clearPrimaryUrl = false,
    String? localhostUrl,
    bool clearLocalhostUrl = false,
    String? roomCode,
    bool clearRoomCode = false,
    String? partyJoinUrl,
    bool clearPartyJoinUrl = false,
    bool? isLoopbackOnly,
    int? connectedClients,
    int? tvClientCount,
    List<PartyPlayerSummary>? connectedPlayers,
    bool? hostIsPlaying,
    bool? tvAudioReady,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TvCastStatus(
      isRunning: isRunning ?? this.isRunning,
      primaryUrl: clearPrimaryUrl ? null : (primaryUrl ?? this.primaryUrl),
      localhostUrl:
          clearLocalhostUrl ? null : (localhostUrl ?? this.localhostUrl),
      roomCode: clearRoomCode ? null : (roomCode ?? this.roomCode),
      partyJoinUrl:
          clearPartyJoinUrl ? null : (partyJoinUrl ?? this.partyJoinUrl),
      isLoopbackOnly: isLoopbackOnly ?? this.isLoopbackOnly,
      connectedClients: connectedClients ?? this.connectedClients,
      tvClientCount: tvClientCount ?? this.tvClientCount,
      connectedPlayers: connectedPlayers ?? this.connectedPlayers,
      hostIsPlaying: hostIsPlaying ?? this.hostIsPlaying,
      tvAudioReady: tvAudioReady ?? this.tvAudioReady,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Contract for broadcasting live Gritón visuals, synchronized TV audio, and
/// interactive Party Play browser Tablas over local Wi-Fi.
abstract interface class TvCastService {
  ValueListenable<TvCastStatus> get status;

  void attachPartyDelegate(PartyRoomDelegate? delegate);

  Future<void> start({required Map<String, Object?> initialSnapshot});

  Future<void> stop();

  /// Broadcasts a newly drawn card. When [audioUrls] is non-empty, returns an
  /// audio sequence ID that can be awaited with [waitForAudioEnded].
  ///
  /// [guestAudioUrls] optionally provides clip URLs for guest phones that have
  /// explicitly opted into sound without affecting TV audio sequencing.
  int? broadcastCardDrawn({
    required LoteriaCard card,
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    required int remainingCount,
    required List<LoteriaCard> history,
    bool rapidFire = false,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  });

  /// Broadcasts a standalone callout (such as "¡Corre y se va corriendo!").
  int? broadcastCallout({
    required String text,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  });

  /// Broadcasts a standalone audio replay clip without changing the displayed
  /// card.
  int? broadcastAudioClip({required List<String> audioUrls});

  /// Stops any currently playing audio on connected TV browsers and releases
  /// any pending [waitForAudioEnded] waiter.
  void broadcastAudioStop();

  void broadcastReset({
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    bool rapidFire = false,
  });

  void broadcastWinPatterns({required List<String> enabledPatterns});

  void broadcastRapidFire({required bool rapidFire});

  void broadcastWinner({
    required String winnerLabel,
    String? winnerName,
    List<String> patternLabels = const <String>[],
    List<String> winningCardNames = const <String>[],
    List<LoteriaCard> winningCards = const <LoteriaCard>[],
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  });

  /// Pushes fresh `player_state` frames to every connected guest phone (e.g.
  /// after switching decks, starting a new round, or changing win patterns).
  void syncAllPlayers();

  /// Broadcasts the current player roster & host-playing tally to connected
  /// displays and guest phones.
  void broadcastPlayersUpdated();

  /// Waits until a connected TV browser reports `audio_ended` for [seq], or
  /// completes early if audio is stopped, superseded, disconnected, or times
  /// out.
  Future<void> waitForAudioEnded(
    int seq, {
    Duration timeout = const Duration(seconds: 15),
  });

  Future<void> dispose();
}

/// Builds JSON wire messages matching `tv_receiver/receiver.js` and
/// `tv_receiver/play.js`.
class TvCastProtocol {
  const TvCastProtocol._();

  static Map<String, Object?> cardDrawnMessage({
    required LoteriaCard card,
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    required int remainingCount,
    required List<LoteriaCard> history,
    bool rapidFire = false,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
    int? audioSeq,
  }) {
    return <String, Object?>{
      'type': 'card_drawn',
      'deckId': deckName,
      'deckKey': ?deckKey,
      'themeStyle': ?themeStyle,
      if (enabledPatterns.isNotEmpty) 'enabledPatterns': enabledPatterns,
      'remainingCount': remainingCount,
      'rapidFire': rapidFire,
      'card': <String, Object?>{
        'id': card.id,
        'name': card.name,
        'dicho': card.dicho,
        'imageUrl': '/${card.imagePath}',
      },
      'history': rapidFire
          ? const <Map<String, Object?>>[]
          : history
              .map(
                (LoteriaCard item) => <String, Object?>{
                  'id': item.id,
                  'name': item.name,
                  'imageUrl': '/${item.imagePath}',
                },
              )
              .toList(growable: false),
      if (audioUrls.isNotEmpty) 'audioUrls': audioUrls,
      if (guestAudioUrls.isNotEmpty) 'guestAudioUrls': guestAudioUrls,
      'audioSeq': ?audioSeq,
    };
  }

  static Map<String, Object?> calloutMessage({
    required String text,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
    int? audioSeq,
  }) {
    return <String, Object?>{
      'type': 'callout',
      'text': text,
      if (audioUrls.isNotEmpty) 'audioUrls': audioUrls,
      if (guestAudioUrls.isNotEmpty) 'guestAudioUrls': guestAudioUrls,
      'audioSeq': ?audioSeq,
    };
  }

  static Map<String, Object?> playAudioMessage({
    required List<String> audioUrls,
    required int audioSeq,
  }) {
    return <String, Object?>{
      'type': 'play_audio',
      'audioUrls': audioUrls,
      'audioSeq': audioSeq,
    };
  }

  static Map<String, Object?> audioStopMessage() {
    return const <String, Object?>{
      'type': 'audio_stop',
    };
  }

  static Map<String, Object?> resetMessage({
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    bool rapidFire = false,
  }) {
    return <String, Object?>{
      'type': 'reset',
      'deckId': deckName,
      'deckKey': ?deckKey,
      'themeStyle': ?themeStyle,
      'rapidFire': rapidFire,
      if (enabledPatterns.isNotEmpty) 'enabledPatterns': enabledPatterns,
    };
  }

  static Map<String, Object?> patternsUpdatedMessage({
    required List<String> enabledPatterns,
  }) {
    return <String, Object?>{
      'type': 'patterns_updated',
      'enabledPatterns': enabledPatterns,
    };
  }

  static Map<String, Object?> rapidFireUpdatedMessage({
    required bool rapidFire,
  }) {
    return <String, Object?>{
      'type': 'rapid_fire_updated',
      'rapidFire': rapidFire,
    };
  }

  static Map<String, Object?> winnerMessage({
    required String winnerLabel,
    String? winnerName,
    List<String> patternLabels = const <String>[],
    List<String> winningCardNames = const <String>[],
    List<LoteriaCard> winningCards = const <LoteriaCard>[],
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
    int? audioSeq,
  }) {
    return <String, Object?>{
      'type': 'winner',
      'winnerLabel': winnerLabel,
      'winnerName': ?winnerName,
      if (patternLabels.isNotEmpty) 'patternLabels': patternLabels,
      if (winningCardNames.isNotEmpty) 'winningCardNames': winningCardNames,
      if (winningCards.isNotEmpty)
        'winningCards': winningCards
            .map(
              (LoteriaCard item) => <String, Object?>{
                'id': item.id,
                'name': item.name,
                'imageUrl': '/${item.imagePath}',
              },
            )
            .toList(growable: false),
      if (audioUrls.isNotEmpty) 'audioUrls': audioUrls,
      if (guestAudioUrls.isNotEmpty) 'guestAudioUrls': guestAudioUrls,
      'audioSeq': ?audioSeq,
    };
  }

  static Map<String, Object?> roomInfoMessage({
    required String roomCode,
    required String joinUrl,
    required List<PartyPlayerSummary> players,
    bool hostPlaying = true,
  }) {
    return <String, Object?>{
      'type': 'room_info',
      'roomCode': roomCode,
      'joinUrl': joinUrl,
      'qrUrl': '/qr.svg?r=$roomCode',
      'hostPlaying': hostPlaying,
      'guestCount': players.length,
      'playerCount': players.length + (hostPlaying ? 1 : 0),
      'players': players.map((p) => p.toJson()).toList(growable: false),
    };
  }

  static Map<String, Object?> playersUpdatedMessage({
    required List<PartyPlayerSummary> players,
    bool hostPlaying = true,
  }) {
    return <String, Object?>{
      'type': 'players_updated',
      'hostPlaying': hostPlaying,
      'guestCount': players.length,
      'playerCount': players.length + (hostPlaying ? 1 : 0),
      'players': players.map((p) => p.toJson()).toList(growable: false),
    };
  }

  static Map<String, Object?> claimRejectedMessage({
    required String message,
    required List<int> invalidCardIds,
    required List<String> enabledPatterns,
  }) {
    return <String, Object?>{
      'type': 'claim_rejected',
      'message': message,
      'invalidCardIds': invalidCardIds,
      'enabledPatterns': enabledPatterns,
    };
  }

  static Map<String, Object?> roomErrorMessage(String message) {
    return <String, Object?>{
      'type': 'room_error',
      'message': message,
    };
  }
}

/// Built-in local Wi-Fi HTTP + WebSocket server that serves the bundled
/// `assets/tv_receiver/` TV display and Party Play mobile Tabla app, streams
/// card `.webp` artwork + `.m4a` Gritón audio clips (with HTTP Range support),
/// serves `/qr.svg` offline, and synchronizes live draws, TV audio, and guest
/// Tabla claims over `/ws`.
class LocalTvCastServer implements TvCastService {
  LocalTvCastServer({
    AssetBundle? bundle,
    this.preferredPort = 8080,
    this.fixedRoomCode,
    Random? random,
  })  : _bundle = bundle ?? rootBundle,
        _random = random ?? Random.secure();

  static const String _roomAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final AssetBundle _bundle;
  final int preferredPort;
  final String? fixedRoomCode;
  final Random _random;

  final ValueNotifier<TvCastStatus> _status =
      ValueNotifier<TvCastStatus>(const TvCastStatus());

  PartyRoomDelegate? _partyDelegate;
  HttpServer? _server;
  String? _roomCode;
  String? _partyJoinUrl;
  final Set<WebSocket> _tvClients = <WebSocket>{};
  final Set<WebSocket> _audioReadyClients = <WebSocket>{};
  final Map<WebSocket, String> _playerSocketToId = <WebSocket, String>{};
  final Map<String, WebSocket> _playerIdToSocket = <String, WebSocket>{};
  Map<String, Object?>? _latestSnapshot;
  int _audioSeqCounter = 0;
  int? _pendingAudioSeq;
  Completer<void>? _pendingAudioCompleter;
  bool _isDisposed = false;

  @override
  ValueListenable<TvCastStatus> get status => _status;

  /// Bound TCP port when running, or `null` when stopped.
  int? get port => _server?.port;

  @override
  void attachPartyDelegate(PartyRoomDelegate? delegate) {
    _partyDelegate = delegate;
  }

  @override
  Future<void> start({required Map<String, Object?> initialSnapshot}) async {
    if (_isDisposed) {
      return;
    }
    _latestSnapshot = initialSnapshot;
    if (_server != null) {
      return;
    }
    if (kIsWeb) {
      _status.value = const TvCastStatus(
        isRunning: false,
        errorMessage:
            'Local Wi-Fi casting & Party Play are supported on iOS, Android, and desktop.',
      );
      return;
    }

    try {
      final lanIp = await _discoverLanIpv4();
      final (:server, :boundAddress, :isLoopbackOnly) =
          await _bindWithFallback(lanIp: lanIp);

      if (_isDisposed) {
        await server.close(force: true);
        return;
      }

      _server = server;
      _roomCode = _normalizeRoomCode(fixedRoomCode) ?? _generateRoomCode();
      server.listen(
        _handleHttpRequest,
        onError: (Object error) {
          if (kDebugMode) {
            debugPrint('[TvCastServer] HTTP server error: $error');
          }
        },
      );

      final localhostUrl = 'http://localhost:${server.port}';
      final primaryUrl = isLoopbackOnly
          ? localhostUrl
          : (lanIp != null
              ? 'http://$lanIp:${server.port}'
              : (boundAddress.isLoopback
                  ? localhostUrl
                  : 'http://${boundAddress.address}:${server.port}'));
      _partyJoinUrl = '$primaryUrl/play?r=$_roomCode';

      if (_isDisposed) {
        await server.close(force: true);
        return;
      }

      _status.value = TvCastStatus(
        isRunning: true,
        primaryUrl: primaryUrl,
        localhostUrl: localhostUrl,
        roomCode: _roomCode,
        partyJoinUrl: _partyJoinUrl,
        isLoopbackOnly: isLoopbackOnly,
        connectedClients: _totalClientCount,
        tvClientCount: _tvClients.length,
        connectedPlayers: _currentPlayers(),
        hostIsPlaying: _isHostPlaying,
        tvAudioReady: _audioReadyClients.isNotEmpty,
      );
    } catch (error) {
      _status.value = TvCastStatus(
        isRunning: false,
        errorMessage: 'Could not start Cast & Party Play server: $error',
      );
    }
  }

  String _generateRoomCode() {
    final buf = StringBuffer();
    for (var i = 0; i < 4; i++) {
      buf.write(_roomAlphabet[_random.nextInt(_roomAlphabet.length)]);
    }
    return buf.toString();
  }

  static String? _normalizeRoomCode(String? code) {
    if (code == null) {
      return null;
    }
    final cleaned = code.trim().toUpperCase();
    return cleaned.isEmpty ? null : cleaned;
  }

  int get _totalClientCount => _tvClients.length + _playerSocketToId.length;

  bool get _isHostPlaying => _partyDelegate?.isHostPlaying ?? true;

  List<PartyPlayerSummary> _currentPlayers() {
    return List<PartyPlayerSummary>.unmodifiable(
      _partyDelegate?.getConnectedPartyPlayers() ??
          const <PartyPlayerSummary>[],
    );
  }

  /// Tries binding on all LAN interfaces (`0.0.0.0`), then the specific LAN
  /// IPv4 address if available, and finally falls back to loopback
  /// (`127.0.0.1`) when OS/Simulator sandboxes disallow wildcard binds.
  Future<({HttpServer server, InternetAddress boundAddress, bool isLoopbackOnly})>
      _bindWithFallback({required String? lanIp}) async {
    final candidates = <(InternetAddress, bool)>[
      (InternetAddress.anyIPv4, false),
      if (lanIp != null) (InternetAddress(lanIp), false),
      (InternetAddress.loopbackIPv4, true),
    ];

    Object? lastError;
    for (final (address, isLoopback) in candidates) {
      for (final port in <int>[
        if (preferredPort > 0) preferredPort,
        0,
      ]) {
        try {
          final server = await HttpServer.bind(address, port);
          return (
            server: server,
            boundAddress: address,
            isLoopbackOnly: isLoopback,
          );
        } on SocketException catch (error) {
          lastError = error;
          final errno = error.osError?.errorCode;
          if (errno == 1 || errno == 13) {
            break;
          }
        }
      }
    }
    throw lastError ?? const SocketException('Unable to bind HTTP server.');
  }

  @override
  Future<void> stop() async {
    final server = _server;
    _server = null;
    _roomCode = null;
    _partyJoinUrl = null;
    _resolvePendingAudio();

    final allSockets = <WebSocket>[
      ..._tvClients,
      ..._playerSocketToId.keys,
    ];
    final disconnectedIds = _playerSocketToId.values.toList(growable: false);
    _tvClients.clear();
    _audioReadyClients.clear();
    _playerSocketToId.clear();
    _playerIdToSocket.clear();

    for (final playerId in disconnectedIds) {
      _partyDelegate?.handlePlayerDisconnect(playerId);
    }

    for (final socket in allSockets) {
      try {
        await socket.close();
      } catch (_) {
        // Ignore close failures on already-disconnected clients.
      }
    }

    if (server != null) {
      try {
        await server.close(force: true);
      } catch (_) {
        // Ignore shutdown errors.
      }
    }

    if (!_isDisposed) {
      _status.value = const TvCastStatus(isRunning: false);
    }
  }

  @override
  int? broadcastCardDrawn({
    required LoteriaCard card,
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    required int remainingCount,
    required List<LoteriaCard> history,
    bool rapidFire = false,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) {
    final seq = audioUrls.isNotEmpty ? _beginAudioSequence() : null;
    final tvPayload = TvCastProtocol.cardDrawnMessage(
      card: card,
      deckName: deckName,
      deckKey: deckKey,
      themeStyle: themeStyle,
      enabledPatterns: enabledPatterns,
      remainingCount: remainingCount,
      history: history,
      rapidFire: rapidFire,
      audioUrls: audioUrls,
      audioSeq: seq,
    );
    final guestPayload = TvCastProtocol.cardDrawnMessage(
      card: card,
      deckName: deckName,
      deckKey: deckKey,
      themeStyle: themeStyle,
      enabledPatterns: enabledPatterns,
      remainingCount: remainingCount,
      history: history,
      rapidFire: rapidFire,
      guestAudioUrls: guestAudioUrls,
    );
    // Late-joining display browsers get the visual state without replaying old audio.
    _latestSnapshot = TvCastProtocol.cardDrawnMessage(
      card: card,
      deckName: deckName,
      deckKey: deckKey,
      themeStyle: themeStyle,
      enabledPatterns: enabledPatterns,
      remainingCount: remainingCount,
      history: history,
      rapidFire: rapidFire,
    );
    _broadcastToTv(tvPayload);
    _broadcastToPlayers(guestPayload);
    return seq;
  }

  @override
  int? broadcastCallout({
    required String text,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) {
    final seq = audioUrls.isNotEmpty ? _beginAudioSequence() : null;
    _broadcastToTv(
      TvCastProtocol.calloutMessage(
        text: text,
        audioUrls: audioUrls,
        audioSeq: seq,
      ),
    );
    _broadcastToPlayers(
      TvCastProtocol.calloutMessage(
        text: text,
        guestAudioUrls: guestAudioUrls,
      ),
    );
    return seq;
  }

  @override
  int? broadcastAudioClip({required List<String> audioUrls}) {
    if (audioUrls.isEmpty) {
      return null;
    }
    final seq = _beginAudioSequence();
    _broadcastToTv(
      TvCastProtocol.playAudioMessage(audioUrls: audioUrls, audioSeq: seq),
    );
    return seq;
  }

  @override
  void broadcastAudioStop() {
    _resolvePendingAudio();
    final msg = TvCastProtocol.audioStopMessage();
    _broadcastToTv(msg);
    _broadcastToPlayers(msg);
  }

  @override
  void broadcastReset({
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    bool rapidFire = false,
  }) {
    _resolvePendingAudio();
    final payload = TvCastProtocol.resetMessage(
      deckName: deckName,
      deckKey: deckKey,
      themeStyle: themeStyle,
      enabledPatterns: enabledPatterns,
      rapidFire: rapidFire,
    );
    _latestSnapshot = payload;
    _broadcastToTv(payload);
    _broadcastToPlayers(payload);
  }

  @override
  void broadcastWinPatterns({required List<String> enabledPatterns}) {
    final snapshot = _latestSnapshot;
    if (snapshot != null) {
      _latestSnapshot = <String, Object?>{
        ...snapshot,
        'enabledPatterns': enabledPatterns,
      };
    }
    _broadcastToTv(
      TvCastProtocol.patternsUpdatedMessage(enabledPatterns: enabledPatterns),
    );
  }

  @override
  void broadcastRapidFire({required bool rapidFire}) {
    final snapshot = _latestSnapshot;
    if (snapshot != null) {
      _latestSnapshot = <String, Object?>{
        ...snapshot,
        'rapidFire': rapidFire,
        if (rapidFire) 'history': const <Map<String, Object?>>[],
      };
    }
    final payload = TvCastProtocol.rapidFireUpdatedMessage(
      rapidFire: rapidFire,
    );
    _broadcastToTv(payload);
    _broadcastToPlayers(payload);
  }

  @override
  void broadcastWinner({
    required String winnerLabel,
    String? winnerName,
    List<String> patternLabels = const <String>[],
    List<String> winningCardNames = const <String>[],
    List<LoteriaCard> winningCards = const <LoteriaCard>[],
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) {
    final seq = audioUrls.isNotEmpty ? _beginAudioSequence() : null;
    _broadcastToTv(
      TvCastProtocol.winnerMessage(
        winnerLabel: winnerLabel,
        winnerName: winnerName,
        patternLabels: patternLabels,
        winningCardNames: winningCardNames,
        winningCards: winningCards,
        audioUrls: audioUrls,
        audioSeq: seq,
      ),
    );
    _broadcastToPlayers(
      TvCastProtocol.winnerMessage(
        winnerLabel: winnerLabel,
        winnerName: winnerName,
        patternLabels: patternLabels,
        winningCardNames: winningCardNames,
        winningCards: winningCards,
        guestAudioUrls: guestAudioUrls,
      ),
    );
  }

  @override
  void syncAllPlayers() {
    final delegate = _partyDelegate;
    if (delegate == null || _playerSocketToId.isEmpty) {
      return;
    }
    final entries = _playerSocketToId.entries.toList(growable: false);
    final stale = <WebSocket>[];
    for (final entry in entries) {
      final state = delegate.buildPlayerState(entry.value);
      if (state == null) {
        continue;
      }
      if (!_safeSend(entry.key, state)) {
        stale.add(entry.key);
      }
    }
    if (stale.isNotEmpty) {
      for (final socket in stale) {
        _removePlayerSocket(socket);
      }
      _syncClientStatus();
      _broadcastPlayersUpdated();
    }
  }

  @override
  Future<void> waitForAudioEnded(
    int seq, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (_isDisposed ||
        _audioReadyClients.isEmpty ||
        _pendingAudioSeq != seq ||
        _pendingAudioCompleter == null) {
      return;
    }
    try {
      await _pendingAudioCompleter!.future.timeout(timeout);
    } on TimeoutException {
      if (_pendingAudioSeq == seq) {
        _resolvePendingAudio();
      }
    }
  }

  int _beginAudioSequence() {
    _resolvePendingAudio();
    final seq = ++_audioSeqCounter;
    if (_audioReadyClients.isNotEmpty) {
      _pendingAudioSeq = seq;
      _pendingAudioCompleter = Completer<void>();
    }
    return seq;
  }

  void _resolvePendingAudio() {
    _pendingAudioSeq = null;
    final completer = _pendingAudioCompleter;
    _pendingAudioCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  bool _safeSend(WebSocket socket, Map<String, Object?> payload) {
    try {
      if (socket.readyState == WebSocket.open) {
        socket.add(jsonEncode(payload));
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  void _broadcastToTv(Map<String, Object?> payload) {
    if (_tvClients.isEmpty) {
      return;
    }
    final stale = <WebSocket>[];
    for (final client in _tvClients) {
      if (!_safeSend(client, payload)) {
        stale.add(client);
      }
    }
    if (stale.isNotEmpty) {
      for (final socket in stale) {
        _tvClients.remove(socket);
        _audioReadyClients.remove(socket);
      }
      _syncClientStatus();
    }
  }

  void _broadcastToPlayers(Map<String, Object?> payload) {
    if (_playerSocketToId.isEmpty) {
      return;
    }
    final stale = <WebSocket>[];
    for (final socket in _playerSocketToId.keys) {
      if (!_safeSend(socket, payload)) {
        stale.add(socket);
      }
    }
    if (stale.isNotEmpty) {
      for (final socket in stale) {
        _removePlayerSocket(socket);
      }
      _syncClientStatus();
      _broadcastPlayersUpdated();
    }
  }

  @override
  void broadcastPlayersUpdated() {
    _syncClientStatus();
    _broadcastPlayersUpdated();
  }

  void _broadcastPlayersUpdated() {
    final msg = TvCastProtocol.playersUpdatedMessage(
      players: _currentPlayers(),
      hostPlaying: _isHostPlaying,
    );
    _broadcastToTv(msg);
    _broadcastToPlayers(msg);
  }

  void _removePlayerSocket(WebSocket socket) {
    final playerId = _playerSocketToId.remove(socket);
    if (playerId != null && identical(_playerIdToSocket[playerId], socket)) {
      _playerIdToSocket.remove(playerId);
      _partyDelegate?.handlePlayerDisconnect(playerId);
    }
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    final path = request.uri.path;

    if (path == '/ws') {
      await _handleWebSocket(request);
      return;
    }

    if (path == '/qr.svg') {
      await _serveQrSvg(request);
      return;
    }

    if (path == '/' || path == '/index.html') {
      await _serveBundledAsset(
        request,
        'assets/tv_receiver/index.html',
        ContentType.html,
      );
      return;
    }
    if (path == '/styles.css') {
      await _serveBundledAsset(
        request,
        'assets/tv_receiver/styles.css',
        ContentType('text', 'css', charset: 'utf-8'),
      );
      return;
    }
    if (path == '/receiver.js') {
      await _serveBundledAsset(
        request,
        'assets/tv_receiver/receiver.js',
        ContentType('application', 'javascript', charset: 'utf-8'),
      );
      return;
    }
    if (path == '/play' || path == '/play.html') {
      await _serveBundledAsset(
        request,
        'assets/tv_receiver/play.html',
        ContentType.html,
      );
      return;
    }
    if (path == '/play.css') {
      await _serveBundledAsset(
        request,
        'assets/tv_receiver/play.css',
        ContentType('text', 'css', charset: 'utf-8'),
      );
      return;
    }
    if (path == '/play.js') {
      await _serveBundledAsset(
        request,
        'assets/tv_receiver/play.js',
        ContentType('application', 'javascript', charset: 'utf-8'),
      );
      return;
    }
    if (path.startsWith('/assets/')) {
      final assetKey = path.substring(1);
      if (_isAllowedPublicAsset(assetKey)) {
        await _serveBundledAsset(
          request,
          assetKey,
          _contentTypeForPath(assetKey),
          cacheControl: 'public, max-age=3600',
        );
        return;
      }
    }

    request.response
      ..statusCode = HttpStatus.notFound
      ..write('Not Found');
    await request.response.close();
  }

  Future<void> _serveQrSvg(HttpRequest request) async {
    final joinUrl = _partyJoinUrl;
    if (joinUrl == null) {
      request.response
        ..statusCode = HttpStatus.serviceUnavailable
        ..write('Room unavailable');
      await request.response.close();
      return;
    }
    final svg = QrSvgBuilder.buildSvg(joinUrl);
    final bytes = utf8.encode(svg);
    request.response.headers.contentType =
        ContentType('image', 'svg+xml', charset: 'utf-8');
    request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    request.response.headers.contentLength = bytes.length;
    request.response.add(bytes);
    await request.response.close();
  }

  Future<void> _handleWebSocket(HttpRequest request) async {
    final role = request.uri.queryParameters['role'] ?? 'tv';
    final isPlayer = role == 'player';

    try {
      final socket = await WebSocketTransformer.upgrade(request);
      if (_isDisposed || _server == null) {
        await socket.close();
        return;
      }

      if (isPlayer) {
        final suppliedCode =
            _normalizeRoomCode(request.uri.queryParameters['r']);
        if (suppliedCode != null &&
            _roomCode != null &&
            suppliedCode != _roomCode) {
          _safeSend(
            socket,
            TvCastProtocol.roomErrorMessage(
              'Room code does not match. Please scan the QR code again.',
            ),
          );
          await socket.close(WebSocketStatus.policyViolation, 'Invalid room');
          return;
        }
        _listenPlayerSocket(socket);
        return;
      }

      _tvClients.add(socket);
      _syncClientStatus();

      // Immediately sync the newly connected TV browser to the live round state
      // and current Party Play QR / player roster.
      final snapshot = _latestSnapshot;
      if (snapshot != null) {
        _safeSend(socket, snapshot);
      }
      if (_roomCode != null && _partyJoinUrl != null) {
        _safeSend(
          socket,
          TvCastProtocol.roomInfoMessage(
            roomCode: _roomCode!,
            joinUrl: _partyJoinUrl!,
            players: _currentPlayers(),
            hostPlaying: _isHostPlaying,
          ),
        );
      }

      socket.listen(
        (dynamic raw) => _handleTvClientMessage(socket, raw),
        onDone: () {
          final removed = _tvClients.remove(socket);
          final audioRemoved = _audioReadyClients.remove(socket);
          if (removed || audioRemoved) {
            _syncClientStatus();
          }
        },
        onError: (_) {
          final removed = _tvClients.remove(socket);
          final audioRemoved = _audioReadyClients.remove(socket);
          if (removed || audioRemoved) {
            _syncClientStatus();
          }
        },
      );
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[TvCastServer] WebSocket upgrade failed: $error');
      }
      try {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
      } catch (_) {}
    }
  }

  void _listenPlayerSocket(WebSocket socket) {
    socket.listen(
      (dynamic raw) => _handlePlayerClientMessage(socket, raw),
      onDone: () {
        if (_playerSocketToId.containsKey(socket)) {
          _removePlayerSocket(socket);
          _syncClientStatus();
          _broadcastPlayersUpdated();
        }
      },
      onError: (_) {
        if (_playerSocketToId.containsKey(socket)) {
          _removePlayerSocket(socket);
          _syncClientStatus();
          _broadcastPlayersUpdated();
        }
      },
    );
  }

  void _handleTvClientMessage(WebSocket socket, dynamic raw) {
    if (raw is! String) {
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final type = decoded['type'];
      if (type == 'tv_audio_state') {
        final enabled = decoded['enabled'] == true;
        if (enabled) {
          _audioReadyClients.add(socket);
        } else {
          _audioReadyClients.remove(socket);
        }
        _syncClientStatus();
      } else if (type == 'audio_ended') {
        final seq = decoded['seq'];
        if (seq is int && seq == _pendingAudioSeq) {
          _resolvePendingAudio();
        }
      }
    } catch (_) {
      // Ignore malformed client frames.
    }
  }

  void _handlePlayerClientMessage(WebSocket socket, dynamic raw) {
    if (raw is! String) {
      return;
    }
    final delegate = _partyDelegate;
    if (delegate == null) {
      _safeSend(
        socket,
        TvCastProtocol.roomErrorMessage('Host room is not ready yet.'),
      );
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final type = decoded['type'];

      if (type == 'player_join') {
        final suppliedCode =
            _normalizeRoomCode(decoded['roomCode'] as String?);
        if (_roomCode != null && suppliedCode != _roomCode) {
          _safeSend(
            socket,
            TvCastProtocol.roomErrorMessage(
              'Invalid room code. Check the 4-letter code on the screen.',
            ),
          );
          return;
        }
        final rawId = (decoded['playerId'] as String? ?? '').trim();
        final playerId = rawId.isEmpty
            ? 'p-${DateTime.now().microsecondsSinceEpoch}'
            : rawId.substring(0, min(rawId.length, 48));
        final rawName = (decoded['name'] as String? ?? '').trim();
        final sanitizedName = rawName.isEmpty
            ? 'Player'
            : rawName.substring(0, min(rawName.length, 24));

        // Replace stale socket if this playerId reconnected before close fired.
        final previous = _playerIdToSocket[playerId];
        if (previous != null && !identical(previous, socket)) {
          _playerSocketToId.remove(previous);
          unawaited(previous.close());
        }

        _playerSocketToId[socket] = playerId;
        _playerIdToSocket[playerId] = socket;

        final state = delegate.handlePlayerJoin(
          playerId: playerId,
          name: sanitizedName,
        );
        _safeSend(socket, state);
        _syncClientStatus();
        _broadcastPlayersUpdated();
        return;
      }

      final boundPlayerId = _playerSocketToId[socket];
      if (boundPlayerId == null) {
        _safeSend(
          socket,
          TvCastProtocol.roomErrorMessage('Please join the room first.'),
        );
        return;
      }

      if (type == 'player_mark') {
        final rawMarks = decoded['markedCardIds'];
        if (rawMarks is List) {
          final marks = rawMarks.whereType<num>().map((n) => n.toInt()).toList();
          delegate.handlePlayerMark(
            playerId: boundPlayerId,
            markedCardIds: marks,
          );
        }
      } else if (type == 'player_shuffle_tabla') {
        final updated = delegate.handlePlayerShuffleTabla(
          playerId: boundPlayerId,
        );
        if (updated != null) {
          _safeSend(socket, updated);
        }
      } else if (type == 'player_claim_loteria') {
        final rawMarks = decoded['markedCardIds'];
        final marks = rawMarks is List
            ? rawMarks.whereType<num>().map((n) => n.toInt()).toList()
            : const <int>[];
        final rejection = delegate.handlePlayerClaimLoteria(
          playerId: boundPlayerId,
          markedCardIds: marks,
        );
        if (rejection != null) {
          _safeSend(socket, rejection);
        }
      }
    } catch (_) {
      // Ignore malformed player frames.
    }
  }

  Future<void> _serveBundledAsset(
    HttpRequest request,
    String assetKey,
    ContentType contentType, {
    String? cacheControl,
  }) async {
    try {
      final data = await _bundle.load(assetKey);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final totalLength = bytes.length;

      request.response.headers.contentType = contentType;
      request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      if (cacheControl != null) {
        request.response.headers.set(
          HttpHeaders.cacheControlHeader,
          cacheControl,
        );
      }

      // Support HTTP Range requests so Safari & Chrome <audio> play .m4a cleanly.
      final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
      if (rangeHeader != null &&
          rangeHeader.startsWith('bytes=') &&
          totalLength > 0) {
        final spec = rangeHeader.substring('bytes='.length).split(',').first;
        final parts = spec.split('-');
        final start = int.tryParse(parts[0].trim()) ?? 0;
        final endParsed =
            parts.length > 1 ? int.tryParse(parts[1].trim()) : null;
        final end = (endParsed ?? (totalLength - 1)).clamp(0, totalLength - 1);

        if (start >= 0 && start <= end && start < totalLength) {
          final slice = Uint8List.sublistView(bytes, start, end + 1);
          request.response.statusCode = HttpStatus.partialContent;
          request.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/$totalLength',
          );
          request.response.headers.contentLength = slice.length;
          request.response.add(slice);
          await request.response.close();
          return;
        }
      }

      request.response.headers.contentLength = totalLength;
      request.response.add(bytes);
      await request.response.close();
    } catch (_) {
      request.response
        ..statusCode = HttpStatus.notFound
        ..write('Asset not found');
      await request.response.close();
    }
  }

  void _syncClientStatus() {
    if (_audioReadyClients.isEmpty) {
      _resolvePendingAudio();
    }
    if (_isDisposed || !_status.value.isRunning) {
      return;
    }
    _status.value = _status.value.copyWith(
      connectedClients: _totalClientCount,
      tvClientCount: _tvClients.length,
      connectedPlayers: _currentPlayers(),
      hostIsPlaying: _isHostPlaying,
      tvAudioReady: _audioReadyClients.isNotEmpty,
    );
  }

  static bool _isAllowedPublicAsset(String assetKey) {
    if (assetKey.contains('..') || assetKey.startsWith('/')) {
      return false;
    }
    return assetKey.startsWith('assets/decks/') ||
        assetKey.startsWith('assets/branding/') ||
        assetKey.startsWith('assets/audio/');
  }

  static ContentType _contentTypeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.webp')) {
      return ContentType('image', 'webp');
    }
    if (lower.endsWith('.png')) {
      return ContentType('image', 'png');
    }
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return ContentType('image', 'jpeg');
    }
    if (lower.endsWith('.m4a') || lower.endsWith('.mp4')) {
      return ContentType('audio', 'mp4');
    }
    if (lower.endsWith('.ogg')) {
      return ContentType('audio', 'ogg');
    }
    if (lower.endsWith('.svg')) {
      return ContentType('image', 'svg+xml', charset: 'utf-8');
    }
    if (lower.endsWith('.json')) {
      return ContentType.json;
    }
    return ContentType.binary;
  }

  static Future<String?> _discoverLanIpv4() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      String? wifiPreferred;
      String? privateFallback;
      String? otherFallback;

      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        if (name.startsWith('tun') ||
            name.startsWith('tap') ||
            name.startsWith('utun') ||
            name.startsWith('rmnet') ||
            name.startsWith('ccmni') ||
            name.startsWith('p2p')) {
          continue;
        }
        final isWifiName =
            name.startsWith('wlan') || name == 'en0' || name == 'en1';
        for (final addr in iface.addresses) {
          if (addr.isLoopback) {
            continue;
          }
          final ip = addr.address;
          final isPrivate = ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              _isPrivate172(ip);
          if (isWifiName && isPrivate) {
            wifiPreferred ??= ip;
          } else if (isPrivate) {
            privateFallback ??= ip;
          } else {
            otherFallback ??= ip;
          }
        }
      }
      return wifiPreferred ?? privateFallback ?? otherFallback;
    } catch (_) {
      return null;
    }
  }

  static bool _isPrivate172(String ip) {
    if (!ip.startsWith('172.')) {
      return false;
    }
    final parts = ip.split('.');
    if (parts.length != 4) {
      return false;
    }
    final second = int.tryParse(parts[1]) ?? -1;
    return second >= 16 && second <= 31;
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    await stop();
    _status.dispose();
  }
}

/// No-op TV Cast implementation for headless unit and widget tests.
class NoopTvCastService implements TvCastService {
  final ValueNotifier<TvCastStatus> _status =
      ValueNotifier<TvCastStatus>(const TvCastStatus());

  PartyRoomDelegate? _delegate;

  @override
  ValueListenable<TvCastStatus> get status => _status;

  PartyRoomDelegate? get attachedDelegate => _delegate;

  @override
  void attachPartyDelegate(PartyRoomDelegate? delegate) {
    _delegate = delegate;
  }

  @override
  Future<void> start({required Map<String, Object?> initialSnapshot}) async {
    _status.value = const TvCastStatus(
      isRunning: true,
      primaryUrl: 'http://192.168.1.42:8080',
      localhostUrl: 'http://localhost:8080',
      roomCode: 'TEST',
      partyJoinUrl: 'http://192.168.1.42:8080/play?r=TEST',
    );
  }

  @override
  Future<void> stop() async {
    _status.value = const TvCastStatus(isRunning: false);
  }

  @override
  int? broadcastCardDrawn({
    required LoteriaCard card,
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    required int remainingCount,
    required List<LoteriaCard> history,
    bool rapidFire = false,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) =>
      null;

  @override
  int? broadcastCallout({
    required String text,
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) =>
      null;

  @override
  int? broadcastAudioClip({required List<String> audioUrls}) => null;

  @override
  void broadcastAudioStop() {}

  @override
  void broadcastReset({
    required String deckName,
    String? deckKey,
    Map<String, Object?>? themeStyle,
    List<String> enabledPatterns = const <String>[],
    bool rapidFire = false,
  }) {}

  @override
  void broadcastWinPatterns({required List<String> enabledPatterns}) {}

  @override
  void broadcastRapidFire({required bool rapidFire}) {}

  @override
  void broadcastWinner({
    required String winnerLabel,
    String? winnerName,
    List<String> patternLabels = const <String>[],
    List<String> winningCardNames = const <String>[],
    List<LoteriaCard> winningCards = const <LoteriaCard>[],
    List<String> audioUrls = const <String>[],
    List<String> guestAudioUrls = const <String>[],
  }) {}

  @override
  void syncAllPlayers() {}

  @override
  void broadcastPlayersUpdated() {
    if (_status.value.isRunning) {
      _status.value = _status.value.copyWith(
        hostIsPlaying: _delegate?.isHostPlaying ?? true,
      );
    }
  }

  @override
  Future<void> waitForAudioEnded(
    int seq, {
    Duration timeout = const Duration(seconds: 15),
  }) async {}

  @override
  Future<void> dispose() async {
    _status.dispose();
  }
}

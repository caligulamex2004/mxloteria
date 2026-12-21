import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/loteria_card.dart';

/// Immutable live status for the local Wi-Fi TV Cast receiver bridge.
@immutable
class TvCastStatus {
  const TvCastStatus({
    this.isRunning = false,
    this.primaryUrl,
    this.localhostUrl,
    this.isLoopbackOnly = false,
    this.connectedClients = 0,
    this.tvAudioReady = false,
    this.errorMessage,
  });

  final bool isRunning;
  final String? primaryUrl;
  final String? localhostUrl;
  final bool isLoopbackOnly;
  final int connectedClients;

  /// `true` once at least one connected TV browser has unlocked audio playback
  /// (after a one-tap user gesture in the browser).
  final bool tvAudioReady;
  final String? errorMessage;

  TvCastStatus copyWith({
    bool? isRunning,
    String? primaryUrl,
    bool clearPrimaryUrl = false,
    String? localhostUrl,
    bool clearLocalhostUrl = false,
    bool? isLoopbackOnly,
    int? connectedClients,
    bool? tvAudioReady,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TvCastStatus(
      isRunning: isRunning ?? this.isRunning,
      primaryUrl: clearPrimaryUrl ? null : (primaryUrl ?? this.primaryUrl),
      localhostUrl:
          clearLocalhostUrl ? null : (localhostUrl ?? this.localhostUrl),
      isLoopbackOnly: isLoopbackOnly ?? this.isLoopbackOnly,
      connectedClients: connectedClients ?? this.connectedClients,
      tvAudioReady: tvAudioReady ?? this.tvAudioReady,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Contract for broadcasting live Gritón visuals and optional synchronized
/// audio playback to connected TV/laptop browsers.
abstract interface class TvCastService {
  ValueListenable<TvCastStatus> get status;

  Future<void> start({required Map<String, Object?> initialSnapshot});

  Future<void> stop();

  /// Broadcasts a newly drawn card. When [audioUrls] is non-empty, returns an
  /// audio sequence ID that can be awaited with [waitForAudioEnded].
  int? broadcastCardDrawn({
    required LoteriaCard card,
    required String deckName,
    required int remainingCount,
    required List<LoteriaCard> history,
    List<String> audioUrls = const <String>[],
  });

  /// Broadcasts a standalone callout (such as "¡Corre y se va corriendo!").
  int? broadcastCallout({
    required String text,
    List<String> audioUrls = const <String>[],
  });

  /// Broadcasts a standalone audio replay clip without changing the displayed
  /// card.
  int? broadcastAudioClip({required List<String> audioUrls});

  /// Stops any currently playing audio on connected TV browsers and releases
  /// any pending [waitForAudioEnded] waiter.
  void broadcastAudioStop();

  void broadcastReset({required String deckName});

  void broadcastWinner({
    required String winnerLabel,
    List<String> audioUrls = const <String>[],
  });

  /// Waits until a connected TV browser reports `audio_ended` for [seq], or
  /// completes early if audio is stopped, superseded, disconnected, or times
  /// out.
  Future<void> waitForAudioEnded(
    int seq, {
    Duration timeout = const Duration(seconds: 15),
  });

  Future<void> dispose();
}

/// Builds JSON wire messages matching `tv_receiver/receiver.js`.
class TvCastProtocol {
  const TvCastProtocol._();

  static Map<String, Object?> cardDrawnMessage({
    required LoteriaCard card,
    required String deckName,
    required int remainingCount,
    required List<LoteriaCard> history,
    List<String> audioUrls = const <String>[],
    int? audioSeq,
  }) {
    return <String, Object?>{
      'type': 'card_drawn',
      'deckId': deckName,
      'remainingCount': remainingCount,
      'card': <String, Object?>{
        'id': card.id,
        'name': card.name,
        'dicho': card.dicho,
        'imageUrl': '/${card.imagePath}',
      },
      'history': history
          .map(
            (LoteriaCard item) => <String, Object?>{
              'id': item.id,
              'name': item.name,
              'imageUrl': '/${item.imagePath}',
            },
          )
          .toList(growable: false),
      if (audioUrls.isNotEmpty) 'audioUrls': audioUrls,
      'audioSeq': ?audioSeq,
    };
  }

  static Map<String, Object?> calloutMessage({
    required String text,
    List<String> audioUrls = const <String>[],
    int? audioSeq,
  }) {
    return <String, Object?>{
      'type': 'callout',
      'text': text,
      if (audioUrls.isNotEmpty) 'audioUrls': audioUrls,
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

  static Map<String, Object?> resetMessage({required String deckName}) {
    return <String, Object?>{
      'type': 'reset',
      'deckId': deckName,
    };
  }

  static Map<String, Object?> winnerMessage({
    required String winnerLabel,
    List<String> audioUrls = const <String>[],
    int? audioSeq,
  }) {
    return <String, Object?>{
      'type': 'winner',
      'winnerLabel': winnerLabel,
      if (audioUrls.isNotEmpty) 'audioUrls': audioUrls,
      'audioSeq': ?audioSeq,
    };
  }
}

/// Built-in local Wi-Fi HTTP + WebSocket server that serves the bundled
/// `assets/tv_receiver/` big-screen UI, streams card `.webp` artwork + `.m4a`
/// Gritón audio clips (with HTTP Range support), and synchronizes live draws
/// and audio completion over `/ws`.
class LocalTvCastServer implements TvCastService {
  LocalTvCastServer({
    AssetBundle? bundle,
    this.preferredPort = 8080,
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final int preferredPort;

  final ValueNotifier<TvCastStatus> _status =
      ValueNotifier<TvCastStatus>(const TvCastStatus());

  HttpServer? _server;
  final Set<WebSocket> _clients = <WebSocket>{};
  final Set<WebSocket> _audioReadyClients = <WebSocket>{};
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
            'Local Wi-Fi TV casting is supported on iOS, Android, and desktop.',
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

      if (_isDisposed) {
        await server.close(force: true);
        return;
      }

      _status.value = TvCastStatus(
        isRunning: true,
        primaryUrl: primaryUrl,
        localhostUrl: localhostUrl,
        isLoopbackOnly: isLoopbackOnly,
        connectedClients: _clients.length,
        tvAudioReady: _audioReadyClients.isNotEmpty,
      );
    } catch (error) {
      _status.value = TvCastStatus(
        isRunning: false,
        errorMessage: 'Could not start TV Cast server: $error',
      );
    }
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
          // If OS forbids binding this interface (EPERM/EACCES), skip straight
          // to the next candidate address rather than retrying port 0 on it.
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
    _resolvePendingAudio();

    final clientsCopy = List<WebSocket>.of(_clients);
    _clients.clear();
    _audioReadyClients.clear();
    for (final socket in clientsCopy) {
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
    required int remainingCount,
    required List<LoteriaCard> history,
    List<String> audioUrls = const <String>[],
  }) {
    final seq = audioUrls.isNotEmpty ? _beginAudioSequence() : null;
    final livePayload = TvCastProtocol.cardDrawnMessage(
      card: card,
      deckName: deckName,
      remainingCount: remainingCount,
      history: history,
      audioUrls: audioUrls,
      audioSeq: seq,
    );
    // Late-joining TV browsers get the visual state without replaying old audio.
    _latestSnapshot = TvCastProtocol.cardDrawnMessage(
      card: card,
      deckName: deckName,
      remainingCount: remainingCount,
      history: history,
    );
    _broadcastJson(livePayload);
    return seq;
  }

  @override
  int? broadcastCallout({
    required String text,
    List<String> audioUrls = const <String>[],
  }) {
    final seq = audioUrls.isNotEmpty ? _beginAudioSequence() : null;
    final payload = TvCastProtocol.calloutMessage(
      text: text,
      audioUrls: audioUrls,
      audioSeq: seq,
    );
    _broadcastJson(payload);
    return seq;
  }

  @override
  int? broadcastAudioClip({required List<String> audioUrls}) {
    if (audioUrls.isEmpty) {
      return null;
    }
    final seq = _beginAudioSequence();
    _broadcastJson(
      TvCastProtocol.playAudioMessage(audioUrls: audioUrls, audioSeq: seq),
    );
    return seq;
  }

  @override
  void broadcastAudioStop() {
    _resolvePendingAudio();
    _broadcastJson(TvCastProtocol.audioStopMessage());
  }

  @override
  void broadcastReset({required String deckName}) {
    _resolvePendingAudio();
    final payload = TvCastProtocol.resetMessage(deckName: deckName);
    _latestSnapshot = payload;
    _broadcastJson(payload);
  }

  @override
  void broadcastWinner({
    required String winnerLabel,
    List<String> audioUrls = const <String>[],
  }) {
    final seq = audioUrls.isNotEmpty ? _beginAudioSequence() : null;
    final payload = TvCastProtocol.winnerMessage(
      winnerLabel: winnerLabel,
      audioUrls: audioUrls,
      audioSeq: seq,
    );
    _broadcastJson(payload);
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

  void _broadcastJson(Map<String, Object?> payload) {
    if (_clients.isEmpty) {
      return;
    }
    final encoded = jsonEncode(payload);
    final stale = <WebSocket>[];
    for (final client in _clients) {
      try {
        if (client.readyState == WebSocket.open) {
          client.add(encoded);
        } else {
          stale.add(client);
        }
      } catch (_) {
        stale.add(client);
      }
    }
    if (stale.isNotEmpty) {
      for (final socket in stale) {
        _clients.remove(socket);
        _audioReadyClients.remove(socket);
      }
      _syncClientStatus();
    }
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    final path = request.uri.path;

    if (path == '/ws') {
      await _handleWebSocket(request);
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

  Future<void> _handleWebSocket(HttpRequest request) async {
    try {
      final socket = await WebSocketTransformer.upgrade(request);
      if (_isDisposed || _server == null) {
        await socket.close();
        return;
      }
      _clients.add(socket);
      _syncClientStatus();

      // Immediately sync the newly connected TV browser to the live round state.
      final snapshot = _latestSnapshot;
      if (snapshot != null && socket.readyState == WebSocket.open) {
        socket.add(jsonEncode(snapshot));
      }

      socket.listen(
        (dynamic raw) => _handleClientMessage(socket, raw),
        onDone: () {
          final removed = _clients.remove(socket);
          final audioRemoved = _audioReadyClients.remove(socket);
          if (removed || audioRemoved) {
            _syncClientStatus();
          }
        },
        onError: (_) {
          final removed = _clients.remove(socket);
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

  void _handleClientMessage(WebSocket socket, dynamic raw) {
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
      connectedClients: _clients.length,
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
        // Skip VPN tunnels, cellular modems, and Wi-Fi Direct/hotspot interfaces.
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

  @override
  ValueListenable<TvCastStatus> get status => _status;

  @override
  Future<void> start({required Map<String, Object?> initialSnapshot}) async {
    _status.value = const TvCastStatus(
      isRunning: true,
      primaryUrl: 'http://192.168.1.42:8080',
      localhostUrl: 'http://localhost:8080',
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
    required int remainingCount,
    required List<LoteriaCard> history,
    List<String> audioUrls = const <String>[],
  }) =>
      null;

  @override
  int? broadcastCallout({
    required String text,
    List<String> audioUrls = const <String>[],
  }) =>
      null;

  @override
  int? broadcastAudioClip({required List<String> audioUrls}) => null;

  @override
  void broadcastAudioStop() {}

  @override
  void broadcastReset({required String deckName}) {}

  @override
  void broadcastWinner({
    required String winnerLabel,
    List<String> audioUrls = const <String>[],
  }) {}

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

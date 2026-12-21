import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../models/game_settings.dart';
import '../models/loteria_card.dart';

/// Iconic Mexican Lotería Gritón callout clips stored under
/// `assets/audio/es_mx_callouts/`.
enum GritonCallout {
  /// Opening cry played before the first card of a round.
  correYSeVa('assets/audio/es_mx_callouts/corre_y_se_va.m4a'),

  /// Joyful win confirmation ("¡Buenas!").
  buenas('assets/audio/es_mx_callouts/buenas.m4a'),

  /// Celebratory winning shout ("¡Lotería!").
  loteria('assets/audio/es_mx_callouts/loteria.m4a');

  const GritonCallout(this.assetPath);

  final String assetPath;
}

/// Contract for playing dual-track Lotería card audio (card name vs. dicho)
/// and traditional Gritón game callouts.
abstract interface class AudioService {
  /// Plays a standalone Gritón game callout (such as "¡Corre y se va
  /// corriendo!") and completes once playback finishes or is interrupted.
  ///
  /// Does nothing when [mode] is [AudioMode.mute].
  Future<void> playCallout(GritonCallout callout, {required AudioMode mode});

  /// Plays the appropriate audio clip for [card] based on [mode], completing
  /// once playback finishes or is interrupted.
  ///
  /// Stops playback and does nothing when [mode] is [AudioMode.mute].
  Future<void> playCard(LoteriaCard card, {required AudioMode mode});

  /// Plays "¡Corre y se va corriendo!" followed seamlessly by the first card's
  /// audio track (respecting [mode]).
  Future<void> playOpeningDraw(LoteriaCard firstCard, {required AudioMode mode});

  /// Plays "¡Buenas!" followed by "¡Lotería!" when a player validates a win
  /// (does nothing when [mode] is [AudioMode.mute]).
  Future<void> playWinCelebration({required AudioMode mode});

  /// Stops any currently playing audio clip or sequence.
  Future<void> stop();

  /// Releases underlying audio player resources.
  Future<void> dispose();
}

/// Production [AudioService] powered by `just_audio`.
///
/// Plays bundled `.m4a` clips from `assets/audio/es_mx_names/`,
/// `assets/audio/es_mx_dichos/`, and `assets/audio/es_mx_callouts/`, and
/// degrades gracefully if any clip hasn't been generated yet.
class JustAudioService implements AudioService {
  JustAudioService({
    AudioPlayer? player,
    AssetBundle? bundle,
  })  : _bundle = bundle ?? rootBundle {
    _player = player;
  }

  AudioPlayer? _player;
  final AssetBundle _bundle;
  final Map<String, String> _sessionAudioFiles = <String, String>{};
  bool _isDisposed = false;
  int _playEpoch = 0;

  AudioPlayer _ensurePlayer() => _player ??= AudioPlayer();

  @override
  Future<void> playCallout(
    GritonCallout callout, {
    required AudioMode mode,
  }) async {
    if (mode == AudioMode.mute) {
      await stop();
      return;
    }
    await _playSequence(<String>[callout.assetPath]);
  }

  @override
  Future<void> playCard(LoteriaCard card, {required AudioMode mode}) async {
    final assetPath = card.audioPathFor(mode);
    if (assetPath == null) {
      await stop();
      return;
    }
    await _playSequence(<String>[assetPath]);
  }

  @override
  Future<void> playOpeningDraw(
    LoteriaCard firstCard, {
    required AudioMode mode,
  }) async {
    final cardPath = firstCard.audioPathFor(mode);
    if (cardPath == null) {
      await stop();
      return;
    }
    await _playSequence(<String>[
      GritonCallout.correYSeVa.assetPath,
      cardPath,
    ]);
  }

  @override
  Future<void> playWinCelebration({required AudioMode mode}) async {
    if (mode == AudioMode.mute) {
      await stop();
      return;
    }
    await _playSequence(<String>[
      GritonCallout.buenas.assetPath,
      GritonCallout.loteria.assetPath,
    ]);
  }

  Future<void> _playSequence(List<String> assetPaths) async {
    if (_isDisposed || assetPaths.isEmpty) {
      return;
    }

    final requestEpoch = ++_playEpoch;
    final player = _ensurePlayer();

    try {
      await player.stop();
    } catch (_) {
      // Ignore stop errors if no source was previously loaded.
    }

    for (var i = 0; i < assetPaths.length; i++) {
      if (_isDisposed || requestEpoch != _playEpoch) {
        return;
      }
      final path = assetPaths[i];
      try {
        // Reset player state cleanly before every clip so sequential tracks
        // (e.g. "¡Corre y se va corriendo!" -> card #1, or "¡Buenas!" ->
        // "¡Lotería!") never inherit a stale completed/playing state on iOS.
        if (i > 0) {
          await player.stop();
        }
        await _loadBundledAudio(player, path);
        if (_isDisposed || requestEpoch != _playEpoch) {
          return;
        }
        // Always await playback completion (or interruption via stop/new load)
        // so callers can pace auto-draw without cutting off long dichos.
        await player.play();
      } catch (error) {
        // Missing clip (e.g., before running scripts/generate_audio.py):
        // log in debug mode and continue to any remaining clips in sequence.
        if (kDebugMode) {
          debugPrint('[AudioService] Could not play $path: $error');
        }
      }
    }
  }

  /// Loads a bundled audio asset safely without hitting `just_audio`'s
  /// non-atomic `setAsset()` cache bug (which leaves permanent 0-byte cache
  /// files on disk if an asset is ever missing on an earlier build, and never
  /// refreshes cached clips after app updates).
  Future<void> _loadBundledAudio(AudioPlayer player, String assetPath) async {
    if (kIsWeb) {
      await player.setAsset(assetPath);
      return;
    }

    final existingPath = _sessionAudioFiles[assetPath];
    if (existingPath != null && File(existingPath).existsSync()) {
      await player.setFilePath(existingPath);
      return;
    }

    // Load bytes from the bundle FIRST so missing assets never touch disk.
    final data = await _bundle.load(assetPath);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    if (bytes.isEmpty) {
      throw StateError('Audio asset $assetPath is empty.');
    }

    final dest = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}loteria_audio${Platform.pathSeparator}$assetPath',
    );
    await dest.parent.create(recursive: true);
    final tmp = File('${dest.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(dest.path);

    _sessionAudioFiles[assetPath] = dest.path;
    await player.setFilePath(dest.path);
  }

  @override
  Future<void> stop() async {
    _playEpoch++;
    final player = _player;
    if (player == null || _isDisposed) {
      return;
    }
    try {
      await player.stop();
    } catch (_) {
      // Ignore stop errors if player was never initialized with a source.
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    _playEpoch++;
    final player = _player;
    _player = null;
    if (player != null) {
      await player.dispose();
    }
  }
}

/// No-op implementation used in headless unit/widget tests.
class NoopAudioService implements AudioService {
  @override
  Future<void> playCallout(
    GritonCallout callout, {
    required AudioMode mode,
  }) async {}

  @override
  Future<void> playCard(LoteriaCard card, {required AudioMode mode}) async {}

  @override
  Future<void> playOpeningDraw(
    LoteriaCard firstCard, {
    required AudioMode mode,
  }) async {}

  @override
  Future<void> playWinCelebration({required AudioMode mode}) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

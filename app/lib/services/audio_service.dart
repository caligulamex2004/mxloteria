import '../models/game_settings.dart';
import '../models/loteria_card.dart';

/// Contract for playing dual-track Lotería card audio (card name vs. dicho).
///
/// Implementations will wrap `just_audio` or `audioplayers` to play assets from
/// `assets/audio/es_mx_names/` and `assets/audio/es_mx_dichos/`.
abstract interface class AudioService {
  /// Plays the appropriate audio clip for [card] based on [mode].
  ///
  /// Does nothing when [mode] is [AudioMode.mute].
  Future<void> playCard(LoteriaCard card, {required AudioMode mode});

  /// Stops any currently playing audio clip.
  Future<void> stop();

  /// Releases underlying audio player resources.
  Future<void> dispose();
}

/// Placeholder no-op implementation used before audio plugins are wired up.
class NoopAudioService implements AudioService {
  @override
  Future<void> playCard(LoteriaCard card, {required AudioMode mode}) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

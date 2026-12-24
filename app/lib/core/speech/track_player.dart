import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reproductor que avisa por dónde va el audio, para iluminar el texto a la
/// vez que suena. Quien lo crea debe llamar a [dispose].
abstract interface class TrackPlayer {
  /// Empieza [assetPath] (relativo a `assets/`) desde el principio.
  Future<void> play(String assetPath);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> dispose();

  Stream<Duration> get position;
  Stream<void> get completed;
}

class AudioplayersTrackPlayer implements TrackPlayer {
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> play(String assetPath) async {
    await _player.stop();
    await _player.play(AssetSource(assetPath));
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();

  @override
  Stream<Duration> get position => _player.onPositionChanged;

  @override
  Stream<void> get completed => _player.onPlayerComplete;
}

/// Crea un reproductor nuevo (los tests lo cambian por uno falso).
final trackPlayerFactoryProvider = Provider<TrackPlayer Function()>(
  (_) => AudioplayersTrackPlayer.new,
);

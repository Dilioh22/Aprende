import 'dart:async';

import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/speech/track_player.dart';

/// Reproductor falso: el test decide la posición y cuándo termina.
class FakeTrackPlayer implements TrackPlayer {
  final positions = StreamController<Duration>.broadcast(sync: true);
  final completions = StreamController<void>.broadcast(sync: true);
  final played = <String>[];
  final calls = <String>[];
  bool broken = false;

  @override
  Future<void> play(String assetPath) async {
    if (broken) throw StateError('sin audio');
    played.add(assetPath);
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> dispose() async => calls.add('dispose');

  @override
  Stream<Duration> get position => positions.stream;

  @override
  Stream<void> get completed => completions.stream;
}

class FakeSpeech implements SpeechService {
  final spoken = <String>[];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

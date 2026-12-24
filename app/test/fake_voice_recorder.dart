import 'dart:async';

import 'package:silabilandia/core/speech/voice_recorder.dart';

/// Micrófono de mentira: anota las órdenes y deja decidir qué falla.
class FakeVoiceRecorder implements VoiceRecorder {
  final List<String> calls = [];
  bool micAllowed = true;
  bool savesTake = true;
  final StreamController<double> levels = StreamController.broadcast();
  Completer<void>? _playing;

  /// La grabación terminó de sonar.
  void finishPlaying() {
    _playing?.complete();
    _playing = null;
  }

  @override
  Stream<double> get level => levels.stream;

  @override
  Future<bool> start() async {
    calls.add('start');
    return micAllowed;
  }

  @override
  Future<bool> stop() async {
    calls.add('stop');
    return savesTake;
  }

  @override
  Future<void> play() {
    calls.add('play');
    return (_playing = Completer<void>()).future;
  }

  @override
  Future<void> stopPlaying() async => finishPlaying();

  @override
  Future<void> discard() async {
    calls.add('discard');
    finishPlaying();
  }
}

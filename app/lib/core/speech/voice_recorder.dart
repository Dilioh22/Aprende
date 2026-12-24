import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Graba la voz del niño un momento para que se escuche a sí mismo.
///
/// La grabación nunca sale del teléfono: vive en la carpeta temporal de la app
/// y se borra al grabar de nuevo o al llamar a [discard].
abstract interface class VoiceRecorder {
  /// Empieza a grabar (pide el permiso la primera vez). Falso si no se puede
  /// usar el micrófono.
  Future<bool> start();

  /// Termina de grabar. Verdadero si quedó una grabación para escuchar.
  Future<bool> stop();

  /// Volumen del micrófono mientras se graba, de 0 (silencio) a 1.
  Stream<double> get level;

  /// Reproduce la grabación; termina cuando deja de sonar.
  Future<void> play();
  Future<void> stopPlaying();

  /// Detiene todo y borra la grabación.
  Future<void> discard();
}

/// [VoiceRecorder] real. Los fallos no se lanzan: que el micrófono no funcione
/// no debe romper el juego.
class DeviceVoiceRecorder implements VoiceRecorder {
  /// Se crean al primer uso: sin grabar no se toca el micrófono.
  AudioRecorder? _recorder;
  AudioPlayer? _player;

  String? _path;
  int _takes = 0;
  Completer<void>? _playing;

  /// Las órdenes se atienden de una en una: así, salir mientras se abre el
  /// micrófono igual termina apagándolo y borrando el archivo.
  Future<void> _last = Future.value();

  Future<T> _inOrder<T>(Future<T> Function() action, T onError) {
    final result = _last.then((_) => action()).catchError((Object _) => onError);
    _last = result;
    return result;
  }

  Future<Directory> _folder() async =>
      Directory('${(await getTemporaryDirectory()).path}/repite');

  Future<void> _deleteTakes() async {
    _path = null;
    final folder = await _folder();
    if (folder.existsSync()) await folder.delete(recursive: true);
  }

  @override
  Future<bool> start() => _inOrder(() async {
    final recorder = _recorder ??= AudioRecorder();
    if (!await recorder.hasPermission()) return false;
    // También borra lo que quedara si la app se cerró de golpe.
    await _deleteTakes();
    final folder = await (await _folder()).create(recursive: true);
    // Nombre nuevo cada vez: el reproductor no recarga una ruta repetida.
    await recorder.start(
      const RecordConfig(
        bitRate: 64000,
        numChannels: 1,
        autoGain: true,
        audioInterruption: AudioInterruptionMode.none,
        androidConfig: AndroidRecordConfig(manageBluetooth: false),
      ),
      path: '${folder.path}/voz_${++_takes}.m4a',
    );
    return true;
  }, false);

  @override
  Future<bool> stop() => _inOrder(() async {
    final path = await _recorder?.stop();
    if (path == null || !File(path).existsSync()) return false;
    _path = path;
    return true;
  }, false);

  @override
  Stream<double> get level =>
      _recorder
          ?.onAmplitudeChanged(const Duration(milliseconds: 100))
          // De -50 dBFS (cuarto en silencio) a -10 (voz cerca).
          .map((a) => ((a.current + 50) / 40).clamp(0.0, 1.0)) ??
      const Stream.empty();

  @override
  Future<void> play() async {
    await stopPlaying();
    final path = _path;
    if (path == null) return;
    final done = _playing = Completer<void>();
    try {
      final player = _player ??= AudioPlayer()
        ..onPlayerComplete.listen((_) => _finishPlaying());
      await player.play(DeviceFileSource(path));
      // Por si el aparato no avisa que terminó.
      await done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    } on Object {
      // Sin sonido: se sigue jugando.
    }
  }

  void _finishPlaying() {
    final playing = _playing;
    _playing = null;
    if (playing != null && !playing.isCompleted) playing.complete();
  }

  @override
  Future<void> stopPlaying() async {
    _finishPlaying();
    try {
      await _player?.stop();
    } on Object {
      // Nada que detener.
    }
  }

  @override
  Future<void> discard() async {
    await stopPlaying();
    await _inOrder<void>(() async {
      if (_recorder == null) return;
      try {
        await _recorder?.cancel();
      } finally {
        await _deleteTakes();
      }
    }, null);
  }

  Future<void> dispose() async {
    await discard();
    await _recorder?.dispose();
    await _player?.dispose();
  }
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = DeviceVoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});

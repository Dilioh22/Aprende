import 'package:flutter/foundation.dart';

/// Una sílaba cantada y cuándo suena.
@immutable
class SungSyllable {
  const SungSyllable({
    required this.texto,
    required this.ini,
    required this.fin,
  });

  factory SungSyllable.fromJson(Map<String, dynamic> j) => SungSyllable(
    texto: j['texto'] as String,
    ini: Duration(milliseconds: j['ini'] as int),
    fin: Duration(milliseconds: j['fin'] as int),
  );

  final String texto;
  final Duration ini;
  final Duration fin;
}

/// Un verso: sus palabras, partidas en sílabas, y el personaje que lo baila.
@immutable
class Verse {
  const Verse({required this.figura, required this.palabras});

  factory Verse.fromJson(Map<String, dynamic> j) => Verse(
    figura: j['figura'] as String,
    palabras: [
      for (final p in j['palabras'] as List)
        [
          for (final s in p as List)
            SungSyllable.fromJson(s as Map<String, dynamic>),
        ],
    ],
  );

  final String figura;
  final List<List<SungSyllable>> palabras;

  Duration get ini => palabras.first.first.ini;
}

/// Canción de un mundo. La genera `tools/gen_canciones`.
@immutable
class Song {
  const Song({
    required this.id,
    required this.mundo,
    required this.titulo,
    required this.audio,
    required this.pulso,
    required this.versos,
  });

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    id: j['id'] as String,
    mundo: j['mundo'] as int,
    titulo: j['titulo'] as String,
    audio: j['audio'] as String,
    pulso: j['pulso'] as int,
    versos: [
      for (final v in j['versos'] as List)
        Verse.fromJson(v as Map<String, dynamic>),
    ],
  );

  final String id;
  final int mundo;
  final String titulo;

  /// Ruta relativa a `assets/`.
  final String audio;

  /// Pulsos por minuto.
  final int pulso;
  final List<Verse> versos;

  /// Verso que se muestra en [t]: cambia un poco antes de cantarse, para que
  /// dé tiempo a leerlo.
  int versoEn(Duration t) {
    const antes = Duration(milliseconds: 400);
    final i = versos.lastIndexWhere((v) => v.ini <= t + antes);
    return i < 0 ? 0 : i;
  }

  /// De 0 a 1: altura del saltito del personaje en [t], uno por pulso.
  double saltoEn(Duration t) {
    final fase = (t.inMilliseconds * pulso / 60000) % 1;
    return 4 * fase * (1 - fase);
  }
}

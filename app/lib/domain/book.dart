import 'package:flutter/foundation.dart';

@immutable
class BookManifest {
  const BookManifest({
    required this.id,
    required this.titulo,
    required this.idioma,
    required this.mascota,
    required this.version,
    required this.schemaVersion,
  });

  factory BookManifest.fromJson(Map<String, dynamic> j) => BookManifest(
        id: j['id'] as String,
        titulo: j['titulo'] as String,
        idioma: j['idioma'] as String,
        mascota: j['mascota'] as String,
        version: j['version'] as String,
        schemaVersion: j['schemaVersion'] as int,
      );

  final String id;
  final String titulo;
  final String idioma;
  final String mascota;
  final String version;
  final int schemaVersion;
}

@immutable
class World {
  const World({required this.numero, required this.nombre});

  factory World.fromJson(Map<String, dynamic> j) =>
      World(numero: j['numero'] as int, nombre: j['nombre'] as String);

  final int numero;
  final String nombre;
}

/// Ficha de la figura animada de un nivel (la escribe el agente educativo).
@immutable
class LevelFigura {
  const LevelFigura({required this.nombre, required this.saludo});

  factory LevelFigura.fromJson(Map<String, dynamic> j) => LevelFigura(
        nombre: j['nombre'] as String,
        saludo: j['saludo'] as String,
      );

  /// Nombre del personaje (Oso, Mono, Pato…).
  final String nombre;

  /// Lo que dice al tocarla.
  final String saludo;
}

@immutable
class Level {
  const Level({
    required this.orden,
    required this.id,
    required this.mundo,
    required this.etiqueta,
    required this.silabas,
    required this.palabras,
    required this.palabrasConImagen,
    required this.frases,
    required this.color,
    this.figura,
  });

  factory Level.fromJson(Map<String, dynamic> j) => Level(
        orden: j['orden'] as int,
        id: j['id'] as String,
        mundo: j['mundo'] as int,
        etiqueta: j['etiqueta'] as String,
        silabas: List<String>.from(j['silabas'] as List),
        palabras: List<String>.from(j['palabras'] as List),
        palabrasConImagen: List<String>.from(j['palabrasConImagen'] as List),
        frases: List<String>.from(j['frases'] as List),
        color: _parseColor(j['color'] as String),
        figura: j['figura'] == null
            ? null
            : LevelFigura.fromJson(j['figura'] as Map<String, dynamic>),
      );

  final int orden;
  final String id;
  final int mundo;
  final String etiqueta;
  final List<String> silabas;
  final List<String> palabras;
  final List<String> palabrasConImagen;
  final List<String> frases;

  /// Color ARGB (0xFFRRGGBB).
  final int color;

  /// Figura animada del nivel (null si aún no tiene).
  final LevelFigura? figura;

  static int _parseColor(String hex) =>
      0xFF000000 | int.parse(hex.replaceFirst('#', ''), radix: 16);
}

@immutable
class Book {
  const Book({
    required this.manifest,
    required this.mundos,
    required this.niveles,
    required this.imagenes,
  });

  final BookManifest manifest;
  final List<World> mundos;
  final List<Level> niveles;

  /// palabra -> ruta de asset completa dentro de la app.
  final Map<String, String> imagenes;

  List<Level> nivelesDeMundo(int mundo) =>
      niveles.where((l) => l.mundo == mundo).toList();
}

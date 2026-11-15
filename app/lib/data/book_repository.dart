import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:silabilandia/domain/book.dart';

/// Carga un libro (paquete de contenido) desde `assets/books/<id>/`.
class BookRepository {
  BookRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  static const supportedSchema = 1;

  Future<Map<String, dynamic>> _json(String path) async =>
      jsonDecode(await _bundle.loadString(path)) as Map<String, dynamic>;

  Future<Book> load(String bookId) async {
    final base = 'assets/books/$bookId';
    final manifest = BookManifest.fromJson(await _json('$base/manifest.json'));
    if (manifest.schemaVersion != supportedSchema) {
      throw FormatException(
        'schemaVersion ${manifest.schemaVersion} no soportado',
      );
    }
    final niveles = await _json('$base/niveles.json');
    final imgs = await _json('$base/imagenes.json');
    return Book(
      manifest: manifest,
      mundos: (niveles['mundos'] as List)
          .map((e) => World.fromJson(e as Map<String, dynamic>))
          .toList(),
      niveles: (niveles['niveles'] as List)
          .map((e) => Level.fromJson(e as Map<String, dynamic>))
          .toList(),
      // imagenes.json guarda rutas antiguas; se resuelven por nombre de archivo.
      imagenes: {
        for (final e in imgs.entries)
          e.key: '$base/imagenes/${(e.value as String).split('/').last}',
      },
    );
  }
}

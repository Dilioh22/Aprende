import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/domain/song.dart';
import 'package:silabilandia/domain/story.dart';

/// Carga los cuentos y las canciones de un libro.
class ExtrasRepository {
  ExtrasRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Future<List<Map<String, dynamic>>> _list(String bookId, String name) async {
    final raw = await _bundle.loadString('assets/books/$bookId/$name.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return (json[name] as List).cast<Map<String, dynamic>>();
  }

  Future<List<Story>> stories(String bookId) async =>
      (await _list(bookId, 'cuentos')).map(Story.fromJson).toList();

  Future<List<Song>> songs(String bookId) async =>
      (await _list(bookId, 'canciones')).map(Song.fromJson).toList();
}

final extrasRepositoryProvider = Provider<ExtrasRepository>(
  (_) => ExtrasRepository(),
);

final storiesProvider = FutureProvider.family<List<Story>, String>(
  (ref, id) => ref.watch(extrasRepositoryProvider).stories(id),
);

final songsProvider = FutureProvider.family<List<Song>, String>(
  (ref, id) => ref.watch(extrasRepositoryProvider).songs(id),
);

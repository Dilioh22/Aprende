import 'package:flutter/foundation.dart';

/// Una página de cuento: una frase corta con sus personajes y dibujos.
@immutable
class StoryPage {
  const StoryPage({
    required this.texto,
    this.figuras = const [],
    this.dibujos = const [],
  });

  factory StoryPage.fromJson(Map<String, dynamic> j) => StoryPage(
    texto: j['texto'] as String,
    figuras: List<String>.from(j['figuras'] as List? ?? const []),
    dibujos: List<String>.from(j['dibujos'] as List? ?? const []),
  );

  final String texto;

  /// Niveles cuya figura aparece en la página (`m` = el Mono).
  final List<String> figuras;

  /// Palabras de `imagenes.json` que se dibujan en la página.
  final List<String> dibujos;

  /// Las palabras como se escriben, con sus signos.
  List<String> get palabras => texto.split(' ');
}

/// Cuento corto que se abre al completar el nivel [nivel]: hasta ahí llegan
/// las sílabas que usa.
@immutable
class Story {
  const Story({
    required this.id,
    required this.titulo,
    required this.nivel,
    required this.paginas,
  });

  factory Story.fromJson(Map<String, dynamic> j) => Story(
    id: j['id'] as String,
    titulo: j['titulo'] as String,
    nivel: j['nivel'] as String,
    paginas: [
      for (final p in j['paginas'] as List)
        StoryPage.fromJson(p as Map<String, dynamic>),
    ],
  );

  final String id;
  final String titulo;
  final String nivel;
  final List<StoryPage> paginas;
}

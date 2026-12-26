import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:silabilandia/domain/math/math_item.dart';

/// Obras de "Crear". Las posiciones van de 0 a 1 sobre el lienzo, para verse
/// igual en cualquier pantalla y en la miniatura.
@immutable
sealed class Work {
  const Work({required this.id});

  /// Lee una obra guardada; null si está dañada o es de una versión futura.
  static Work? fromJson(Object? json) {
    try {
      final j = json! as Map<String, dynamic>;
      final id = j['id'] as int;
      return switch (j['tipo']) {
        'escena' => SceneWork(
          id: id,
          background: j['fondo'] as int,
          stickers: [
            for (final s in j['cosas'] as List) Sticker.fromJson(s as List),
          ],
        ),
        'dibujo' => DrawingWork(
          id: id,
          lines: [
            for (final l in j['trazos'] as List) DrawnLine.fromJson(l as List),
          ],
        ),
        'colorear' => PaintWork(
          id: id,
          picture: j['figura'] as int,
          colors: [for (final c in j['colores'] as List) c as int?],
        ),
        _ => null,
      };
    } on Object catch (e) {
      debugPrint('Obra ilegible: $e');
      return null;
    }
  }

  static List<Work> parse(String? saved) {
    if (saved == null) return const [];
    try {
      return [
        for (final j in jsonDecode(saved) as List) ?fromJson(j),
      ];
    } on FormatException {
      return const [];
    }
  }

  final int id;

  Map<String, Object?> toJson();
}

/// Objeto o personaje pegado en una escena.
@immutable
class Sticker {
  const Sticker(this.kind, this.x, this.y, this.scale);

  factory Sticker.fromJson(List<dynamic> j) => Sticker(
    j[0] as String,
    (j[1] as num).toDouble(),
    (j[2] as num).toDouble(),
    (j[3] as num).toDouble(),
  );

  /// Nombre de un [MathItem], o "f:" y el nivel de un personaje.
  final String kind;
  final double x;
  final double y;
  final double scale;

  MathItem? get item => MathItem.values.asNameMap()[kind];
  String? get figure => kind.startsWith('f:') ? kind.substring(2) : null;

  Sticker copyWith({double? x, double? y, double? scale}) => Sticker(
    kind,
    (x ?? this.x).clamp(0, 1),
    (y ?? this.y).clamp(0, 1),
    (scale ?? this.scale).clamp(minScale, maxScale),
  );

  static const minScale = .5;
  static const maxScale = 2.5;

  List<Object> toJson() => [kind, _round(x), _round(y), _round(scale)];
}

double _round(double v) => (v * 1000).roundToDouble() / 1000;

class SceneWork extends Work {
  const SceneWork({
    required super.id,
    required this.background,
    required this.stickers,
  });

  final int background;
  final List<Sticker> stickers;

  @override
  Map<String, Object?> toJson() => {
    'id': id,
    'tipo': 'escena',
    'fondo': background,
    'cosas': [for (final s in stickers) s.toJson()],
  };
}

/// Línea del dibujo libre. [points] es x0, y0, x1, y1... en milésimas del
/// ancho del lienzo. El color [rainbow] es el arcoíris.
@immutable
class DrawnLine {
  const DrawnLine(this.color, this.width, this.points);

  factory DrawnLine.fromJson(List<dynamic> j) => DrawnLine(
    j[0] as int,
    j[1] as int,
    [for (final p in j[2] as List) p as int],
  );

  static const rainbow = -1;

  final int color;

  /// Grosor, en milésimas del ancho.
  final int width;
  final List<int> points;

  List<Object> toJson() => [color, width, points];
}

class DrawingWork extends Work {
  const DrawingWork({required super.id, required this.lines});

  final List<DrawnLine> lines;

  @override
  Map<String, Object?> toJson() => {
    'id': id,
    'tipo': 'dibujo',
    'trazos': [for (final l in lines) l.toJson()],
  };
}

/// Figura para colorear: el color elegido de cada parte (null = sin pintar).
class PaintWork extends Work {
  const PaintWork({
    required super.id,
    required this.picture,
    required this.colors,
  });

  final int picture;
  final List<int?> colors;

  @override
  Map<String, Object?> toJson() => {
    'id': id,
    'tipo': 'colorear',
    'figura': picture,
    'colores': colors,
  };
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:silabilandia/core/figura/figura_3d.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';

/// La figura animada de un nivel (Mono en M, Pato en P...). Son 5 capas SVG
/// apiladas (`assets/figuras/<nivel>/<capa>.svg`) que se animan por separado.
/// Si el nivel no tiene SVG no se dibuja nada; con "reducir movimiento" queda
/// quieta. Los niveles de [kNiveles3d] usan en su lugar el personaje 3D
/// ([Figura3d]) y dejan los SVG de respaldo.
class LevelFigure extends StatelessWidget {
  const LevelFigure({
    required this.levelId,
    required this.estado,
    this.size = 72,
    this.etiqueta = 'Figura del nivel',
    this.en3d = true,
    super.key,
  });

  final String levelId;
  final FiguraEstado estado;
  final double size;

  /// Lo que lee el lector de pantalla (el nombre de la figura).
  final String etiqueta;

  /// En falso se ven siempre los dibujos SVG originales.
  final bool en3d;

  // Hombros, en la alineación de -1 a 1 de cada capa (30,60 y 70,60 de 100).
  static const _hombroIzq = Alignment(-0.4, 0.2);
  static const _hombroDer = Alignment(0.4, 0.2);

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    Widget capa(String nombre) {
      final svg = SvgPicture.asset(
        'assets/figuras/$levelId/$nombre.svg',
        width: size,
        height: size,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
      );
      return reduce ? svg : _animada(nombre, svg);
    }

    final capas = SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          for (final n in const [
            'cuerpo',
            'brazo_izq',
            'brazo_der',
            'cabeza',
            'ojos',
          ])
            capa(n),
        ],
      ),
    );
    return Semantics(
      label: etiqueta,
      excludeSemantics: true,
      child: en3d && kNiveles3d.contains(levelId)
          ? Figura3d(
              levelId: levelId,
              estado: estado,
              size: size,
              respaldo: capas,
            )
          : capas,
    );
  }

  Widget _animada(String nombre, Widget w) {
    final k = ValueKey('$nombre-${estado.name}');
    final salto = size * 0.12;
    final esBrazo = nombre.startsWith('brazo');
    final izq = nombre == 'brazo_izq';
    switch (estado) {
      case FiguraEstado.saludo:
        if (nombre != 'brazo_der') return w;
        return w
            .animate(key: k, onPlay: (c) => c.repeat(reverse: true, count: 6))
            .rotate(
              begin: -0.12,
              end: -0.3,
              alignment: _hombroDer,
              duration: 200.ms,
            );
      case FiguraEstado.reposo:
        if (nombre == 'ojos') {
          return w
              .animate(key: k, onPlay: (c) => c.repeat())
              .scaleY(begin: 1, end: 1, duration: 3800.ms)
              .then()
              .scaleY(begin: 1, end: 0.1, duration: 100.ms)
              .then()
              .scaleY(begin: 0.1, end: 1, duration: 100.ms);
        }
        if (esBrazo) return w;
        return w
            .animate(key: k, onPlay: (c) => c.repeat(reverse: true))
            .moveY(begin: 0, end: -size * 0.03, duration: 1200.ms);
      case FiguraEstado.acierto:
        var a = w
            .animate(key: k)
            .moveY(
              begin: 0,
              end: -salto,
              duration: 450.ms,
              curve: Curves.easeOut,
            )
            .then()
            .moveY(
              begin: 0,
              end: salto,
              duration: 450.ms,
              curve: Curves.easeIn,
            );
        if (esBrazo) {
          a = a.rotate(
            begin: 0,
            end: izq ? 0.3 : -0.3,
            alignment: izq ? _hombroIzq : _hombroDer,
            duration: 450.ms,
          );
        }
        return a;
      case FiguraEstado.animo:
        if (nombre == 'cabeza' || nombre == 'ojos') {
          return w
              .animate(key: k)
              .rotate(begin: 0, end: 0.03, duration: 400.ms)
              .then(delay: 400.ms)
              .rotate(begin: 0, end: -0.03, duration: 400.ms);
        }
        if (nombre == 'brazo_der') {
          return w
              .animate(key: k)
              .rotate(
                begin: 0,
                end: -0.3,
                alignment: _hombroDer,
                duration: 400.ms,
              )
              .then(delay: 400.ms)
              .rotate(
                begin: 0,
                end: 0.3,
                alignment: _hombroDer,
                duration: 400.ms,
              );
        }
        return w;
      case FiguraEstado.fiesta:
        var a = w.animate(key: k);
        for (var i = 0; i < 3; i++) {
          a = a
              .moveY(
                begin: 0,
                end: -salto,
                duration: 400.ms,
                curve: Curves.easeOut,
              )
              .then()
              .moveY(
                begin: 0,
                end: salto,
                duration: 400.ms,
                curve: Curves.easeIn,
              )
              .then();
        }
        if (esBrazo) {
          a = a.rotate(
            begin: 0,
            end: izq ? 0.4 : -0.4,
            alignment: izq ? _hombroIzq : _hombroDer,
            duration: 600.ms,
          );
        }
        return a;
    }
  }
}

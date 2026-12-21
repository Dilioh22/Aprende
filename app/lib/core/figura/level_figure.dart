import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';

/// Figura animada de un nivel: un personaje propio (Oso, Mono, Pato…) que
/// acompaña al niño durante la lección.
///
/// Se dibuja con cinco SVG apilados (`assets/figuras/<nivel>/<parte>.svg`,
/// todos con `viewBox="0 0 200 200"`) y cada parte se mueve por separado. El
/// contrato de los archivos está en `.claude/agents/animacion.md`.
///
/// Al aparecer saluda una vez; después sigue el [estado] que le pasen. Con
/// "reducir movimiento" activado queda quieta.
class LevelFigure extends StatefulWidget {
  const LevelFigure({
    required this.levelId,
    required this.nombre,
    this.estado = FiguraEstado.reposo,
    this.size = 80,
    this.onTap,
    super.key,
  });

  /// Partes en orden de dibujo (de atrás hacia adelante).
  static const parts = ['cuerpo', 'brazo_izq', 'brazo_der', 'cabeza', 'ojos'];

  static String assetOf(String levelId, String part) =>
      'assets/figuras/$levelId/$part.svg';

  final String levelId;
  final String nombre;
  final FiguraEstado estado;
  final double size;

  /// Al tocarla (por ejemplo, para que diga su saludo).
  final VoidCallback? onTap;

  @override
  State<LevelFigure> createState() => _LevelFigureState();
}

class _LevelFigureState extends State<LevelFigure> {
  /// Saluda al aparecer hasta que termina la animación del saludo.
  bool _greeting = true;

  FiguraEstado get _shown => _greeting && widget.estado == FiguraEstado.reposo
      ? FiguraEstado.saludo
      : widget.estado;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final estado = _shown;
    final motion = _Motion.of(estado);

    Widget figure;
    if (reduce) {
      figure = _frame(const _Pose());
    } else {
      figure = Animate(
        key: ValueKey(estado),
        onPlay: (c) {
          if (motion.loop) unawaited(c.repeat());
        },
        onComplete: (_) {
          if (estado == FiguraEstado.saludo && mounted) {
            setState(() => _greeting = false);
          }
        },
        effects: [
          CustomEffect(
            duration: motion.duration,
            builder: (_, t, _) => _frame(motion.pose(t, widget.size)),
          ),
        ],
      );
    }

    return Semantics(
      key: ValueKey('level-figure-${widget.levelId}-${estado.name}'),
      label: 'Figura del nivel: ${widget.nombre}',
      button: widget.onTap != null,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.square(dimension: widget.size, child: figure),
      ),
    );
  }

  Widget _part(String part) => SvgPicture.asset(
    LevelFigure.assetOf(widget.levelId, part),
    width: widget.size,
    height: widget.size,
  );

  Widget _frame(_Pose pose) => Transform.translate(
    offset: Offset(0, pose.dy),
    child: Stack(
      children: [
        _part('cuerpo'),
        Transform.rotate(
          angle: pose.armLeft,
          alignment: _pivot(66, 124),
          child: _part('brazo_izq'),
        ),
        Transform.rotate(
          angle: pose.armRight,
          alignment: _pivot(134, 124),
          child: _part('brazo_der'),
        ),
        Transform.rotate(
          angle: pose.head,
          alignment: _pivot(100, 112),
          child: Stack(
            children: [
              _part('cabeza'),
              Transform(
                alignment: _pivot(100, 76),
                transform: Matrix4.diagonal3Values(1, pose.eyes, 1),
                child: _part('ojos'),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  /// Punto (en el viewBox 200×200) como alineación de Flutter.
  static Alignment _pivot(double x, double y) =>
      Alignment(x / 100 - 1, y / 100 - 1);
}

/// Posición de las partes en un instante.
@immutable
class _Pose {
  const _Pose({
    this.dy = 0,
    this.head = 0,
    this.armLeft = 0,
    this.armRight = 0,
    this.eyes = 1,
  });

  /// Desplazamiento vertical de toda la figura (negativo = arriba).
  final double dy;

  /// Giros en radianes (positivo = horario).
  final double head;
  final double armLeft;
  final double armRight;

  /// Escala vertical de los ojos (1 = abiertos, ~0 = parpadeo).
  final double eyes;
}

/// Movimiento de cada estado. `t` va de 0 a 1 en cada vuelta.
@immutable
class _Motion {
  const _Motion(this.duration, {required this.loop, required this.pose});

  factory _Motion.of(FiguraEstado estado) => switch (estado) {
    // Dos saludos con el brazo derecho en alto.
    FiguraEstado.saludo => _Motion(
      2400.ms,
      loop: false,
      pose: (t, s) {
        final lift =
            _ease(math.min(1, t * 5)) * _ease(math.min(1, (1 - t) * 5));
        return _Pose(
          dy: -s * 0.03 * math.sin(math.pi * 4 * t).abs(),
          head: 0.08 * math.sin(math.pi * 4 * t),
          armRight: -lift * (2 + 0.35 * math.sin(math.pi * 8 * t)),
        );
      },
    ),
    // Respira; parpadea una vez por vuelta (menos de 1 vez por segundo).
    FiguraEstado.reposo => _Motion(
      1800.ms,
      loop: true,
      pose: (t, s) => _Pose(
        dy: -s * 0.02 * (1 - math.cos(2 * math.pi * t)) / 2,
        eyes: t > 0.9 && t < 0.96 ? 0.1 : 1,
      ),
    ),
    // Un salto con los dos brazos arriba (menos de 1,5 s).
    FiguraEstado.acierto => _Motion(
      700.ms,
      loop: false,
      pose: (t, s) {
        final up = math.sin(math.pi * t);
        return _Pose(dy: -s * 0.16 * up, armLeft: 2 * up, armRight: -2 * up);
      },
    ),
    // Inclina la cabeza y levanta un brazo para animar (menos de 1,5 s).
    FiguraEstado.animo => _Motion(
      700.ms,
      loop: false,
      pose: (t, s) {
        final up = math.sin(math.pi * t);
        return _Pose(head: 0.15 * up, armRight: -1.3 * up);
      },
    ),
    // Baile: saltitos y brazos arriba.
    FiguraEstado.fiesta => _Motion(
      1000.ms,
      loop: true,
      pose: (t, s) {
        final beat = math.sin(2 * math.pi * t);
        return _Pose(
          dy: -s * 0.1 * beat.abs(),
          head: 0.1 * beat,
          armLeft: 1.8 + 0.3 * beat,
          armRight: -1.8 + 0.3 * beat,
        );
      },
    ),
  };

  final Duration duration;
  final bool loop;
  final _Pose Function(double t, double size) pose;

  static double _ease(double x) => Curves.easeOut.transform(x.clamp(0, 1));
}

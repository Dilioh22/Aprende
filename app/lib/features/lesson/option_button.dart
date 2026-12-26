import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';

enum OptionState { idle, right, wrong, hint, used }

/// Botón de respuesta grande y con relieve (clase `.opt` del prototipo HTML):
/// `right` hace "pop", `wrong` "shake", `hint` late y `used` queda atenuado.
class OptionButton extends StatefulWidget {
  const OptionButton({
    required this.label,
    required this.onTap,
    this.state = OptionState.idle,
    this.color,
    this.fontSize = 30,
    this.semanticLabel,
    this.letters = false,
    super.key,
  });

  final String label;

  /// Lo que dice el lector de pantalla (por defecto, [label]); útil cuando el
  /// texto es un emoji (🧽 → "Borrar").
  final String? semanticLabel;

  /// La etiqueta es algo que el niño lee (sílaba o palabra): se muestra con su
  /// tipo de letra.
  final bool letters;
  final VoidCallback? onTap;
  final OptionState state;

  /// Fondo base en `idle`/`hint`; con color el texto es blanco con sombra.
  final Color? color;
  final double fontSize;

  @override
  State<OptionButton> createState() => _OptionButtonState();
}

class _OptionButtonState extends State<OptionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void didUpdateWidget(OptionButton old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) _play();
  }

  void _play() {
    _ctrl.stop();
    _ctrl.value = 0;
    if (MediaQuery.disableAnimationsOf(context)) return;
    switch (widget.state) {
      case OptionState.right:
        _ctrl.duration = const Duration(milliseconds: 500);
        unawaited(_ctrl.forward());
      case OptionState.wrong:
        _ctrl.duration = const Duration(milliseconds: 450);
        unawaited(_ctrl.forward());
      case OptionState.hint:
        _ctrl.duration = const Duration(milliseconds: 700);
        unawaited(_ctrl.repeat(count: 3));
      case OptionState.idle:
      case OptionState.used:
        break;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final tinted = widget.color != null;
    final bg = switch (state) {
      OptionState.right => Tokens.success,
      OptionState.wrong => Tokens.danger,
      _ => widget.color ?? Tokens.white,
    };
    final light =
        tinted || state == OptionState.right || state == OptionState.wrong;
    final fg = light ? Tokens.onColor(bg) : Tokens.ink;
    final onTap = state == OptionState.used ? null : widget.onTap;

    final style = TextStyle(
      fontSize: widget.fontSize,
      fontWeight: FontWeight.bold,
      color: fg,
      shadows: light && tinted && fg == Tokens.white
          ? const [
              Tokens.textShadow,
            ]
          : null,
    );
    final button = AppTile(
      duration: const Duration(milliseconds: 150),
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      // Sin `alignment`: un Container con alignment se expande al ancho maximo
      // del padre (en un Wrap, toda la fila). Center con factores 1 centra la
      // etiqueta y deja que el boton mida lo que su texto.
      child: Stack(
        clipBehavior: Clip.none,
        // El botón mide al menos un dedo: el texto corto va en el medio.
        alignment: Alignment.center,
        children: [
          Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Letras3d(
              jugada: state,
              child: widget.letters
                  ? LetterText(widget.label, style: style)
                  : Text(widget.label, style: style),
            ),
          ),
          if (state == OptionState.right || state == OptionState.wrong)
            Positioned(
              top: -16,
              right: -16,
              child: _Mark(right: state == OptionState.right),
            ),
        ],
      ),
    );

    // Una ficha ya usada no es un botón para el lector de pantalla: su
    // palabra ya se lee en las casillas, no se anuncia dos veces.
    final used = state == OptionState.used;
    return Semantics(
      button: !used,
      label: used ? null : (widget.semanticLabel ?? widget.label),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: state == OptionState.used ? 0.25 : 1,
          child: AnimatedBuilder(
            animation: _ctrl,
            child: button,
            builder: (context, child) {
              final t = _ctrl.value;
              var scale = 1.0;
              var dx = 0.0;
              switch (state) {
                case OptionState.right:
                  scale = 1 + 0.22 * sin(pi * t);
                case OptionState.wrong:
                  dx = 10 * sin(4 * pi * t) * (1 - t);
                case OptionState.hint:
                  scale = 1 + 0.15 * sin(pi * t);
                case OptionState.idle:
                case OptionState.used:
                  break;
              }
              return Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.scale(scale: scale, child: child),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Insignia ✔ / ✖: el resultado no depende solo del color.
class _Mark extends StatelessWidget {
  const _Mark({required this.right});

  final bool right;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Tokens.white,
      shape: BoxShape.circle,
      border: Border.all(
        color: right ? Tokens.success : Tokens.danger,
        width: 3,
      ),
    ),
    child: SizedBox(
      width: 30,
      height: 30,
      child: Center(
        child: Text(
          right ? '✔' : '✖',
          style: TextStyle(
            fontSize: Tokens.fontSmall,
            fontWeight: FontWeight.bold,
            color: right ? Tokens.success : Tokens.danger,
          ),
        ),
      ),
    ),
  );
}

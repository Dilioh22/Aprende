import 'dart:async';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';

const _radius = 26.0;
const _stroke = 5.0;

/// Contenedor de borde punteado donde se van colocando fichas verdes
/// (clase `.slots` del prototipo HTML). Genérico: solo muestra textos.
class DashedSlots extends StatelessWidget {
  const DashedSlots({
    required this.placed,
    required this.placeholder,
    this.letters = false,
    this.chipFontSize = 35,
    this.chipPadding = const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    super.key,
  });

  /// Tamaño del texto y relleno de cada ficha (más chicos para frases).
  final double chipFontSize;
  final EdgeInsets chipPadding;

  final List<String> placed;

  /// Las fichas llevan el tipo de letra del niño.
  final bool letters;

  /// Texto tenue mientras no hay nada colocado.
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedBorderPainter(),
      // IntrinsicHeight: un Container con `alignment` ocuparía todo el alto
      // disponible; así mide su contenido (mínimo 96) y lo centra.
      child: IntrinsicHeight(
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(Tokens.s8),
          decoration: BoxDecoration(
            color: Tokens.amberFill,
            borderRadius: BorderRadius.circular(_radius),
          ),
          alignment: Alignment.center,
          child: placed.isEmpty
              ? Opacity(
                  opacity: 0.4,
                  child: Text(
                    placeholder,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: Tokens.fontBody,
                      fontWeight: FontWeight.bold,
                      color: Tokens.ink,
                    ),
                  ),
                )
              : Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < placed.length; i++)
                      _PopChip(
                        key: ValueKey('chip-$i'),
                        label: placed[i],
                        letters: letters,
                        fontSize: chipFontSize,
                        padding: chipPadding,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Ficha verde que aparece con una animación "pop".
class _PopChip extends StatefulWidget {
  const _PopChip({
    required this.label,
    required this.letters,
    required this.fontSize,
    required this.padding,
    super.key,
  });

  final String label;
  final bool letters;
  final double fontSize;
  final EdgeInsets padding;

  @override
  State<_PopChip> createState() => _PopChipState();
}

class _PopChipState extends State<_PopChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = 1;
    } else {
      unawaited(_ctrl.forward());
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: widget.fontSize,
      fontWeight: FontWeight.bold,
      color: Tokens.onColor(Tokens.success),
    );
    return ScaleTransition(
      scale: CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
      child: Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          color: Tokens.success,
          borderRadius: BorderRadius.circular(20),
        ),
        child: widget.letters
            ? Letras3d(child: LetterText(widget.label, style: style))
            : Text(widget.label, style: style),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(_radius)),
      );
    final paint = Paint()
      ..color = Tokens.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    const dash = 14.0;
    const gap = 9.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => false;
}

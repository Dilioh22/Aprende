import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/math/math_item.dart';

/// Objeto 3D para contar. Al aparecer (tras [delay]) y cada vez que cambia
/// [jugada] da un salto girando, y luego queda quieto. Con "reducir
/// movimiento" no salta.
class Objeto3d extends StatefulWidget {
  const Objeto3d({
    required this.item,
    required this.size,
    this.jugada,
    this.delay = Duration.zero,
    super.key,
  });

  final MathItem item;
  final double size;
  final Object? jugada;
  final Duration delay;

  @override
  State<Objeto3d> createState() => _Objeto3dState();
}

class _Objeto3dState extends State<Objeto3d>
    with SingleTickerProviderStateMixin {
  late final AnimationController _salto;
  late final ImageStreamListener _oyente = ImageStreamListener(
    _llego,
    onError: (_, _) {
      if (mounted) setState(() => _fallo = true);
    },
  );
  ImageStream? _flujo;
  ImageInfo? _hoja;
  Timer? _espera;
  bool _fallo = false;

  @override
  void initState() {
    super.initState();
    _salto = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pedir();
  }

  @override
  void didUpdateWidget(Objeto3d old) {
    super.didUpdateWidget(old);
    if (old.item != widget.item) _pedir();
    if (old.jugada != widget.jugada) _saltar();
  }

  /// Las hojas repetidas salen de la memoria de imágenes de Flutter.
  void _pedir() {
    final flujo = AssetImage(
      widget.item.asset,
    ).resolve(createLocalImageConfiguration(context));
    if (flujo.key == _flujo?.key) return;
    _flujo?.removeListener(_oyente);
    _flujo = flujo..addListener(_oyente);
  }

  void _llego(ImageInfo hoja, bool _) {
    final primera = _hoja == null;
    _hoja?.dispose();
    setState(() {
      _hoja = hoja;
      _fallo = false;
    });
    if (primera) _espera = Timer(widget.delay, _saltar);
  }

  void _saltar() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    unawaited(_salto.forward(from: 0));
  }

  @override
  void dispose() {
    _espera?.cancel();
    _flujo?.removeListener(_oyente);
    _hoja?.dispose();
    _salto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hoja = _hoja;
    return SizedBox.square(
      dimension: widget.size,
      child: _fallo
          // Sin dibujo todavía se puede contar.
          ? const DecoratedBox(
              decoration: BoxDecoration(
                color: Tokens.accent,
                shape: BoxShape.circle,
              ),
            )
          : hoja == null
          ? null
          : CustomPaint(painter: _Pintor(hoja.image, _salto)),
    );
  }
}

class _Pintor extends CustomPainter {
  _Pintor(this.hoja, this.salto) : super(repaint: salto);

  final ui.Image hoja;
  final Animation<double> salto;

  static const _columnas = 4;
  static const _filas = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final t = salto.value;
    final alto = sin(pi * t);
    final cuadro = (t * _columnas * _filas).floor() % (_columnas * _filas);
    final w = hoja.width / _columnas;
    final h = hoja.height / _filas;
    // La sombra se achica cuando el objeto está en el aire.
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height * .95),
          width: size.width * (.62 - .2 * alto),
          height: size.height * .09,
        ),
        Paint()..color = Tokens.ink.withValues(alpha: .16 - .07 * alto),
      )
      ..drawImageRect(
        hoja,
        Rect.fromLTWH(
          (cuadro % _columnas) * w,
          (cuadro ~/ _columnas) * h,
          w,
          h,
        ),
        Offset(0, -size.height * .18 * alto) & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
  }

  @override
  bool shouldRepaint(_Pintor old) => old.hoja != hoja;
}

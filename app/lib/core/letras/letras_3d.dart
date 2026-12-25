import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Letras y signos con versión 3D. Salen de `tools/gen_figuras_3d/letras.mjs`.
const String kLetras3d =
    'abcdefghijklmnopqrstuvwxyzñáéíóúü'
    'ABCDEFGHIJKLMNOPQRSTUVWXYZÑÁÉÍÓÚÜ'
    '.,¡!¿?'
    '0123456789+−×÷=';

/// Hoja con los cuadros de la [letra].
String rutaLetra3d(String letra) {
  final codigo = letra.codeUnitAt(0).toRadixString(16).padLeft(4, '0');
  return 'assets/letras/u$codigo.webp';
}

/// Da volumen y movimiento a las letras de un [Text].
///
/// El texto sigue ahí (mide, se lee y se anuncia igual), pero sobre él se
/// pintan las letras 3D, con el mismo color, sitio y tamaño. Al aparecer, y
/// cada vez que cambia [jugada] (salvo a `false`), dan un saltito y quedan
/// quietas de frente. Si hay signos sin versión 3D ("▶", "🧽") o falta alguna
/// hoja, se ve el texto.
///
/// La cursiva va unida, así que no se puede armar letra por letra: se deja el
/// texto, con relieve, y salta la palabra entera.
class Letras3d extends StatefulWidget {
  const Letras3d({required this.child, this.jugada, super.key});

  final Widget child;
  final Object? jugada;

  @override
  State<Letras3d> createState() => Letras3dState();
}

@visibleForTesting
class Letras3dState extends State<Letras3d>
    with SingleTickerProviderStateMixin {
  static const _salto = Duration(milliseconds: 800);
  static const _entreLetras = Duration(milliseconds: 90);

  final GlobalKey _texto = GlobalKey();
  late final AnimationController _ctrl;
  Map<String, ui.Image> _hojas = {};
  String _escrito = '';
  bool _cursiva = false;
  int _turno = 0;

  @visibleForTesting
  bool get listo => _hojas.isNotEmpty || _cursiva;

  @visibleForTesting
  bool get enMovimiento => _ctrl.isAnimating;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, value: 1);
    _revisar();
  }

  @override
  void didUpdateWidget(Letras3d oldWidget) {
    super.didUpdateWidget(oldWidget);
    _revisar();
    if (oldWidget.jugada != widget.jugada && widget.jugada != false) {
      _saltar();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _ctrl.value = 1;
  }

  @override
  void dispose() {
    _turno++;
    _ctrl.dispose();
    _soltar();
    super.dispose();
  }

  void _soltar() {
    for (final h in _hojas.values) {
      h.dispose();
    }
    _hojas = {};
  }

  /// El texto ya está montado después del primer cuadro.
  void _revisar() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final texto = _parrafo(_texto)?.text;
    final escrito = texto?.toPlainText() ?? '';
    final cursiva = texto?.style?.fontFamily == kCursiveFontFamily;
    if (escrito == _escrito && cursiva == _cursiva) return;
    _cursiva = cursiva;
    unawaited(_cargar(escrito));
  });

  Future<void> _cargar(String escrito) async {
    _escrito = escrito;
    final turno = ++_turno;
    final letras = escrito.replaceAll(' ', '').split('').toSet();
    final hojas = <String, ui.Image>{};
    if (!_cursiva && letras.every(kLetras3d.contains)) {
      final bundle = DefaultAssetBundle.of(context);
      final todas = await Future.wait([
        for (final l in letras) _Hojas.pedir(bundle, l),
      ]);
      for (final (i, l) in letras.indexed) {
        final hoja = todas[i];
        if (hoja != null) hojas[l] = hoja;
      }
    }
    if (turno != _turno || hojas.length != letras.length) {
      for (final h in hojas.values) {
        h.dispose();
      }
      if (turno != _turno) return;
      hojas.clear();
    }
    setState(() {
      _soltar();
      _hojas = hojas;
    });
    _saltar();
  }

  void _saltar() {
    if (!listo || MediaQuery.disableAnimationsOf(context)) return;
    _ctrl.duration = _cursiva
        ? _salto
        : _salto + _entreLetras * (_escrito.length - 1);
    unawaited(_ctrl.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, child) => FractionalTranslation(
      translation: Offset(0, _cursiva ? -.16 * _altura(_ctrl.value) : 0),
      child: child,
    ),
    child: CustomPaint(
      painter: _cursiva ? _Relieve(_texto) : null,
      foregroundPainter: _hojas.isEmpty ? null : _Pintor(_texto, _hojas, _ctrl),
      child: Opacity(
        opacity: _hojas.isEmpty ? 1 : 0,
        alwaysIncludeSemantics: true,
        child: KeyedSubtree(key: _texto, child: widget.child),
      ),
    ),
  );
}

/// Las hojas usadas hace poco, para no abrirlas en cada pantalla.
abstract final class _Hojas {
  static const _maximo = 24; // Cada una ocupa 1.2 MB abierta.
  static final LinkedHashMap<String, Future<ui.Image?>> _guardadas =
      LinkedHashMap();

  /// Copia de la hoja de [letra] (quien la pide la suelta), o null si falla.
  static Future<ui.Image?> pedir(AssetBundle bundle, String letra) async {
    final hoja = _guardadas.remove(letra) ?? _abrir(bundle, letra);
    _guardadas[letra] = hoja;
    final copia = (await hoja)?.clone();
    if (copia == null && identical(_guardadas[letra], hoja)) {
      unawaited(_guardadas.remove(letra)); // Se intentará otra vez.
    }
    while (_guardadas.length > _maximo) {
      final vieja = _guardadas.remove(_guardadas.keys.first);
      // Después de que la copien quienes ya la esperaban.
      unawaited(
        vieja?.then((h) => Future<void>(() => h?.dispose())),
      );
    }
    return copia;
  }

  static Future<ui.Image?> _abrir(AssetBundle bundle, String letra) async {
    final ruta = rutaLetra3d(letra);
    try {
      final datos = await bundle.load(ruta);
      final codec = await ui.instantiateImageCodec(
        datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes),
      );
      final cuadro = await codec.getNextFrame();
      codec.dispose();
      return cuadro.image;
    } on Object catch (e) {
      debugPrint('No se pudo abrir $ruta: $e');
      return null;
    }
  }
}

/// Un salto y un rebote pequeño, con los pies en la línea ([t] de 0 a 1).
double _altura(double t) =>
    t < .6 ? sin(pi * t / .6) : .22 * sin(pi * (t - .6) / .4);

RenderParagraph? _parrafo(GlobalKey texto) {
  RenderParagraph? hallado;
  void busca(RenderObject o) {
    if (hallado != null) return;
    if (o is RenderParagraph) {
      hallado = o;
    } else {
      o.visitChildren(busca);
    }
  }

  final raiz = texto.currentContext?.findRenderObject();
  if (raiz != null) busca(raiz);
  return hallado;
}

class _Pintor extends CustomPainter {
  _Pintor(this.texto, this.hojas, this.avance) : super(repaint: avance);

  final GlobalKey texto;
  final Map<String, ui.Image> hojas;
  final AnimationController avance;

  static const _columnas = 4;
  static const _filas = 3;

  /// Lado del cuadro y altura de su centro sobre la línea base, en "em".
  static const _lado = 1.5;
  static const _centro = 0.30;

  /// Parte de la altura de Nunito que queda sobre la línea base.
  static const _ascenso = 1.011 / 1.364;

  @override
  void paint(Canvas canvas, Size size) {
    final parrafo = _parrafo(texto);
    if (parrafo == null || !parrafo.hasSize) return;
    final origen = MatrixUtils.transformPoint(
      parrafo.getTransformTo(texto.currentContext!.findRenderObject()),
      Offset.zero,
    );
    final ms = avance.value * (avance.duration?.inMilliseconds ?? 0);
    var i = 0;
    parrafo.text.visitChildren((tramo) {
      if (tramo is! TextSpan || tramo.text == null) return true;
      // El estilo de un tramo hereda del texto completo.
      final base = parrafo.text.style;
      final estilo = base?.merge(tramo.style) ?? tramo.style;
      final color = estilo?.color ?? Tokens.ink;
      final em = parrafo.textScaler.scale(estilo?.fontSize ?? 14);
      for (final letra in tramo.text!.split('')) {
        final n = i++;
        final hoja = hojas[letra];
        if (hoja == null) continue;
        final cajas = parrafo.getBoxesForSelection(
          TextSelection(baseOffset: n, extentOffset: n + 1),
        );
        if (cajas.isEmpty) continue;
        final caja = cajas.first.toRect().shift(origen);
        final t = avance.isCompleted
            ? 1.0
            : ((ms - n * Letras3dState._entreLetras.inMilliseconds) /
                      Letras3dState._salto.inMilliseconds)
                  .clamp(0.0, 1.0);
        _letra(
          canvas,
          hoja,
          Offset(caja.center.dx, caja.top + caja.height * _ascenso),
          em,
          color,
          t,
        );
      }
      return true;
    });
  }

  void _letra(
    Canvas canvas,
    ui.Image hoja,
    Offset pie,
    double em,
    Color color,
    double t,
  ) {
    const total = _columnas * _filas;
    final cuadro = (t * total).round() % total;
    final alto = _altura(t);
    final aplaste =
        1 + .14 * sin(pi * min(1, t / .6)) - .16 * exp(-pow((t - .6) / .07, 2));
    final w = hoja.width / _columnas;
    final h = hoja.height / _filas;
    // El gris 0.6 de la hoja es el color del texto; más claro es brillo y más
    // oscuro es sombra.
    double canal(double c) => 255 * (c - .6);
    canvas
      ..save()
      ..translate(pie.dx, pie.dy - .26 * em * alto)
      ..scale(1 / sqrt(aplaste), aplaste)
      ..drawImageRect(
        hoja,
        Rect.fromLTWH(
          (cuadro % _columnas) * w,
          (cuadro ~/ _columnas) * h,
          w,
          h,
        ),
        Rect.fromCenter(
          center: Offset(0, -_centro * em),
          width: _lado * em,
          height: _lado * em,
        ),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.matrix([
            1, 0, 0, 0, canal(color.r), //
            0, 1, 0, 0, canal(color.g),
            0, 0, 1, 0, canal(color.b),
            0, 0, 0, color.a, 0,
          ]),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_Pintor old) => true;
}

/// Grosor de la cursiva: el mismo texto, repetido detrás hacia abajo y a la
/// derecha en un tono más oscuro, y un filo de luz del otro lado.
class _Relieve extends CustomPainter {
  _Relieve(this.texto);

  final GlobalKey texto;

  static const _capas = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final parrafo = _parrafo(texto);
    if (parrafo == null || !parrafo.hasSize) return;
    final origen = MatrixUtils.transformPoint(
      parrafo.getTransformTo(texto.currentContext!.findRenderObject()),
      Offset.zero,
    );
    final em = parrafo.textScaler.scale(parrafo.text.style?.fontSize ?? 14);
    void copia(Color Function(Color) tono, Iterable<double> pasos) {
      final pintor = TextPainter(
        text: _tenir(parrafo.text, null, tono),
        textAlign: parrafo.textAlign,
        textDirection: parrafo.textDirection,
        textScaler: parrafo.textScaler,
        maxLines: parrafo.maxLines,
        strutStyle: parrafo.strutStyle,
        textWidthBasis: parrafo.textWidthBasis,
        textHeightBehavior: parrafo.textHeightBehavior,
      )..layout(minWidth: parrafo.size.width, maxWidth: parrafo.size.width);
      for (final paso in pasos) {
        pintor.paint(canvas, origen + Offset(paso * .6, paso) * em);
      }
      pintor.dispose();
    }

    copia(
      (c) => Color.lerp(c, Tokens.ink, .55)!,
      [for (var i = _capas; i > 0; i--) i * .014],
    );
    copia((c) => Color.lerp(c, Tokens.white, .35)!, const [-.008]);
  }

  static InlineSpan _tenir(
    InlineSpan tramo,
    Color? heredado,
    Color Function(Color) tono,
  ) {
    if (tramo is! TextSpan) return tramo;
    final color = tramo.style?.color ?? heredado;
    return TextSpan(
      text: tramo.text,
      style: (tramo.style ?? const TextStyle()).copyWith(
        color: color == null ? null : tono(color),
        shadows: const [],
      ),
      children: [
        for (final hijo in tramo.children ?? const <InlineSpan>[])
          _tenir(hijo, color, tono),
      ],
    );
  }

  @override
  bool shouldRepaint(_Relieve old) => true;
}

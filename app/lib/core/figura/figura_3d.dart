import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';

/// Niveles cuya figura tiene aspecto 3D. Sus clips salen de
/// `tools/gen_figuras_3d`.
const Set<String> kNiveles3d = {
  'v', 'm', 'p', 's', 'l', 'n', 't', 'd', 'r', 'c', 'ñ', 'vv', 'b', 'g', //
  'y', 'f', 'h', 'z', 'll', 'gu', 'ce', 'ch', 'qu', 'ge', 'es', 'an', 'ar',
  'al', 'ez', 'em', 'ey', 'xi', 'oc', 'pl', 'cl', 'bl', 'gl', 'fl', 'pr',
  'tr', 'gr', 'dr', 'cr', 'br', 'fr',
};

/// Personaje 3D ya animado: un WebP por estado en `assets/figuras/<nivel>/`.
///
/// El reposo se repite. Los demás clips se ven una vez y vuelven al reposo;
/// todos empiezan y acaban en la misma pose. Con "reducir movimiento" se ve un
/// solo cuadro quieto. Si un clip no se puede abrir se muestra [respaldo].
class Figura3d extends StatefulWidget {
  const Figura3d({
    required this.levelId,
    required this.estado,
    required this.size,
    required this.respaldo,
    super.key,
  });

  final String levelId;
  final FiguraEstado estado;
  final double size;
  final Widget respaldo;

  /// El cuadro deja aire para los saltos y los brazos: se pinta más grande
  /// que [size] para que el personaje mida lo mismo que las figuras 2D.
  static const double escala = 1.3;

  @override
  State<Figura3d> createState() => Figura3dState();
}

@visibleForTesting
class Figura3dState extends State<Figura3d>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.Codec? _codec;
  ui.Image? _imagen;

  /// Siguiente cuadro, ya descomprimido.
  ui.FrameInfo? _siguiente;
  bool _pidiendo = false;
  int _cuadro = 0;
  Duration _ahora = Duration.zero;
  Duration _vence = Duration.zero;

  /// Clip en pantalla.
  FiguraEstado? _clip;

  /// Sube con cada cambio de clip, para descartar cuadros del anterior.
  int _turno = 0;
  bool _fallo = false;
  bool? _quieta;

  @visibleForTesting
  FiguraEstado? get clip => _clip;

  @visibleForTesting
  bool get tieneImagen => _imagen != null;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final quieta = MediaQuery.disableAnimationsOf(context);
    if (quieta == _quieta) return;
    _quieta = quieta;
    unawaited(_abrir(quieta ? FiguraEstado.reposo : widget.estado));
  }

  @override
  void didUpdateWidget(Figura3d oldWidget) {
    super.didUpdateWidget(oldWidget);
    final otroNivel = oldWidget.levelId != widget.levelId;
    if (!otroNivel && oldWidget.estado == widget.estado) return;
    if (_quieta! && !otroNivel) return;
    // Volver al reposo no corta un salto a la mitad: el clip termina y sigue
    // solo con el reposo.
    if (!otroNivel && widget.estado == FiguraEstado.reposo) return;
    unawaited(_abrir(_quieta! ? FiguraEstado.reposo : widget.estado));
  }

  @override
  void dispose() {
    _turno++;
    _ticker.dispose();
    _soltarClip();
    _imagen?.dispose();
    super.dispose();
  }

  void _soltarClip() {
    _siguiente?.image.dispose();
    _siguiente = null;
    _codec?.dispose();
    _codec = null;
  }

  Future<void> _abrir(FiguraEstado estado) async {
    final turno = ++_turno;
    _clip = estado;
    final ruta = 'assets/figuras/${widget.levelId}/${estado.name}.webp';
    try {
      final datos = await DefaultAssetBundle.of(context).load(ruta);
      final codec = await ui.instantiateImageCodec(
        datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes),
      );
      if (turno != _turno) return codec.dispose();
      final primero = await codec.getNextFrame();
      if (turno != _turno) {
        primero.image.dispose();
        return codec.dispose();
      }
      // El clip anterior sigue en pantalla hasta aquí: no hay parpadeo.
      _soltarClip();
      _codec = codec;
      _cuadro = 0;
      _pidiendo = false;
      _mostrar(primero);
      if (_quieta!) {
        _ticker.stop();
        return;
      }
      _vence = _ahora + primero.duration;
      if (!_ticker.isActive) {
        _vence = primero.duration;
        unawaited(_ticker.start());
      }
      unawaited(_pedir());
    } on Object catch (e) {
      if (turno != _turno) return;
      debugPrint('No se pudo abrir $ruta: $e');
      _ticker.stop();
      setState(() => _fallo = true);
    }
  }

  void _mostrar(ui.FrameInfo cuadro) {
    final vieja = _imagen;
    setState(() {
      _fallo = false;
      _imagen = cuadro.image;
    });
    vieja?.dispose();
  }

  Future<void> _pedir() async {
    final codec = _codec;
    if (codec == null || _pidiendo || _siguiente != null) return;
    final turno = _turno;
    _pidiendo = true;
    try {
      final cuadro = await codec.getNextFrame();
      if (turno != _turno || !identical(codec, _codec)) {
        return cuadro.image.dispose();
      }
      _siguiente = cuadro;
    } on Object catch (e) {
      // Se queda en el último cuadro bueno.
      debugPrint('Cuadro 3D ilegible: $e');
      if (identical(codec, _codec)) _ticker.stop();
      return;
    }
    _pidiendo = false;
  }

  void _tic(Duration t) {
    _ahora = t;
    final codec = _codec;
    if (codec == null || t < _vence) return;
    final ultimo = _cuadro == codec.frameCount - 1;
    if (ultimo && _clip != FiguraEstado.reposo) {
      _vence = t + const Duration(days: 1); // Espera a que abra el reposo.
      unawaited(_abrir(FiguraEstado.reposo));
      return;
    }
    final cuadro = _siguiente;
    if (cuadro == null) return; // Aún se descomprime; se verá en otro tic.
    _siguiente = null;
    _cuadro = ultimo ? 0 : _cuadro + 1;
    // Si el teléfono se atrasa, sigue desde ahora en vez de correr.
    final previsto = _vence + cuadro.duration;
    _vence = previsto > t ? previsto : t + cuadro.duration;
    _mostrar(cuadro);
    unawaited(_pedir());
  }

  @override
  Widget build(BuildContext context) {
    if (_fallo) return widget.respaldo;
    final lado = widget.size * Figura3d.escala;
    return SizedBox.square(
      dimension: widget.size,
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        maxWidth: lado,
        maxHeight: lado,
        child: RawImage(
          image: _imagen,
          width: lado,
          height: lado,
        ),
      ),
    );
  }
}

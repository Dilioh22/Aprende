import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:rive/rive.dart' as rive;
import 'package:silabilandia/core/mascot/lalo_mood.dart';

/// Mascota animada. Usa Rive si existe `assets/rive/lalo.riv`; si no,
/// muestra un respaldo animado con flutter_animate.
///
/// Contrato del archivo Rive (Data Binding): el artboard por defecto tiene
/// un view model con la propiedad numérica `mood` (ver [LaloMood.riveValue]).
class LaloMascot extends StatefulWidget {
  const LaloMascot({
    super.key,
    this.mood = LaloMood.idle,
    this.size = 120,
  });

  static const riveAsset = 'assets/rive/lalo.riv';
  static const moodProperty = 'mood';

  final LaloMood mood;
  final double size;

  @override
  State<LaloMascot> createState() => _LaloMascotState();
}

class _LaloMascotState extends State<LaloMascot> {
  rive.File? _file;
  rive.RiveWidgetController? _controller;
  rive.ViewModelInstanceNumber? _moodInput;
  bool _riveFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRive());
  }

  Future<void> _loadRive() async {
    try {
      final file = await rive.File.asset(
        LaloMascot.riveAsset,
        riveFactory: rive.Factory.rive,
      );
      if (file == null) throw StateError('Archivo Rive vacío');
      if (!mounted) {
        file.dispose();
        return;
      }
      final controller = rive.RiveWidgetController(file);
      final vm = controller.dataBind(rive.DataBind.auto());
      final input = vm.number(LaloMascot.moodProperty);
      input?.value = widget.mood.riveValue.toDouble();
      setState(() {
        _file = file;
        _controller = controller;
        _moodInput = input;
      });
    } on Object {
      // Sin archivo Rive (o sin runtime nativo): se usa el respaldo.
      if (mounted) setState(() => _riveFailed = true);
    }
  }

  @override
  void didUpdateWidget(LaloMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _moodInput?.value = widget.mood.riveValue.toDouble();
    }
  }

  @override
  void dispose() {
    _moodInput?.dispose();
    _controller?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Semantics(
      label: 'Lalo, la mascota',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: controller != null && !_riveFailed
            ? rive.RiveWidget(controller: controller)
            : _Fallback(mood: widget.mood, size: widget.size),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.mood, required this.size});

  final LaloMood mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final face = Center(
      key: ValueKey(mood),
      child: Text(mood.emoji, style: TextStyle(fontSize: size * 0.7)),
    );
    if (reduce) return face;
    return face
        .animate(key: ValueKey(mood), onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: 0, end: -size * 0.06, duration: 900.ms)
        .scale(
          begin: const Offset(1, 1),
          end: const Offset(1.05, 1.05),
          duration: 900.ms,
        );
  }
}

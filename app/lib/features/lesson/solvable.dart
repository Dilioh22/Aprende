import 'dart:async';

import 'package:flutter/material.dart';

/// Pausa antes de avisar que la actividad quedó resuelta.
const kDoneDelay = Duration(milliseconds: 900);
/// Duración del destello de error.
const kWrongFlash = Duration(milliseconds: 450);

/// Resuelve la actividad una sola vez y avisa tras una pausa para celebrar.
mixin SolvableMixin<T extends StatefulWidget> on State<T> {
  bool solved = false;
  Timer? _timer;
  Timer? _flashTimer;

  /// Quita el destello de error tras una pausa (se cancela al salir).
  void flash(VoidCallback clear) {
    _flashTimer?.cancel();
    _flashTimer = Timer(kWrongFlash, () {
      if (mounted) setState(clear);
    });
  }

  void solve(VoidCallback onDone) {
    if (solved) return;
    setState(() => solved = true);
    _timer = Timer(kDoneDelay, () {
      if (mounted) onDone();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }
}

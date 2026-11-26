import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:silabilandia/core/theme/tokens.dart';

const _emojis = ['⭐', '✨', '🎉'];
const _duration = Duration(seconds: 1);

/// Lanza `count` partículas desde el centro del widget de [origin].
/// Sin efecto si las animaciones están deshabilitadas o [origin] ya no existe.
void burstConfetti(BuildContext origin, {int count = 8}) {
  if (!origin.mounted) return;
  if (MediaQuery.maybeDisableAnimationsOf(origin) ?? false) return;
  final box = origin.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return;
  final overlay = Overlay.maybeOf(origin, rootOverlay: true);
  if (overlay == null) return;
  final center = box.localToGlobal(box.size.center(Offset.zero));

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ConfettiBurst(
      center: center,
      count: count,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst({
    required this.center,
    required this.count,
    required this.onDone,
  });

  final Offset center;
  final int count;
  final VoidCallback onDone;

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: _duration);

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
    unawaited(_c.forward());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Decoración: el lector de pantalla no debe leer "⭐ ✨ 🎉".
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedBuilder(
        animation: _c,
          builder: (context, _) {
            final t = Curves.easeOut.transform(_c.value);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < widget.count; i++) _particle(i, t),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _particle(int i, double t) {
    final spread = widget.count <= 1 ? 0.5 : i / (widget.count - 1);
    final dx = (spread - 0.5) * 160 * t;
    final dy = -140 * t;
    final angle = (i.isEven ? 1 : -1) * (math.pi / 2) * t;
    return Positioned(
      left: widget.center.dx + dx - 16,
      top: widget.center.dy + dy - 16,
      child: Opacity(
        opacity: (1 - _c.value).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: angle,
          child: Text(
            _emojis[i % _emojis.length],
            style: const TextStyle(
              fontSize: Tokens.fontDisplay,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}

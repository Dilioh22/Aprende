import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';

/// Calca con el dedo la frase del [TracePad] visible: las letras desde [from]
/// hasta [to] (todas si no se indica).
Future<void> tracePhrase(WidgetTester tester, {int from = 0, int? to}) async {
  final canvas = find.byKey(const Key('trace-canvas'));
  final p = tester.widget<CustomPaint>(canvas).painter! as TracePainter;
  final box = tester.getRect(canvas);
  final targets = traceTargets(box.size, p.fontSize, p.lines, p.letters);
  for (final t in targets.sublist(from, to)) {
    for (final s in t.strokes) {
      await drawStroke(tester, s);
    }
  }
  await tester.pump();
}

/// Dibuja [points] (en coordenadas del lienzo) sin levantar el dedo.
Future<void> drawStroke(WidgetTester tester, List<Offset> points) async {
  final origin = tester.getTopLeft(find.byKey(const Key('trace-canvas')));
  final g = await tester.startGesture(origin + points.first);
  for (final o in points.skip(1)) {
    await g.moveTo(origin + o);
  }
  await g.up();
  await tester.pump();
}

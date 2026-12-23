import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';

/// Calca con el dedo la frase del [TracePad] visible: las letras desde [from]
/// hasta [to] (todas si no se indica).
Future<void> tracePhrase(WidgetTester tester, {int from = 0, int? to}) async {
  final canvas = find.byKey(const Key('trace-canvas'));
  final p = tester.widget<CustomPaint>(canvas).painter! as TracePainter;
  final box = tester.getRect(canvas);
  final targets = traceTargets(box.size, p.fontSize, p.lines);
  for (final t in targets.sublist(from, to)) {
    for (final s in t.strokes) {
      final g = await tester.startGesture(box.topLeft + s.first);
      for (final o in s.skip(1)) {
        await g.moveTo(box.topLeft + o);
      }
      await g.up();
    }
  }
  await tester.pump();
}

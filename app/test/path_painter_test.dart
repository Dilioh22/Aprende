import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/map/path_painter.dart';

void main() {
  const size = Size(40, 200);

  Future<ByteData> render(PathPainter painter) async {
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), size);
    final image = await recorder.endRecording().toImage(40, 200);
    return (await image.toByteData())!;
  }

  Color pixel(ByteData data, int x, int y) {
    final o = (y * 40 + x) * 4;
    return Color.fromARGB(
      data.getUint8(o + 3),
      data.getUint8(o),
      data.getUint8(o + 1),
      data.getUint8(o + 2),
    );
  }

  testWidgets('las marcas del tramo recorrido son verdes', (tester) async {
    // Dos tramos rectos: el primero recorrido (doneUpTo: 1), el segundo no.
    final painter = PathPainter(
      points: const [Offset(20, 20), Offset(20, 100), Offset(20, 180)],
      doneUpTo: 1,
    );
    final data = (await tester.runAsync(() => render(painter)))!;

    // Primera marca de cada tramo (la línea de puntos empieza en el nodo).
    final walked = pixel(data, 20, 20);
    final pending = pixel(data, 20, 116);
    expect(walked.g, greaterThan(walked.r + 0.2)); // verde
    expect(pending.r, greaterThan(0.95)); // blanco
    expect(pending.g, greaterThan(0.95));
    expect(pending.b, greaterThan(0.95));
    // Entre marcas se ve la arena clara del camino.
    final gap = pixel(data, 20, 28);
    expect(gap.r, greaterThan(0.9));
    expect(gap.b, lessThan(0.85));
  });

  test('shouldRepaint detecta cambios de puntos y de progreso', () {
    final a = PathPainter(points: const [Offset.zero], doneUpTo: 0);
    expect(
      a.shouldRepaint(PathPainter(points: const [Offset.zero], doneUpTo: 0)),
      isFalse,
    );
    expect(
      a.shouldRepaint(PathPainter(points: const [Offset.zero], doneUpTo: 1)),
      isTrue,
    );
    expect(
      a.shouldRepaint(PathPainter(points: const [Offset(1, 0)], doneUpTo: 0)),
      isTrue,
    );
  });
}

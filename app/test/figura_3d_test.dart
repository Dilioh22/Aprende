import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_3d.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';

Widget _app(Widget child, {bool reducir = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reducir),
    child: Scaffold(body: Center(child: child)),
  ),
);

Figura3dState _estado(WidgetTester tester) =>
    tester.state<Figura3dState>(find.byType(Figura3d));

/// Deja pasar tiempo real (para descomprimir) y tiempo de la animación.
Future<void> _avanza(
  WidgetTester tester,
  bool Function() listo, {
  int maximo = 150,
}) async {
  for (var i = 0; i < maximo && !listo(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
  expect(listo(), isTrue);
}

void main() {
  for (final id in kNiveles3d) {
    testWidgets('el nivel $id muestra su personaje 3D', (tester) async {
      await tester.pumpWidget(
        _app(LevelFigure(levelId: id, estado: FiguraEstado.reposo)),
      );
      await _avanza(tester, () => _estado(tester).tieneImagen);
      expect(find.byType(SvgPicture), findsNothing);
      expect(tester.getSize(find.byType(LevelFigure)), const Size(72, 72));
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('el salto se ve entero y luego vuelve solo al reposo', (
    tester,
  ) async {
    Widget con(FiguraEstado e) => _app(LevelFigure(levelId: 'm', estado: e));
    await tester.pumpWidget(con(FiguraEstado.reposo));
    await _avanza(tester, () => _estado(tester).tieneImagen);
    await tester.pumpWidget(con(FiguraEstado.acierto));
    expect(_estado(tester).clip, FiguraEstado.acierto);
    // La lección vuelve al reposo a mitad del salto: no se corta.
    await tester.pumpWidget(con(FiguraEstado.reposo));
    expect(_estado(tester).clip, FiguraEstado.acierto);
    await _avanza(tester, () => _estado(tester).clip == FiguraEstado.reposo);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('un ánimo nuevo reemplaza al que estaba en curso', (
    tester,
  ) async {
    Widget con(FiguraEstado e) => _app(LevelFigure(levelId: 'p', estado: e));
    await tester.pumpWidget(con(FiguraEstado.saludo));
    await tester.pumpWidget(con(FiguraEstado.acierto));
    await _avanza(tester, () => _estado(tester).tieneImagen);
    expect(_estado(tester).clip, FiguraEstado.acierto);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('con reducir movimiento queda quieto en el reposo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const LevelFigure(levelId: 'v', estado: FiguraEstado.fiesta),
        reducir: true,
      ),
    );
    await _avanza(tester, () => _estado(tester).tieneImagen);
    await tester.pump(const Duration(seconds: 3));
    expect(_estado(tester).clip, FiguraEstado.reposo);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('si falta el clip se ve el respaldo', (tester) async {
    await tester.pumpWidget(
      _app(
        const Figura3d(
          levelId: 'no-existe',
          estado: FiguraEstado.reposo,
          size: 72,
          respaldo: Text('respaldo'),
        ),
      ),
    );
    await _avanza(
      tester,
      () => find.text('respaldo').evaluate().isNotEmpty,
    );
    expect(tester.takeException(), isNull);
  });
}

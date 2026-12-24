import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';

Widget _app(Widget child, {bool reducir = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reducir),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  test('el estado de la figura sale del ánimo de Lalo', () {
    expect(figuraEstadoDeMood(LaloMood.idle), FiguraEstado.reposo);
    expect(figuraEstadoDeMood(LaloMood.thinking), FiguraEstado.reposo);
    expect(figuraEstadoDeMood(LaloMood.happy), FiguraEstado.acierto);
    expect(figuraEstadoDeMood(LaloMood.sad), FiguraEstado.animo);
    expect(
      figuraEstadoDeMood(LaloMood.idle, terminado: true),
      FiguraEstado.fiesta,
    );
  });

  testWidgets('pinta las 5 capas del nivel', (tester) async {
    await tester.pumpWidget(
      _app(const LevelFigure(
          levelId: 't',
          estado: FiguraEstado.reposo,
          en3d: false,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SvgPicture), findsNWidgets(5));
  });

  testWidgets('un nivel sin SVG no lanza excepción', (tester) async {
    await tester.pumpWidget(
      _app(
        const LevelFigure(levelId: 'no-existe', estado: FiguraEstado.saludo),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('con reducir movimiento no hay animaciones en curso', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const LevelFigure(
          levelId: 't',
          estado: FiguraEstado.fiesta,
          en3d: false,
        ),
        reducir: true,
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'la etiqueta para lectores de pantalla es el nombre de la figura',
    (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          const LevelFigure(
            levelId: 'm',
            estado: FiguraEstado.reposo,
            etiqueta: 'Mono',
          ),
          reducir: true,
        ),
      );
      expect(find.bySemanticsLabel('Mono'), findsOneWidget);
      expect(find.bySemanticsLabel('Figura del nivel'), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets('tiene etiqueta para lectores de pantalla', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const LevelFigure(levelId: 'm', estado: FiguraEstado.reposo)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Figura del nivel'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    semantics.dispose();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/theme/tokens.dart';

void main() {
  // Golden de las 3 figuras del piloto; los píxeles son de Windows, como el
  // golden del mapa (en otra plataforma puede diferir).
  testWidgets('las figuras del piloto se ven bien', (tester) async {
    tester.view
      ..physicalSize = const Size(900, 360)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            backgroundColor: Tokens.sky,
            body: Center(
              child: RepaintBoundary(
                key: const Key('golden'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final id in const ['v', 'm', 'p'])
                      LevelFigure(
                        levelId: id,
                        estado: FiguraEstado.reposo,
                        size: 260,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byKey(const Key('golden')),
      matchesGoldenFile('goldens/figuras_piloto.png'),
    );
  });
}

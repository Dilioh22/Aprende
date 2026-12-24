import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/book_repository.dart';

void main() {
  // Hoja con las 45 figuras (píxeles de Windows, como los otros goldens).
  testWidgets('las 45 figuras se ven bien', (tester) async {
    final book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    tester.view
      ..physicalSize = const Size(1350, 860)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            backgroundColor: Tokens.sky,
            body: RepaintBoundary(
              key: const Key('hoja'),
              child: Wrap(
                children: [
                  for (final l in book.niveles)
                    SizedBox(
                      width: 150,
                      height: 170,
                      child: Column(
                        children: [
                          LevelFigure(
                            levelId: l.id,
                            estado: FiguraEstado.reposo,
                            size: 130,
                          ),
                          Text(
                            '${l.id} · ${l.figura?.nombre}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2500)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byKey(const Key('hoja')),
      matchesGoldenFile('goldens/figuras_todas.png'),
    );
  });
}

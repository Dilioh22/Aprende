import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/lesson/result_view.dart';

void main() {
  late Book book;

  Future<void> mount(
    WidgetTester tester,
    String levelId, {
    Level? level,
  }) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResultView(
            book: book,
            level: level ?? book.niveles.firstWhere((l) => l.id == levelId),
            result: const LevelResult(stars: 3, points: 90, mistakes: 0),
            hasNext: true,
            onMap: () {},
            onRepeat: () {},
            onNext: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('el nivel M celebra con su figura en fiesta', (tester) async {
    await mount(tester, 'm');
    final fig = tester.widget<LevelFigure>(
      find.byKey(const Key('result-figura')),
    );
    expect(fig.estado, FiguraEstado.fiesta);
    expect(fig.levelId, 'm');
    expect(find.text('¡Ganaste un sticker!'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('un nivel sin figura no muestra ninguna', (tester) async {
    await mount(
      tester,
      'x',
      level: const Level(
        orden: 99,
        id: 'x',
        mundo: 1,
        etiqueta: 'X',
        silabas: ['xa'],
        palabras: ['xa'],
        palabrasConImagen: [],
        frases: [],
        color: 0xFF3A86FF,
      ),
    );
    expect(find.byKey(const Key('result-figura')), findsNothing);
    expect(find.text('¡Ganaste un sticker!'), findsOneWidget);
    await unmount(tester);
  });
}

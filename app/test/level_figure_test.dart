import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/level_figure.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/data/book_repository.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: Center(child: child)),
  ),
);

Finder _estado(String level, FiguraEstado e) =>
    find.byKey(ValueKey('level-figure-$level-${e.name}'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('contenido de las figuras', () {
    test('cada figura tiene sus cinco capas SVG pequeñas', () async {
      final book = await BookRepository().load('silabilandia');
      final conFigura = book.niveles.where((l) => l.figura != null).toList();
      expect(conFigura, isNotEmpty);
      for (final l in conFigura) {
        for (final part in LevelFigure.parts) {
          final asset = LevelFigure.assetOf(l.id, part);
          final svg = await rootBundle.loadString(asset);
          expect(svg, contains('viewBox="0 0 200 200"'), reason: asset);
          expect(svg.length, lessThan(10 * 1024), reason: asset);
        }
      }
    });

    test('fichas: nombres únicos y saludos cortos', () async {
      final book = await BookRepository().load('silabilandia');
      final figuras = book.niveles
          .map((l) => l.figura)
          .whereType<Object>()
          .toList();
      final nombres = book.niveles
          .where((l) => l.figura != null)
          .map((l) => l.figura!.nombre.toLowerCase())
          .toList();
      expect(nombres.toSet(), hasLength(figuras.length));
      for (final l in book.niveles.where((l) => l.figura != null)) {
        final words = l.figura!.saludo.split(RegExp(r'\s+'));
        expect(words.length, lessThanOrEqualTo(15), reason: l.id);
      }
    });

    test('el piloto cubre vocales, M y P', () async {
      final book = await BookRepository().load('silabilandia');
      final ids = book.niveles
          .where((l) => l.figura != null)
          .map((l) => l.id);
      expect(ids, containsAll(['v', 'm', 'p']));
    });
  });

  test('el ánimo de la mascota se traduce a estados de la figura', () {
    expect(
      FiguraEstado.fromMood(LaloMood.happy, finished: false),
      FiguraEstado.acierto,
    );
    expect(
      FiguraEstado.fromMood(LaloMood.happy, finished: true),
      FiguraEstado.fiesta,
    );
    expect(
      FiguraEstado.fromMood(LaloMood.sad, finished: false),
      FiguraEstado.animo,
    );
    expect(
      FiguraEstado.fromMood(LaloMood.idle, finished: false),
      FiguraEstado.reposo,
    );
    expect(
      FiguraEstado.fromMood(LaloMood.thinking, finished: false),
      FiguraEstado.reposo,
    );
  });

  testWidgets('saluda al aparecer y luego queda en reposo', (tester) async {
    await tester.pumpWidget(
      _app(const LevelFigure(levelId: 'm', nombre: 'Mono')),
    );
    expect(_estado('m', FiguraEstado.saludo), findsOneWidget);
    expect(find.bySemanticsLabel('Figura del nivel: Mono'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump();
    expect(_estado('m', FiguraEstado.reposo), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('un acierto durante el saludo se muestra de inmediato', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const LevelFigure(levelId: 'p', nombre: 'Pato')),
    );
    await tester.pumpWidget(
      _app(
        const LevelFigure(
          levelId: 'p',
          nombre: 'Pato',
          estado: FiguraEstado.acierto,
        ),
      ),
    );
    expect(_estado('p', FiguraEstado.acierto), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('todos los estados se dibujan sin errores', (tester) async {
    for (final e in FiguraEstado.values) {
      await tester.pumpWidget(
        _app(LevelFigure(levelId: 'v', nombre: 'Oso', estado: e)),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull, reason: e.name);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('con "reducir movimiento" queda quieta', (tester) async {
    await tester.pumpWidget(
      _app(const LevelFigure(levelId: 'v', nombre: 'Oso'), reduce: true),
    );
    expect(find.byType(Transform), findsWidgets);
    // Sin animaciones pendientes: pumpAndSettle termina.
    await tester.pumpAndSettle();
  });

  testWidgets('al tocarla avisa (para decir su saludo)', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        LevelFigure(levelId: 'v', nombre: 'Oso', onTap: () => taps++),
        reduce: true,
      ),
    );
    await tester.tap(find.byType(LevelFigure));
    expect(taps, 1);
  });
}

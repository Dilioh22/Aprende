import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/map/level_node.dart';
import 'package:silabilandia/features/map/map_screen.dart';
import 'package:silabilandia/features/map/path_painter.dart';

class _FakeSpeech implements SpeechService {
  final spoken = <String>[];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

void main() {
  final speech = _FakeSpeech();
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    // Con un único jugador la app lo usa directamente.
    await db.into(db.players).insert(
          PlayersCompanion.insert(name: 'Jugador', avatar: 'lalo'),
        );
  });
  tearDown(() => db.close());

  Future<void> pumpMap(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 1400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          speechServiceProvider.overrideWithValue(speech),
          // Un bundle nuevo por test: rootBundle cachea futuros de otros tests.
          bookRepositoryProvider.overrideWithValue(
            BookRepository(bundle: PlatformAssetBundle()),
          ),
        ],
        child: const MaterialApp(home: MapScreen()),
      ),
    );
    // Deja terminar la carga real de assets y de la base de datos.
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Mundo 1: letras y sílabas').evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  // Drift deja un Timer(0) al cancelar sus streams; se vacía tras desmontar.
  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  testWidgets('si el libro falla: mensaje amable y reintentar', (tester) async {
    var fail = true;
    tester.view
      ..physicalSize = const Size(800, 1400)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          bookProvider.overrideWith((ref, id) {
            if (fail) throw StateError('detalle técnico secreto');
            return BookRepository(bundle: PlatformAssetBundle()).load(id);
          }),
        ],
        child: const MaterialApp(home: MapScreen()),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Algo no salió bien'), findsOneWidget);
    expect(find.textContaining('secreto'), findsNothing);
    expect(find.textContaining('No se pudo cargar'), findsNothing);
    expect(find.text('Volver al mapa'), findsNothing);
    fail = false;
    await tester.tap(find.text('Intentar otra vez'));
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Mundo 1: letras y sílabas').evaluate().isNotEmpty) break;
    }
    expect(find.text('Algo no salió bien'), findsNothing);
    expect(find.text('Mundo 1: letras y sílabas'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('muestra el saludo, los mundos y bloquea los niveles', (
    tester,
  ) async {
    await pumpMap(tester);

    expect(find.text('¡Hola, Jugador!'), findsOneWidget);
    expect(find.text('Mundo 1: letras y sílabas'), findsOneWidget);
    expect(find.text('0/24'), findsOneWidget);
    expect(find.text('¡Juega!'), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);
    await disposeApp(tester);
  });

  testWidgets('tocar un nivel bloqueado avisa con un mensaje', (tester) async {
    await pumpMap(tester);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(44));

    final lock = find.byIcon(Icons.lock_rounded).first;
    await tester.ensureVisible(lock);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(lock);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text(kLockedLevel), findsOneWidget);
    expect(speech.spoken, contains(kLockedLevel));
    await disposeApp(tester);
  });

  testWidgets('completar el primer nivel desbloquea el siguiente y suma', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final id = (await db.select(db.players).getSingle()).id;
      await (db.update(db.players)..where((p) => p.id.equals(id)))
          .write(const PlayersCompanion(name: Value('Ana')));
      await db.into(db.levelProgress).insert(
            LevelProgressCompanion.insert(
              playerId: id,
              bookId: 'silabilandia',
              levelId: 'v',
              stars: 3,
              bestPoints: 45,
              completedAt: DateTime(2026, 11, 15),
            ),
          );
    });
    await pumpMap(tester);

    expect(find.text('¡Hola, Ana!'), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(43));
    expect(find.text('1/24'), findsOneWidget);
    expect(find.text('45'), findsOneWidget); // puntos totales
    await disposeApp(tester);
  });

  testWidgets('el nodo del primer nivel usa el JPG de su primera palabra', (
    tester,
  ) async {
    await pumpMap(tester);

    final names = tester
        .widgetList<Image>(find.byType(Image))
        .map((i) => i.image)
        .whereType<AssetImage>()
        .map((a) => a.assetName);
    expect(names.any((n) => n.endsWith('anillo.jpg')), isTrue);
    await disposeApp(tester);
  });

  testWidgets('dos nodos consecutivos no se solapan', (tester) async {
    await pumpMap(tester);
    // pumpMap fija 800x1400; se pasa al tamaño de un móvil pequeño.
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    await tester.pump(const Duration(milliseconds: 100));

    final rects = [
      for (final e in find.byType(LevelNode).evaluate().take(6))
        tester.getRect(find.byWidget(e.widget)),
    ];
    expect(rects.length, 6);
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i vs $j');
      }
    }
    await disposeApp(tester);
  });

  testWidgets('muestra el título y los chips 0/45 y 0', (tester) async {
    await pumpMap(tester);

    expect(find.text('Sílabo Mágico'), findsOneWidget);
    expect(find.text('Lalo y las sílabas'), findsNothing);
    expect(find.text('0/45'), findsOneWidget); // total del libro, no fijo
    expect(find.text('0'), findsNWidgets(2)); // estrellas y puntos
    expect(find.bySemanticsLabel('0 de 45 niveles'), findsOneWidget);
    expect(find.bySemanticsLabel('0 estrellas'), findsOneWidget);
    expect(find.bySemanticsLabel('0 puntos'), findsOneWidget);
    // Sin niveles completados el álbum está vacío.
    expect(find.text('🎟️ Mis stickers (0)'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets(
    'con 1 nivel completado el álbum tiene 1 sticker y el chip dice 1/45',
    (tester) async {
      await tester.runAsync(() async {
        final id = (await db.select(db.players).getSingle()).id;
        await db.into(db.levelProgress).insert(
              LevelProgressCompanion.insert(
                playerId: id,
                bookId: 'silabilandia',
                levelId: 'v',
                stars: 3,
                bestPoints: 45,
                completedAt: DateTime(2026, 11, 15),
              ),
            );
      });
      await pumpMap(tester);

      expect(find.text('1/45'), findsOneWidget);
      expect(find.text('🎟️ Mis stickers (1)'), findsOneWidget);
      expect(find.byKey(const ValueKey('sticker')), findsOneWidget);
      await disposeApp(tester);
    },
  );

  testWidgets('hay un búho (SvgPicture) junto al nivel actual', (tester) async {
    await pumpMap(tester);

    final owl = find.byType(LaloMascot);
    expect(owl, findsOneWidget);
    expect(
      find.descendant(of: owl, matching: find.byType(SvgPicture)),
      findsWidgets,
    );
    final node = find.byType(LevelNode).first;
    final circle = tester.getRect(
      find.descendant(
        of: node,
        matching: find.byKey(const ValueKey('level-circle')),
      ),
    );
    final o = tester.getCenter(owl);
    expect((o.dx - circle.center.dx).abs(), lessThan(LevelNode.width * 1.5));
    expect(o.dy, lessThan(circle.center.dy));
    await disposeApp(tester);
  });

  testWidgets('el sendero arranca en el centro del círculo del primer nivel', (
    tester,
  ) async {
    await pumpMap(tester);

    final paint = find.byKey(const ValueKey('world-path-1'));
    final painter = tester.widget<CustomPaint>(paint).painter! as PathPainter;
    final first = tester.getRect(
      find.descendant(
        of: find.byType(LevelNode).first,
        matching: find.byKey(const ValueKey('level-circle')),
      ),
    );
    final start = tester.getTopLeft(paint) + painter.points.first;
    expect((start.dx - first.center.dx).abs(), lessThan(1));
    expect((start.dy - first.center.dy).abs(), lessThan(1));
    await disposeApp(tester);
  });

  // Completa los primeros [n] niveles del libro (el siguiente queda actual).
  Future<void> seedCompleted(WidgetTester tester, int n) =>
      tester.runAsync(() async {
        final id = (await db.select(db.players).getSingle()).id;
        final book = await BookRepository(bundle: PlatformAssetBundle())
            .load('silabilandia');
        for (final l in book.niveles.take(n)) {
          await db.into(db.levelProgress).insert(
                LevelProgressCompanion.insert(
                  playerId: id,
                  bookId: 'silabilandia',
                  levelId: l.id,
                  stars: 2,
                  bestPoints: 10,
                  completedAt: DateTime(2026, 11, 15),
                ),
              );
        }
      });

  /// Comprueba el búho junto al nivel actual: lado esperado, dentro del mundo
  /// y casi sin solapar el círculo (medido: ~2 px a 400 de ancho). Devuelve (búho, círculo).
  (Rect, Rect) expectOwl(
    WidgetTester tester, {
    required String worldKey,
    required bool toTheRight,
  }) {
    final owl = find.byType(LaloMascot);
    expect(owl, findsOneWidget);
    final node = find.ancestor(
      of: find.text('¡Juega!'),
      matching: find.byType(LevelNode),
    );
    final circle = tester.getRect(
      find.descendant(
        of: node,
        matching: find.byKey(const ValueKey('level-circle')),
      ),
    );
    final o = tester.getRect(owl);
    final world = tester.getRect(find.byKey(ValueKey(worldKey)));
    if (toTheRight) {
      expect(o.center.dx, greaterThan(circle.center.dx));
    } else {
      expect(o.center.dx, lessThan(circle.center.dx));
    }
    expect(o.center.dy, lessThan(circle.center.dy));
    expect(o.left, greaterThanOrEqualTo(world.left - 0.5));
    expect(o.right, lessThanOrEqualTo(world.right + 0.5));
    expect(o.top, greaterThanOrEqualTo(world.top - 0.5));
    expect(o.bottom, lessThanOrEqualTo(world.bottom + 0.5));
    final inter = o.intersect(circle);
    final overlapW = inter.width < 0 ? 0 : inter.width;
    expect(overlapW, lessThan(6), reason: 'solape horizontal con el círculo');
    return (o, circle);
  }

  testWidgets('con el nivel actual en x=24 % el búho va a su derecha', (
    tester,
  ) async {
    await seedCompleted(tester, 1);
    await pumpMap(tester);
    expectOwl(tester, worldKey: 'world-path-1', toTheRight: true);
    await disposeApp(tester);
  });

  testWidgets('con el nivel actual en x=76 % el búho va a su izquierda', (
    tester,
  ) async {
    await seedCompleted(tester, 3);
    await pumpMap(tester);
    expectOwl(tester, worldKey: 'world-path-1', toTheRight: false);
    await disposeApp(tester);
  });

  testWidgets('con el nivel actual en el mundo 2 el búho está en ese mundo', (
    tester,
  ) async {
    await seedCompleted(tester, 24);
    await pumpMap(tester);
    final (owl, _) = expectOwl(
      tester,
      worldKey: 'world-path-2',
      toTheRight: false,
    );
    final w1 = tester.getRect(find.byKey(const ValueKey('world-path-1')));
    expect(owl.top, greaterThan(w1.bottom));
    await disposeApp(tester);
  });

  testWidgets('sin niveles por jugar no hay búho', (tester) async {
    await tester.runAsync(() async {
      final id = (await db.select(db.players).getSingle()).id;
      final book = await BookRepository(bundle: PlatformAssetBundle())
          .load('silabilandia');
      for (final l in book.niveles) {
        await db.into(db.levelProgress).insert(
              LevelProgressCompanion.insert(
                playerId: id,
                bookId: 'silabilandia',
                levelId: l.id,
                stars: 2,
                bestPoints: 10,
                completedAt: DateTime(2026, 11, 15),
              ),
            );
      }
    });
    await pumpMap(tester);

    expect(find.byType(LaloMascot), findsNothing);
    expect(find.text('45/45'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('captura del mapa (golden)', (tester) async {
    await pumpMap(tester);
    await expectLater(
      find.byType(MapScreen),
      matchesGoldenFile('goldens/map_initial.png'),
    );
    await disposeApp(tester);
  });
}

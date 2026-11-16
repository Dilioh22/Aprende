import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/map/level_node.dart';
import 'package:silabilandia/features/map/map_screen.dart';

void main() {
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

    expect(find.textContaining('Completa el nivel anterior'), findsOneWidget);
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
              bookId: 'nacho',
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

  testWidgets('captura del mapa (golden)', (tester) async {
    await pumpMap(tester);
    await expectLater(
      find.byType(MapScreen),
      matchesGoldenFile('goldens/map_initial.png'),
    );
    await disposeApp(tester);
  });
}

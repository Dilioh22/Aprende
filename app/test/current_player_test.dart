import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/map/map_providers.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late int ana;
  late int beto;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    final repo = container.read(playerRepositoryProvider);
    ana = await repo.create(name: 'Ana', avatar: 'lalo');
    beto = await repo.create(name: 'Beto', avatar: 'gato');
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('con varios jugadores y ninguno guardado hay que elegir', () async {
    expect(await container.read(currentPlayerProvider.future), isNull);
  });

  test('con varios jugadores y uno guardado se abre directo', () async {
    await container.read(playerRepositoryProvider).saveActivePlayerId(beto);
    final p = await container.read(currentPlayerProvider.future);
    expect(p?.id, beto);
  });

  test('si el jugador guardado ya no existe hay que elegir', () async {
    await container.read(playerRepositoryProvider).saveActivePlayerId(999);
    expect(await container.read(currentPlayerProvider.future), isNull);
  });

  test('elegir un jugador lo guarda', () async {
    container.read(activePlayerIdProvider.notifier).select(ana);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      await container.read(playerRepositoryProvider).savedActivePlayerId(),
      ana,
    );
  });
}

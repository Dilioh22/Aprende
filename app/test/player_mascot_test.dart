import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/mascot/player_mascot.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/features/map/map_providers.dart';

Widget _app(String avatar) => ProviderScope(
  overrides: [
    currentPlayerProvider.overrideWith(
      (ref) async => Player(
        id: 1,
        name: 'Ana',
        avatar: avatar,
        createdAt: DateTime(2026),
      ),
    ),
  ],
  child: const MaterialApp(home: Scaffold(body: PlayerMascot(size: 80))),
);


void main() {
  testWidgets('muestra el avatar que eligió el jugador', (tester) async {
    await tester.pumpWidget(_app('gato'));
    await tester.pump();
    await tester.pump();
    expect(find.text('🐱'), findsOneWidget);
    expect(find.byType(LaloMascot), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('si eligió a Lalo se ve la mascota', (tester) async {
    await tester.pumpWidget(_app('lalo'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(LaloMascot), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}

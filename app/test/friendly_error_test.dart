import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';

void main() {
  // Lalo deja un temporizador de animación: se vacía tras desmontar.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('muestra a Lalo y un mensaje amable, sin detalles técnicos', (
    tester,
  ) async {
    await tester.pumpWidget(host(FriendlyError(onRetry: () {})));
    expect(find.byType(LaloMascot), findsOneWidget);
    expect(find.text('Algo no salió bien'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.textContaining('Error'), findsNothing);
    await unmount(tester);
  });

  testWidgets('Intentar otra vez llama a onRetry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(host(FriendlyError(onRetry: () => retries++)));
    await tester.tap(find.text('Intentar otra vez'));
    expect(retries, 1);
    await unmount(tester);
  });

  testWidgets('Volver al mapa solo aparece si hay onBack', (tester) async {
    await tester.pumpWidget(host(FriendlyError(onRetry: () {})));
    expect(find.text('Volver al mapa'), findsNothing);
    var back = 0;
    await tester.pumpWidget(
      host(FriendlyError(onRetry: () {}, onBack: () => back++)),
    );
    await tester.tap(find.text('Volver al mapa'));
    expect(back, 1);
    await unmount(tester);
  });

  testWidgets('los botones miden al menos 64 px', (tester) async {
    await tester.pumpWidget(
      host(FriendlyError(onRetry: () {}, onBack: () {})),
    );
    for (final label in ['Intentar otra vez', 'Volver al mapa']) {
      final box = find.ancestor(
        of: find.text(label),
        matching: find.byType(GestureDetector),
      );
      expect(tester.getSize(box.first).height, greaterThanOrEqualTo(64));
    }
    await unmount(tester);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/lesson/confetti.dart';

Widget _host({bool disableAnimations = false}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => burstConfetti(context),
            child: const Text('go'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('aparecen partículas y desaparecen en ~1 s', (tester) async {
    await tester.pumpWidget(_host());
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('⭐'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump();
    expect(find.text('⭐'), findsNothing);
    expect(find.text('🎉'), findsNothing);
  });

  testWidgets('sin animaciones no hay confeti', (tester) async {
    await tester.pumpWidget(_host(disableAnimations: true));
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('⭐'), findsNothing);
    expect(find.text('✨'), findsNothing);
  });

  testWidgets('el lector de pantalla no anuncia el confeti', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host());
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 100));
    // Control: las partículas están en pantalla...
    expect(find.text('⭐'), findsWidgets);
    // ...pero no en el árbol de semántica.
    expect(find.bySemanticsLabel('⭐'), findsNothing);
    expect(find.bySemanticsLabel('✨'), findsNothing);
    expect(find.bySemanticsLabel('🎉'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1200));
    handle.dispose();
  });

  testWidgets('desmontar el árbol no deja temporizadores', (tester) async {
    await tester.pumpWidget(_host());
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('⭐'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('⭐'), findsNothing);
  });
}

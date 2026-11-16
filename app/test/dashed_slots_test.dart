import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/lesson/dashed_slots.dart';

void main() {
  Future<void> pump(WidgetTester tester, List<String> placed) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: DashedSlots(
              key: const Key('slots'),
              placed: placed,
              placeholder: 'toca o arrastra',
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('vacío muestra el texto tenue', (tester) async {
    await pump(tester, []);
    expect(find.text('toca o arrastra'), findsOneWidget);
    final opacity = tester.widget<Opacity>(
      find.ancestor(
        of: find.text('toca o arrastra'),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 0.4);
    expect(tester.getSize(find.byKey(const Key('slots'))).height, 96);
  });

  testWidgets('con fichas oculta el texto y las muestra', (tester) async {
    await pump(tester, ['ma']);
    await pump(tester, ['ma', 'má']);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('toca o arrastra'), findsNothing);
    expect(find.text('ma'), findsOneWidget);
    expect(find.text('má'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('respeta la key del llamador', (tester) async {
    await pump(tester, []);
    expect(find.byKey(const Key('slots')), findsOneWidget);
    expect(
      tester.widget(find.byKey(const Key('slots'))),
      isA<DashedSlots>(),
    );
  });
}

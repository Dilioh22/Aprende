import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/word_image_button.dart';
import 'package:silabilandia/domain/book.dart';

Book _book() => const Book(
  manifest: BookManifest(
    id: 'x',
    titulo: 'x',
    idioma: 'es',
    mascota: 'x',
    version: '1',
    schemaVersion: 1,
  ),
  mundos: [],
  niveles: [],
  imagenes: {},
);

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  WordImageButton button(VoidCallback onTap) => WordImageButton(
    book: _book(),
    word: 'casa',
    onTap: onTap,
  );

  testWidgets('mide mucho más que el objetivo táctil mínimo', (t) async {
    await t.pumpWidget(_app(button(() {})));
    final s = t.getSize(find.byType(WordImageButton));
    expect(s.width, greaterThanOrEqualTo(Tokens.minTouch));
    expect(s.height, greaterThanOrEqualTo(Tokens.minTouch));
  });

  testWidgets('es un botón para lectores de pantalla y no revela la palabra', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(button(() {})));
    final node = t.getSemantics(find.bySemanticsLabel('Escuchar la palabra'));
    expect(node, matchesSemantics(label: 'Escuchar la palabra', isButton: true, hasTapAction: true));
    expect(find.bySemanticsLabel('casa'), findsNothing);
    h.dispose();
  });

  testWidgets('al tocar llama a onTap', (t) async {
    var n = 0;
    await t.pumpWidget(_app(button(() => n++)));
    await t.tap(find.byType(WordImageButton));
    expect(n, 1);
  });

  testWidgets('da retroalimentación de pulsación con InkResponse', (t) async {
    await t.pumpWidget(_app(button(() {})));
    expect(find.byType(InkResponse), findsOneWidget);
  });

  testWidgets('con disableAnimations no usa salpicadura animada', (t) async {
    await t.pumpWidget(_app(button(() {}), disableAnimations: true));
    expect(t.widget<InkResponse>(find.byType(InkResponse)).splashFactory, NoSplash.splashFactory);
  });
}

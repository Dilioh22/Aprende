import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/map/sticker_album.dart';

const _anillo = 'assets/books/silabilandia/imagenes/anillo.jpg';

void main() {
  Future<void> pumpAlbum(WidgetTester tester, List<String> paths) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: StickerAlbum(imagePaths: paths)),
        ),
      );

  testWidgets('vacío muestra la invitación', (tester) async {
    await pumpAlbum(tester, const []);
    expect(find.text('🎟️ Mis stickers (0)'), findsOneWidget);
    expect(find.text('Completa niveles para llenar tu álbum'), findsOneWidget);
    expect(find.byKey(const ValueKey('sticker')), findsNothing);
  });

  testWidgets('con 2 rutas muestra 2 stickers y el título (2)', (tester) async {
    await pumpAlbum(tester, const [_anillo, _anillo]);
    expect(find.text('🎟️ Mis stickers (2)'), findsOneWidget);
    expect(find.byKey(const ValueKey('sticker')), findsNWidgets(2));
    expect(find.text('Completa niveles para llenar tu álbum'), findsNothing);
    final size = tester.getSize(find.byKey(const ValueKey('sticker')).first);
    expect(size, const Size(56, 56));
  });

  testWidgets(
    'una ruta rota no lanza excepción y muestra la estrella de respaldo',
    (tester) async {
      await pumpAlbum(tester, const ['assets/no/existe.jpg', 'assets/no/x.svg']);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.text('⭐'), findsNWidgets(2));
    },
  );
}

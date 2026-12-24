import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/figura/palabras_3d.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

void main() {
  /// Libro real con dos dibujos que no existen en los assets.
  Future<Book> brokenBook(WidgetTester tester) async {
    final real = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    return Book(
      manifest: real.manifest,
      mundos: real.mundos,
      niveles: real.niveles,
      imagenes: {
        ...real.imagenes,
        'gatito': 'assets/books/silabilandia/imagenes/no_existe_gatito.jpg',
        'perrito': 'assets/books/silabilandia/imagenes/no_existe_perrito.svg',
      },
    );
  }

  for (final word in ['gatito', 'perrito']) {
    testWidgets('si el dibujo de "$word" no carga se ve la palabra', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final book = await brokenBook(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: WordImage(book: book, word: word),
            ),
          ),
        ),
      );
      // Tiempo real para que falle la carga del asset.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
      expect(find.text(word), findsOneWidget);
      // Sigue anunciándose como "Dibujo" (no revela la respuesta).
      expect(find.bySemanticsLabel('Dibujo'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
      handle.dispose();
    });
  }

  /// Rutas de los dibujos en pantalla.
  Iterable<String> rutas(WidgetTester tester) => tester
      .widgetList<Image>(find.byType(Image))
      .map((i) => (i.image as AssetImage).assetName);

  testWidgets('todas las palabras de las lecciones se ven en 3D', (
    tester,
  ) async {
    final book = await brokenBook(tester);
    final conClip = <String>{};
    for (final l in book.niveles) {
      for (final w in l.palabrasConImagen) {
        final clip = palabra3d(book.imagenes[w]!);
        expect(clip, isNotNull, reason: w);
        expect(File(clip!).existsSync(), isTrue, reason: clip);
        conClip.add(clip.split('/').last.split('.').first);
      }
    }
    // Ni sobran ni faltan clips en la lista ni en la carpeta.
    expect(conClip.containsAll(kPalabras3d), isTrue);
    expect(
      Directory('assets/palabras3d').listSync().map(
        (f) => f.uri.pathSegments.last.split('.').first,
      ),
      unorderedEquals(kPalabras3d),
    );
    Widget con(String w) => MaterialApp(
      home: Center(
        child: WordImage(book: book, word: w),
      ),
    );
    await tester.pumpWidget(con('uva'));
    expect(rutas(tester), ['assets/palabras3d/uva.webp']);
    await tester.pumpWidget(con('oso'));
    expect(rutas(tester), ['assets/figuras/v/saludo.webp']);
    await tester.pumpWidget(con('casa'));
    expect(rutas(tester), ['assets/palabras3d/casa.webp']);
    await tester.pumpWidget(con('vaca'));
    expect(rutas(tester), ['assets/figuras/vv/saludo.webp']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('con reducir movimiento el dibujo 3D queda quieto', (
    tester,
  ) async {
    final book = await brokenBook(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: WordImage(book: book, word: 'uva'),
          ),
        ),
      ),
    );
    RawImage cuadro() => tester.widget<RawImage>(find.byType(RawImage));
    for (var i = 0; i < 40 && cuadro().image == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    final primero = cuadro().image!;
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(cuadro().image!.isCloneOf(primero), isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}

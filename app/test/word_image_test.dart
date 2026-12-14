import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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
            body: Center(child: WordImage(book: book, word: word)),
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
}

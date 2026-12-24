import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';

class FakeSpeech implements SpeechService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

void main() {
  late Book book;
  late FakeSpeech speech;
  late int done;

  setUp(() {
    speech = FakeSpeech();
    done = 0;
  });

  Future<void> pumpLook(WidgetTester tester, {String level = 'm'}) async {
    book = (await tester.runAsync(
      () => BookRepository(bundle: PlatformAssetBundle()).load('silabilandia'),
    ))!;
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctx = ActivityContext(
      book: book,
      level: book.niveles.firstWhere((l) => l.id == level),
      speech: speech,
      hud: LessonHud(),
      onMistake: () {},
      onDone: () => done++,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: LookView(ctx: ctx)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  testWidgets('muestra el dibujo, la palabra en rosa y Seguir', (tester) async {
    await pumpLook(tester);
    final text = tester.widget<Text>(find.text('mamá'));
    expect(text.style?.color, Tokens.pink);
    expect(find.text('Seguir ▶'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('tocar el dibujo vuelve a decir la palabra', (tester) async {
    await pumpLook(tester);
    expect(speech.spoken.where((s) => s == 'mamá').length, 1);
    await tester.tap(find.byType(WordImage));
    await tester.pump(const Duration(milliseconds: 50));
    expect(speech.spoken.where((s) => s == 'mamá').length, 2);
    await unmount(tester);
  });

  testWidgets('Seguir llama onDone', (tester) async {
    await pumpLook(tester);
    await tester.tap(find.text('Seguir ▶'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 1);
    await unmount(tester);
  });

  testWidgets('usa la imagen de la palabra', (tester) async {
    await pumpLook(tester);
    final images = tester.widgetList<Image>(find.byType(Image));
    expect(
      images.any(
        (i) =>
            i.image is AssetImage &&
            RegExp(r'palabras3d/mama\.webp$')
                .hasMatch((i.image as AssetImage).assetName),
      ),
      isTrue,
    );
    await unmount(tester);
  });
}

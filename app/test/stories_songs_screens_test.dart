import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/app_shell.dart';
import 'package:silabilandia/core/router.dart';
import 'package:silabilandia/core/speech/audio_speech.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/speech/track_player.dart';
import 'package:silabilandia/core/theme/app_theme.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/book_repository.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/extras_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/song.dart';
import 'package:silabilandia/domain/story.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/stories/story_narrator.dart';

import 'track_helper.dart';

/// Con la variable CAPTURAS (una carpeta) guarda una imagen de cada pantalla.
final _capturas = Platform.environment['CAPTURAS'];

void main() {
  late Book book;
  late List<Story> stories;
  late List<Song> songs;
  late Map<String, String> index;
  late FakeTrackPlayer player;
  late FakeSpeech speech;
  final shot = GlobalKey();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final font = FontLoader(kAppFontFamily)
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await font.load();
    index = await loadAudioIndex();
    book = await BookRepository().load('silabilandia');
    stories = await ExtrasRepository().stories('silabilandia');
    songs = await ExtrasRepository().songs('silabilandia');
  });

  setUp(() {
    player = FakeTrackPlayer();
    speech = FakeSpeech();
  });

  LevelProgressRow row(String id) => LevelProgressRow(
    playerId: 1,
    bookId: 'silabilandia',
    levelId: id,
    stars: 3,
    bestPoints: 10,
    attempts: 1,
    completedAt: DateTime(2026),
  );

  /// Abre [route] con los primeros [done] niveles completados.
  Future<void> open(
    WidgetTester tester,
    String route, {
    int done = 0,
    Size size = const Size(360, 640),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    router.go(route);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookProvider.overrideWith((ref, id) => book),
          storiesProvider.overrideWith((ref, id) => stories),
          songsProvider.overrideWith((ref, id) => songs),
          levelProgressProvider.overrideWith(
            (ref) => Stream.value({
              for (final l in book.niveles.take(done)) l.id: row(l.id),
            }),
          ),
          speechServiceProvider.overrideWithValue(speech),
          trackPlayerFactoryProvider.overrideWithValue(() => player),
          storyNarratorFactoryProvider.overrideWithValue(
            (player) => StoryNarrator(
              player: player,
              speech: speech,
              loadIndex: () async => index,
              loadTimes: () async => const {},
            ),
          ),
        ],
        child: RepaintBoundary(
          key: shot,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: TextScaler.linear(textScale),
              ),
              // Builder: appBuilder debe ver la escala de este MediaQuery.
              child: Builder(builder: (context) => appBuilder(context, child)),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (_capturas == null) return;
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() async {
      final box =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_capturas/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  /// Desmonta y deja correr las esperas pendientes del narrador.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  /// Texto resaltado en este momento.
  bool lit(WidgetTester tester, String text) => tester
      .widgetList<Widget>(
        find.ancestor(
          of: find.text(text),
          matching: find.byWidgetPredicate((w) {
            final d = switch (w) {
              AnimatedContainer(:final decoration) => decoration,
              DecoratedBox(:final decoration) => decoration,
              _ => null,
            };
            return d is BoxDecoration && d.color == Tokens.accent;
          }),
        ),
      )
      .isNotEmpty;

  testWidgets('los cuentos se abren al completar su nivel', (tester) async {
    await open(tester, '/cuentos', done: 7);
    expect(find.byIcon(Icons.play_circle_fill_rounded), findsOneWidget);
    await capture(tester, 'cuentos');
    await tester.tap(find.text('La rana y la luna'));
    await tester.pump();
    expect(speech.spoken, [kLockedLevel]);
    expect(find.text('Completa el nivel Ñ'), findsWidgets);
    await tester.tap(find.text('El oso y la sopa'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 5'), findsOneWidget);
    await close(tester);
  });

  testWidgets('ilumina cada palabra, pasa páginas y llega al fin', (
    tester,
  ) async {
    await open(tester, '/cuento/oso_sopa');
    expect(lit(tester, 'El'), isTrue);
    expect(lit(tester, 'oso'), isFalse);
    player.completions.add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(lit(tester, 'El'), isFalse);
    expect(lit(tester, 'oso'), isTrue);
    await capture(tester, 'cuento_pagina');

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pump();
    }
    expect(find.text('mesa!'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump();
    expect(find.text('¡Fin!'), findsOneWidget);
    await capture(tester, 'cuento_fin');
    await close(tester);
    expect(player.calls.last, 'dispose');
  });

  testWidgets('tocar una palabra la dice sola', (tester) async {
    await open(tester, '/cuento/oso_sopa');
    await tester.pump();
    player.played.clear();
    await tester.tap(find.text('sopa.'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(player.played, ['audio/v_sopa.mp3']);
    expect(lit(tester, 'sopa.'), isTrue);
    await close(tester);
  });

  testWidgets('cada canción se abre al llegar a su mundo', (tester) async {
    await open(tester, '/canciones', done: 24);
    expect(find.byIcon(Icons.play_circle_fill_rounded), findsNWidgets(2));
    expect(find.text('Llega al mundo 3'), findsOneWidget);
    await capture(tester, 'canciones');
    await close(tester);
  });

  testWidgets('la canción ilumina la sílaba, pausa, sigue y termina', (
    tester,
  ) async {
    await open(tester, '/cancion/mundo1');
    expect(player.played, ['canciones/mundo1.mp3']);
    final v = songs.first.versos[1];
    player.positions.add(v.palabras[1][0].ini);
    await tester.pump();
    expect(lit(tester, 'mo'), isTrue);
    expect(lit(tester, 'no'), isFalse);
    await capture(tester, 'cancion');

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(player.calls.last, 'pause');
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(player.calls.last, 'resume');
    player.completions.add(null);
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    await close(tester);
    expect(player.calls.last, 'dispose');
  });

  group('sin desbordes con letra grande en pantalla pequeña', () {
    for (final size in const [
      Size(320, 568),
      Size(360, 640),
      Size(800, 1280),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}', (
        tester,
      ) async {
        for (final s in stories) {
          await open(
            tester,
            '/cuento/${s.id}',
            size: size,
            textScale: kMaxTextScale,
          );
          for (var i = 1; i < s.paginas.length; i++) {
            await tester.tap(find.byIcon(Icons.chevron_right_rounded));
            await tester.pump();
            expect(tester.takeException(), isNull, reason: '${s.id} pág. $i');
          }
          await close(tester);
        }
        await open(tester, '/cuentos', size: size, textScale: kMaxTextScale);
        final title = tester.element(find.text('Cuentos'));
        expect(MediaQuery.textScalerOf(title).scale(10), 14);
        await close(tester);
        for (final route in ['/cuentos', '/canciones', '/cancion/mundo3']) {
          await open(tester, route, size: size, textScale: kMaxTextScale);
          expect(tester.takeException(), isNull, reason: route);
          await close(tester);
        }
      });
    }
  });
}

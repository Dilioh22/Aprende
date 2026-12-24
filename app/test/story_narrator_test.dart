import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/stories/story_narrator.dart';

import 'track_helper.dart';

void main() {
  late FakeTrackPlayer player;
  late FakeSpeech speech;
  late List<int?> lit;

  setUp(() {
    player = FakeTrackPlayer();
    speech = FakeSpeech();
    lit = [];
  });

  StoryNarrator narrator({
    Map<String, String> index = const {},
    Map<String, List<int>> times = const {},
  }) => StoryNarrator(
    player: player,
    speech: speech,
    loadIndex: () async => index,
    loadTimes: () async => times,
  );

  testWidgets('con audio y tiempos: suena entera y sigue la posición', (
    tester,
  ) async {
    final n = narrator(
      index: {'el_oso_toma': 'v_p.mp3'},
      times: {
        'el_oso_toma': [100, 350, 800],
      },
    );
    final done = n.read(['El', 'oso', 'toma.'], lit.add);
    await tester.pump();
    expect(player.played, ['audio/v_p.mp3']);
    for (final ms in [0, 120, 400, 900]) {
      player.positions.add(Duration(milliseconds: ms));
    }
    await tester.pump();
    expect(lit, [0, 1, 2]);
    player.completions.add(null);
    await tester.pump();
    expect(await done, isTrue);
    expect(lit.last, isNull);
  });

  testWidgets('sin audio de la frase: palabra por palabra, y la voz del '
      'dispositivo para la que falte', (tester) async {
    final n = narrator(index: {'oso': 'v_oso.mp3'});
    final done = n.read(['¡Oso,', 'hola!'], lit.add);
    await tester.pump();
    expect(player.played, ['audio/v_oso.mp3']);
    expect(lit, [0]);
    player.completions.add(null);
    await tester.pump();
    expect(lit, [0, 1]);
    expect(speech.spoken, ['hola!']);
    await tester.pump(const Duration(seconds: 1));
    expect(await done, isTrue);
    expect(lit, [0, 1, null]);
  });

  testWidgets('si los tiempos no cuadran con las palabras, no los usa', (
    tester,
  ) async {
    final n = narrator(
      index: {'el_oso': 'v_p.mp3', 'el': 'v_el.mp3', 'oso': 'v_oso.mp3'},
      times: {
        'el_oso': [100],
      },
    );
    unawaited(n.read(['El', 'oso'], lit.add));
    await tester.pump();
    expect(player.played, ['audio/v_el.mp3']);
    await n.stop();
    await tester.pump();
  });

  testWidgets('stop cancela y la lectura vieja ya no avisa', (tester) async {
    final n = narrator(index: {'el': 'v_el.mp3', 'oso': 'v_oso.mp3'});
    final done = n.read(['El', 'oso'], lit.add);
    await tester.pump();
    await n.stop();
    await tester.pump();
    expect(await done, isFalse);
    expect(lit, [0]);
    expect(player.played, ['audio/v_el.mp3']);
  });

  testWidgets('si el reproductor falla, lee la voz del dispositivo', (
    tester,
  ) async {
    player.broken = true;
    final n = narrator(index: {'oso': 'v_oso.mp3'});
    final done = n.read(['oso'], lit.add);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(await done, isTrue);
    expect(speech.spoken, ['oso']);
  });
}

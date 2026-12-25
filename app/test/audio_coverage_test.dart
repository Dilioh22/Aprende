import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/speech/audio_key.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/tutorial_card.dart';

void main() {
  final index =
      (jsonDecode(File('assets/audio/index.json').readAsStringSync())
              as Map<String, dynamic>)
          .keys
          .toSet();
  final book =
      jsonDecode(
            File('assets/books/silabilandia/niveles.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  final levels = (book['niveles'] as List).cast<Map<String, dynamic>>();

  test('cada sílaba, palabra y frase del libro tiene su audio', () {
    final missing = <String>[];
    void check(String t) {
      if (!index.contains(audioKey(t))) missing.add(t);
    }

    for (final l in levels) {
      (l['silabas'] as List).cast<String>().forEach(check);
      (l['palabras'] as List).cast<String>().forEach(check);
      for (final f in (l['frases'] as List).cast<String>()) {
        check(f);
        f.split(RegExp(r'\s+')).forEach(check);
      }
      (l['trazo'] as List? ?? []).cast<String>().forEach(check);
    }
    expect(missing, isEmpty, reason: 'sin audio: $missing');
  });

  test('cada audio del índice existe como archivo no vacío', () {
    final broken = [
      for (final k in index)
        if (!File('assets/audio/v_$k.mp3').existsSync() ||
            File('assets/audio/v_$k.mp3').lengthSync() < 500)
          k,
    ];
    expect(broken, isEmpty);
  });

  test('los textos fijos y los del tutorial tienen su audio', () {
    final fixed =
        (jsonDecode(
                  File('../tools/gen_voz/textos_fijos.json').readAsStringSync(),
                )
                as List)
            .cast<String>();
    final needed = [
      ...fixed,
      for (final s in tutorialSpecs.values) '${s.title}. ${s.text}',
      'Muy bien',
      'no',
      kTryAgain,
      kExitQuestion,
      kLockedLevel,
      kAskName,
      kCopyIt,
      kListenTapSyllable,
      kTapWord,
      kListenOrderSentence,
      kOrderWord,
      kBuildWord,
      kCongratulations,
      kFindPairs,
      kListenRepeat,
      ...allResultSpeech(),
    ];
    final missing = [
      for (final t in needed)
        if (!index.contains(audioKey(t))) t,
    ];
    expect(missing, isEmpty, reason: 'sin audio: $missing');
  });

  test('las frases nuevas están en textos_fijos.json (para generar el audio)', () {
    final fixed =
        (jsonDecode(
                  File('../tools/gen_voz/textos_fijos.json').readAsStringSync(),
                )
                as List)
            .cast<String>();
    final habladas = [
      ...allResultSpeech(),
      kTryAgain,
      kExitQuestion,
      kLockedLevel,
      kAskName,
      kCopyIt,
      kListenTapSyllable,
      kTapWord,
      kListenOrderSentence,
      kOrderWord,
      kBuildWord,
      kCongratulations,
      kFindPairs,
      kListenRepeat,
    ];
    expect(
      [for (final t in habladas) if (!fixed.contains(t)) t],
      isEmpty,
    );
  });
}

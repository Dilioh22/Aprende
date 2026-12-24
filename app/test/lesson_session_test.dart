import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/lesson_session.dart';
import 'package:silabilandia/domain/scoring.dart';

const _syl = SyllableListenActivity(syllable: 'ma', options: ['ma', 'me']);
const _img = ImageToWordActivity(word: 'mamá', options: ['mamá', 'sapo']);

LessonSession session() => LessonSession(const [
      LookActivity(),
      LearnActivity(),
      _syl,
      _img,
    ]);

void main() {
  test('empieza en la primera actividad con progreso 0', () {
    final s = session();
    expect(s.current, isA<LookActivity>());
    expect(s.progress, 0);
    expect(s.isFinished, isFalse);
  });

  test('completar avanza y sube el progreso', () {
    final s = session()..complete();
    expect(s.current, isA<LearnActivity>());
    expect(s.progress, 0.25);
  });

  test('Mira y Aprende no suman puntos', () {
    final s = session()
      ..complete()
      ..complete();
    expect(s.result().points, 0);
  });

  test('acierto a la primera suma base + bonus', () {
    final s = session()
      ..complete()
      ..complete()
      ..complete();
    expect(
      s.result().points,
      ScoreCalculator.basePoints + ScoreCalculator.firstTryBonus,
    );
  });

  test('fallos antes de acertar: solo base y se cuentan', () {
    final s = session()
      ..complete()
      ..complete()
      ..mistake()
      ..mistake()
      ..complete();
    final r = s.result();
    expect(r.points, ScoreCalculator.basePoints);
    expect(r.mistakes, 2);
  });

  test('los fallos de una actividad no contaminan la siguiente', () {
    final s = session()
      ..complete()
      ..complete()
      ..mistake()
      ..complete()
      ..complete();
    final r = s.result();
    expect(r.mistakes, 1);
    expect(
      r.points,
      ScoreCalculator.basePoints * 2 + ScoreCalculator.firstTryBonus,
    );
  });

  test('termina tras la última actividad', () {
    final s = session();
    for (var i = 0; i < 4; i++) {
      s.complete();
    }
    expect(s.isFinished, isTrue);
    expect(s.current, isNull);
    expect(s.progress, 1);
  });

  test('completar tras terminar no hace nada', () {
    final s = session();
    for (var i = 0; i < 6; i++) {
      s.complete();
    }
    expect(s.isFinished, isTrue);
    expect(
      s.result().points,
      2 * ScoreCalculator.basePoints + 2 * ScoreCalculator.firstTryBonus,
    );
  });

  test('una práctica no suma puntos ni fallos', () {
    final s = session()
      ..complete()
      ..complete()
      ..mistake()
      ..mistake()
      ..complete(practice: true);
    final r = s.result();
    expect(r.points, 0);
    expect(r.mistakes, 0);
    expect(s.current, isA<ImageToWordActivity>());
  });

  test('Repite no suma puntos: nadie la corrige', () {
    final s = LessonSession(const [RepeatActivity(syllable: 'ma')])..complete();
    expect(s.result().points, 0);
    expect(s.result().stars, 3);
  });

  test('activityTypeKey da una clave distinta por tipo', () {
    const all = <Activity>[
      LookActivity(),
      LearnActivity(),
      _syl,
      RepeatActivity(syllable: 'ma'),
      _img,
      MemoryActivity(cards: []),
      BuildWordActivity(word: 'mamá', syllables: ['ma', 'má']),
      OrderSentenceActivity(sentence: 'mi mamá'),
      TraceActivity(text: 'ma'),
    ];
    final keys = all.map(activityTypeKey).toSet();
    expect(keys, hasLength(9));
    expect(keys, {
      'look',
      'learn',
      'syllable',
      'repeat',
      'image',
      'memory',
      'build',
      'sentence',
      'trace',
    });
  });

  test('lista vacía está terminada de inmediato', () {
    final s = LessonSession(const []);
    expect(s.isFinished, isTrue);
    expect(s.progress, 1);
  });

  test('estrellas según fallos totales', () {
    final s = session()
      ..complete()
      ..complete();
    for (var i = 0; i < 6; i++) {
      s.mistake();
    }
    s
      ..complete()
      ..complete();
    expect(s.result().stars, 1);
  });

  test('los fallos de Aprende cuentan para las estrellas', () {
    final s = session()..complete();
    for (var i = 0; i < 6; i++) {
      s.mistake();
    }
    s
      ..complete()
      ..complete()
      ..complete();
    expect(s.result().stars, 1);
    final t = session()
      ..complete()
      ..mistake()
      ..complete();
    expect(t.result().points, 0);
  });

  test('la práctica de Aprende no cuenta fallos', () {
    final s = session()..complete();
    for (var i = 0; i < 6; i++) {
      s.mistake();
    }
    s.complete(practice: true);
    expect(s.result().mistakes, 0);
  });
}

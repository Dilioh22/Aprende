import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';

void main() {
  test('setMessage notifica una vez y no si es igual', () {
    final hud = LessonHud();
    var n = 0;
    hud.addListener(() => n++);
    hud.setMessage('Hola');
    hud.setMessage('Hola');
    expect(n, 1);
    expect(hud.message, 'Hola');
    hud.setMessage('Otro');
    expect(n, 2);
  });

  test('setSpeaker asigna y setSpeaker(null) limpia', () {
    final hud = LessonHud();
    var n = 0;
    hud.addListener(() => n++);
    void f() {}
    hud.setSpeaker(f);
    hud.setSpeaker(f);
    expect(n, 1);
    expect(hud.onSpeak, isNotNull);
    hud.setSpeaker(null);
    expect(hud.onSpeak, isNull);
    expect(n, 2);
  });
}

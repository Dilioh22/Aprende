import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/avatars.dart';

void main() {
  test('el avatar lalo es el búho', () {
    expect(avatarEmoji('lalo'), '🦉');
  });

  test('los avatares son todos distintos', () {
    expect(avatars.values.toSet(), hasLength(avatars.length));
  });
}

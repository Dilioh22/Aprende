import 'package:flutter/foundation.dart';

/// Estado compartido entre la actividad y el escenario de la lección: el
/// mensaje del globo del búho y la acción del botón de altavoz.
class LessonHud extends ChangeNotifier {
  String _message = '';
  String? _letters;
  VoidCallback? _onSpeak;

  String get message => _message;

  /// Final del mensaje que va con el tipo de letra del niño (null si nada).
  String? get letters => _letters;
  VoidCallback? get onSpeak => _onSpeak;

  void setMessage(String m, {String? letters}) {
    if (m == _message && letters == _letters) return;
    _message = m;
    _letters = letters;
    notifyListeners();
  }

  void setSpeaker(VoidCallback? f) {
    if (identical(f, _onSpeak)) return;
    _onSpeak = f;
    notifyListeners();
  }
}

import 'package:flutter/foundation.dart';

/// Estado compartido entre la actividad y el escenario de la lección: el
/// mensaje del globo del búho y la acción del botón de altavoz.
class LessonHud extends ChangeNotifier {
  String _message = '';
  VoidCallback? _onSpeak;

  String get message => _message;
  VoidCallback? get onSpeak => _onSpeak;

  void setMessage(String m) {
    if (m == _message) return;
    _message = m;
    notifyListeners();
  }

  void setSpeaker(VoidCallback? f) {
    if (identical(f, _onSpeak)) return;
    _onSpeak = f;
    notifyListeners();
  }
}

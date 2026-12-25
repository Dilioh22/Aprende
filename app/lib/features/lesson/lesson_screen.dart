import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/highlight.dart';
import 'package:silabilandia/domain/lesson_session.dart';
import 'package:silabilandia/domain/syllable_stats.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/exit_dialog.dart';
import 'package:silabilandia/features/lesson/lesson_frame.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/result_view.dart';
import 'package:silabilandia/features/lesson/tutorial_card.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Lección de un nivel: recorre sus actividades, puntúa y guarda el resultado.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({required this.levelId, super.key});

  final String levelId;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  LessonSession? _session;
  LaloMood _mood = LaloMood.idle;
  Timer? _moodTimer;

  /// La figura del nivel saluda un momento al entrar (solo una vez).
  bool _greeted = false;
  bool _saludando = false;
  Timer? _saludoTimer;
  bool _saved = false;
  int _attempt = 0;

  /// Tutoriales ya vistos por el jugador (null mientras se leen).
  Set<String>? _seen;
  bool _seenLoading = false;

  /// Respuestas recientes por sílaba (incluidas las de esta lección) y tipo de
  /// letra del jugador; se leen junto con los tutoriales.
  SyllableStats _stats = SyllableStats();
  LetterStyle _letterStyle = LetterStyle.lower;

  /// Tiempo desde la última respuesta o desde que empezó la actividad.
  final Stopwatch _answerTime = Stopwatch()..start();

  /// Tipo de actividad cuya tarjeta de tutorial ya se cerró en esta sesión.
  String? _tutorialDismissed;

  /// Falló la lectura de los tutoriales vistos (se muestra el error amable).
  bool _seenError = false;

  Future<void> _loadSeen(int playerId) async {
    try {
      final repo = ref.read(progressRepositoryProvider);
      final seen = <String>{};
      for (final key in tutorialSpecs.keys) {
        if (await repo.hasSeenTutorial(playerId, key)) seen.add(key);
      }
      final stats = await repo.syllables(playerId, currentBookId);
      final letterStyle = await ref
          .read(settingsRepositoryProvider)
          .watchLetterStyle(playerId)
          .first;
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _letterStyle = letterStyle;
        _seen = seen;
      });
    } on Object {
      if (mounted) setState(() => _seenError = true);
    }
  }

  /// Reintenta la carga completa (libro, jugador y tutoriales vistos).
  void _retry() {
    ref
      ..invalidate(bookProvider(currentBookId))
      ..invalidate(currentPlayerProvider);
    setState(() {
      _seenError = false;
      _seenLoading = false;
      _seen = null;
    });
  }

  Widget _errorScreen() => Scaffold(
    body: FriendlyError(onRetry: _retry, onBack: () => context.go('/')),
  );

  final LessonHud _hud = LessonHud();

  @override
  void dispose() {
    _moodTimer?.cancel();
    _saludoTimer?.cancel();
    _hud.dispose();
    super.dispose();
  }

  LessonSession _newSession(Book b, Level l) {
    final pool = b.niveles.expand((x) => x.palabrasConImagen).toSet().toList();
    return LessonSession(
      ActivityGenerator().generate(
        l,
        distractorPool: pool,
        allLevels: b.niveles,
        stats: _stats,
      ),
    );
  }

  void _recordSyllable(
    int playerId,
    Level level,
    Activity activity,
    String syllable, {
    required bool correct,
  }) {
    _stats.add(syllable, correct: correct);
    unawaited(
      ref
          .read(progressRepositoryProvider)
          .recordAttempt(
            playerId: playerId,
            bookId: currentBookId,
            levelId: level.id,
            activityType: activityTypeKey(activity),
            itemId: foldSyllable(syllable),
            correct: correct,
            millis: _answerTime.elapsedMilliseconds,
          ),
    );
    _answerTime.reset();
  }

  void _setMood(LaloMood mood, {Duration? revertAfter}) {
    _moodTimer?.cancel();
    setState(() => _mood = mood);
    if (revertAfter != null) {
      _moodTimer = Timer(revertAfter, () {
        if (mounted) setState(() => _mood = LaloMood.idle);
      });
    }
  }

  void _finish(
    Book b,
    Level level,
    int playerId,
    LessonSession s,
    LevelClosing closing,
  ) {
    if (_saved) return;
    _saved = true;
    unawaited(
      ref
          .read(progressRepositoryProvider)
          .recordLevelResult(
            playerId: playerId,
            bookId: currentBookId,
            levelId: level.id,
            result: s.result(),
          ),
    );
    unawaited(
      ref
          .read(speechServiceProvider)
          .speak(resultSpeech(s.result().stars, closing)),
    );
    _setMood(LaloMood.happy);
  }

  /// Salir al mapa: si el nivel no terminó, antes se pregunta (se perdería el
  /// avance).
  Future<void> _requestExit(Level level, {required bool finished}) async {
    if (!finished) {
      final leave = await confirmExitLesson(
        context,
        ref.read(speechServiceProvider),
        level: level,
      );
      if (!leave || !mounted) return;
    }
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final book = ref.watch(bookProvider(currentBookId));
    final player = ref.watch(currentPlayerProvider);

    final error = book.error ?? player.error;
    if (error != null) {
      return _errorScreen();
    }
    if (player.hasValue && player.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/players');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final b = book.value;
    final p = player.value;
    if (b == null || p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final ordered = [...b.niveles]..sort((x, y) => x.orden.compareTo(y.orden));
    final at = ordered.indexWhere((l) => l.id == widget.levelId);
    if (at < 0) {
      return const Scaffold(body: Center(child: Text('Nivel no encontrado')));
    }
    final level = ordered[at];
    final next = at + 1 < ordered.length ? ordered[at + 1] : null;
    final closing = closingOf(level, next);
    final speech = ref.read(speechServiceProvider);

    if (_seenError) return _errorScreen();
    final seen = _seen;
    if (seen == null) {
      if (!_seenLoading) {
        _seenLoading = true;
        unawaited(_loadSeen(p.id));
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final s = _session ??= _newSession(b, level);

    // La primera vez que aparece un tipo de actividad: tarjeta de tutorial y
    // luego una práctica sin puntos.
    final cur = s.current;
    final typeKey = cur == null ? null : activityTypeKey(cur);
    final needsTutorial = typeKey != null && !seen.contains(typeKey);
    final showCard = needsTutorial && _tutorialDismissed != typeKey;
    final practice = needsTutorial && !showCard;

    final figura = level.figura;
    if (figura != null && !_greeted) {
      _greeted = true;
      // Si la tarjeta de tutorial ya está hablando, no se le pisa la voz.
      final decir = !showCard;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _saludando = true);
        if (decir) unawaited(speech.speak(figura.saludo));
        _saludoTimer = Timer(const Duration(milliseconds: 2600), () {
          if (mounted) setState(() => _saludando = false);
        });
      });
    }

    final Widget body;
    if (s.isFinished) {
      body = ResultView(
        book: b,
        level: level,
        result: s.result(),
        hasNext: next != null,
        closing: closing,
        onMap: () => context.go('/'),
        onRepeat: () => setState(() {
          _session = _newSession(b, level);
          _saved = false;
          _attempt++;
          _mood = LaloMood.idle;
        }),
        onNext: () => context.pushReplacement('/level/${next!.id}'),
      );
    } else {
      body = KeyedSubtree(
        key: ValueKey('$_attempt-${s.index}'),
        child: Padding(
          padding: const EdgeInsets.all(Tokens.s16),
          child: Center(
            child: SingleChildScrollView(
              child: buildActivityView(
                s.current!,
                ActivityContext(
                  book: b,
                  level: level,
                  speech: speech,
                  hud: _hud,
                  onMistake: () {
                    s.mistake();
                    _setMood(
                      LaloMood.sad,
                      revertAfter: const Duration(milliseconds: 700),
                    );
                  },
                  onCheer: () => _setMood(
                    LaloMood.happy,
                    revertAfter: const Duration(milliseconds: 600),
                  ),
                  // En la práctica se aprende a jugar: no dice nada de la
                  // sílaba.
                  onSyllable: practice
                      ? null
                      : (syllable, {required correct}) => _recordSyllable(
                          p.id,
                          level,
                          cur!,
                          syllable,
                          correct: correct,
                        ),
                  onDone: () {
                    if (practice) {
                      seen.add(typeKey);
                      unawaited(
                        ref
                            .read(progressRepositoryProvider)
                            .markTutorialSeen(p.id, typeKey),
                      );
                    }
                    s.complete(practice: practice);
                    _answerTime.reset();
                    if (s.isFinished) {
                      _finish(b, level, p.id, s, closing);
                    } else {
                      _setMood(
                        LaloMood.happy,
                        revertAfter: const Duration(milliseconds: 600),
                      );
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      );
    }

    var shown = body;
    if (showCard) {
      shown = Padding(
        padding: const EdgeInsets.all(Tokens.s16),
        child: Center(
          child: SingleChildScrollView(
            child: TutorialCard(
              key: ValueKey('tutorial-$typeKey'),
              typeKey: typeKey,
              speech: speech,
              showMascot: figura == null,
              onStart: () => setState(() => _tutorialDismissed = typeKey),
            ),
          ),
        ),
      );
    } else if (practice) {
      shown = Column(
        children: [
          const _PracticeBanner(),
          Expanded(child: body),
        ],
      );
    }

    final tutorialTitle = showCard ? tutorialSpecs[typeKey]?.title : null;

    final screen = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit(level, finished: s.isFinished));
      },
      child: LessonFrame(
        progress: s.progress,
        finished: s.isFinished,
        onClose: () => unawaited(_requestExit(level, finished: s.isFinished)),
        stage: ListenableBuilder(
          listenable: _hud,
          builder: (_, _) => LessonStage(
            mood: _mood,
            levelId: level.id,
            figura: figura,
            figuraEstado: _saludando
                ? FiguraEstado.saludo
                : figuraEstadoDeMood(_mood, terminado: s.isFinished),
            message: s.isFinished
                ? resultMessage(s.result().stars)
                : (tutorialTitle ?? _hud.message),
            letters: s.isFinished || showCard ? null : _hud.letters,
            // La tarjeta de tutorial trae su propio altavoz.
            onSpeak: s.isFinished
                ? () => unawaited(
                    speech.speak(resultSpeech(s.result().stars, closing)),
                  )
                : (showCard ? null : _hud.onSpeak),
          ),
        ),
        child: shown,
      ),
    );
    return LetterStyleScope(letterStyle: _letterStyle, child: screen);
  }
}

/// Aviso de que el ejercicio actual es de práctica (no suma puntos).
class _PracticeBanner extends StatelessWidget {
  const _PracticeBanner();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: Tokens.s16),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: Tokens.accent,
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Text(
      kPracticing,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: Tokens.fontSmall, fontWeight: FontWeight.bold),
    ),
  );
}

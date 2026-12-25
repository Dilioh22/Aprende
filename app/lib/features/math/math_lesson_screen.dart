import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/math/math_activity.dart';
import 'package:silabilandia/domain/math/math_generator.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/exit_dialog.dart';
import 'package:silabilandia/features/lesson/lesson_frame.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/result_view.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/math/math_views.dart';

final mathGeneratorProvider = Provider<MathGenerator>((_) => MathGenerator());

/// Lección de Matemáticas: un nivel del mapa o el repaso de una tabla.
class MathLessonScreen extends ConsumerStatefulWidget {
  const MathLessonScreen({required this.levelId, super.key});

  final String levelId;

  @override
  ConsumerState<MathLessonScreen> createState() => _MathLessonScreenState();
}

class _MathLessonScreenState extends ConsumerState<MathLessonScreen> {
  final LessonHud _hud = LessonHud();
  late final MathLevel? _level = mathLevelById(widget.levelId);
  List<MathActivity> _activities = const [];
  ScoreCalculator _score = ScoreCalculator();
  int _index = 0;
  int _attempt = 0;

  /// Fallos en el ejercicio actual.
  int _misses = 0;
  LaloMood _mood = LaloMood.idle;
  Timer? _moodTimer;

  /// Objeto que felicita al final.
  late final MathItem _sticker =
      MathItem.values[Random().nextInt(MathItem.values.length)];

  bool get _finished => _index >= _activities.length;

  /// Las tablas no están en el mapa: al salir se vuelve a ellas.
  bool get _isTable => _level?.world == 0;

  MathLevel? get _next {
    if (_isTable) {
      final n = kTables.indexWhere((t) => tableLevelId(t) == widget.levelId);
      return n + 1 < kTables.length ? tableLevel(kTables[n + 1]) : null;
    }
    final at = mathLevels.indexWhere((l) => l.id == widget.levelId);
    return at + 1 < mathLevels.length ? mathLevels[at + 1] : null;
  }

  LevelClosing get _closing => !_isTable && _next?.world != _level!.world
      ? LevelClosing.world
      : LevelClosing.none;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    final level = _level;
    if (level == null) return;
    _activities = ref.read(mathGeneratorProvider).generate(level);
    _score = ScoreCalculator();
    _index = 0;
    _misses = 0;
  }

  @override
  void dispose() {
    _moodTimer?.cancel();
    _hud.dispose();
    super.dispose();
  }

  void _setMood(LaloMood mood) {
    _moodTimer?.cancel();
    setState(() => _mood = mood);
    _moodTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _mood = LaloMood.idle);
    });
  }

  void _done(int playerId) {
    // Conocer un número es enseñanza: no da puntos.
    if (_activities[_index] is! MeetNumber) {
      _score.answer(correctOnFirstTry: _misses == 0, mistakes: _misses);
    }
    _hud.setSpeaker(null);
    setState(() {
      _misses = 0;
      _index++;
    });
    _setMood(LaloMood.happy);
    if (!_finished) return;
    final result = _score.result();
    unawaited(
      ref
          .read(progressRepositoryProvider)
          .recordLevelResult(
            playerId: playerId,
            bookId: mathBookId,
            levelId: widget.levelId,
            result: result,
          ),
    );
    unawaited(
      ref
          .read(speechServiceProvider)
          .speak(resultSpeech(result.stars, _closing)),
    );
  }

  void _leave() => context.go(_isTable ? '/tablas' : '/matematicas');

  Future<void> _requestExit() async {
    if (!_finished) {
      final leave = await confirmExitLesson(
        context,
        ref.read(speechServiceProvider),
      );
      if (!leave || !mounted) return;
    }
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(currentPlayerProvider);
    if (player.hasError || _level == null) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref.invalidate(currentPlayerProvider),
          onBack: () => context.go('/matematicas'),
        ),
      );
    }
    if (player.hasValue && player.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/players');
      });
    }
    final p = player.value;
    if (p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final speech = ref.read(speechServiceProvider);
    final result = _score.result();
    final next = _next;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestExit());
      },
      child: LessonFrame(
        progress: _index / _activities.length,
        finished: _finished,
        onClose: () => unawaited(_requestExit()),
        stage: ListenableBuilder(
          listenable: _hud,
          builder: (_, _) => LessonStage(
            mood: _mood,
            message: _finished ? resultMessage(result.stars) : _hud.message,
            onSpeak: _finished
                ? () => unawaited(
                    speech.speak(resultSpeech(result.stars, _closing)),
                  )
                : _hud.onSpeak,
          ),
        ),
        child: _finished
            ? ResultView(
                result: result,
                sticker: Objeto3d(
                  item: _sticker,
                  size: 130,
                ),
                hasNext: next != null,
                closing: _closing,
                onMap: _leave,
                onRepeat: () => setState(() {
                  _attempt++;
                  _start();
                }),
                onNext: () => context.pushReplacement('/mate/${next!.id}'),
              )
            : KeyedSubtree(
                key: ValueKey('$_attempt-$_index'),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Tokens.s16),
                    child: buildMathView(
                      _activities[_index],
                      LessonContext(
                        speech: speech,
                        hud: _hud,
                        onMistake: () {
                          _misses++;
                          _setMood(LaloMood.sad);
                        },
                        onDone: () => _done(p.id),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

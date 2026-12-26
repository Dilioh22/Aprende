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
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_generator.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/games/emotion_views.dart';
import 'package:silabilandia/features/games/first_letter_view.dart';
import 'package:silabilandia/features/games/logic_views.dart';
import 'package:silabilandia/features/games/memory_game_view.dart';
import 'package:silabilandia/features/games/puzzle_view.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/exit_dialog.dart';
import 'package:silabilandia/features/lesson/lesson_frame.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/result_view.dart';
import 'package:silabilandia/features/map/map_providers.dart';

final gameGeneratorProvider = Provider<GameGenerator>((_) => GameGenerator());

/// Los ejercicios que se arrastran o llenan la tarjeta no van en un scroll.
bool _fillsCard(GameActivity a) =>
    a is MemoryGame || a is PuzzleGame || a is SortGame || a is FirstLetterGame;

Widget buildGameView(GameActivity activity, LessonContext ctx) {
  final view = switch (activity) {
    final MemoryGame a => MemoryGameView(activity: a, ctx: ctx),
    final PuzzleGame a => PuzzleView(activity: a, ctx: ctx),
    final SeriesGame a => SeriesView(activity: a, ctx: ctx),
    final ShadowGame a => ShadowView(activity: a, ctx: ctx),
    final OddGame a => OddView(activity: a, ctx: ctx),
    final SortGame a => SortView(activity: a, ctx: ctx),
    final FirstLetterGame a => FirstLetterView(activity: a, ctx: ctx),
    final MeetEmotionGame a => MeetEmotionView(activity: a, ctx: ctx),
    final PickEmotionGame a => PickEmotionView(activity: a, ctx: ctx),
    final SituationGame a => SituationView(activity: a, ctx: ctx),
  };
  if (_fillsCard(activity)) return view;
  return Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Tokens.s16),
      child: view,
    ),
  );
}

/// Un nivel de la sección Juegos.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({required this.levelId, super.key});

  final String levelId;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  final LessonHud _hud = LessonHud();
  late final GameLevel? _level = gameLevelById(widget.levelId);
  List<GameActivity> _activities = const [];
  ScoreCalculator _score = ScoreCalculator();
  int _index = 0;
  int _attempt = 0;
  int _misses = 0;
  LaloMood _mood = LaloMood.idle;
  Timer? _moodTimer;
  late final MathItem _sticker =
      MathItem.values[Random().nextInt(MathItem.values.length)];

  bool get _finished => _index >= _activities.length;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    final level = _level;
    if (level == null) return;
    _activities = ref.read(gameGeneratorProvider).generate(level);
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
    final free = _level!.game.alwaysThreeStars;
    _score.answer(
      correctOnFirstTry: free || _misses == 0,
      mistakes: _misses,
    );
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
            bookId: gamesBookId,
            levelId: widget.levelId,
            result: result,
          ),
    );
    unawaited(
      ref
          .read(speechServiceProvider)
          .speak(resultSpeech(result.stars, LevelClosing.none)),
    );
  }

  void _leave() => context.go(
    _level == null ? '/juegos' : '/juegos/${_level.game.name}',
  );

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
    final level = _level;
    if (player.hasError || level == null) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref.invalidate(currentPlayerProvider),
          onBack: () => context.go('/juegos'),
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
    final next = nextGameLevel(level);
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
                    speech.speak(resultSpeech(result.stars, LevelClosing.none)),
                  )
                : _hud.onSpeak,
          ),
        ),
        child: _finished
            ? ResultView(
                result: result,
                sticker: Objeto3d(item: _sticker, size: 130),
                hasNext: next != null,
                onMap: _leave,
                onRepeat: () => setState(() {
                  _attempt++;
                  _start();
                }),
                onNext: () => context.pushReplacement('/juego/${next!.id}'),
              )
            : KeyedSubtree(
                key: ValueKey('$_attempt-$_index'),
                child: buildGameView(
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
    );
  }
}

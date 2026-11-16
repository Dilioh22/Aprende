import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/activity_generator.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/lesson_session.dart';
import 'package:silabilandia/domain/level_icon.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/activity_views.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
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
  bool _saved = false;
  int _attempt = 0;

  /// Tutoriales ya vistos por el jugador (null mientras se leen).
  Set<String>? _seen;
  bool _seenLoading = false;

  /// Tipo de actividad cuya tarjeta de tutorial ya se cerró en esta sesión.
  String? _tutorialDismissed;

  Future<void> _loadSeen(int playerId) async {
    final repo = ref.read(progressRepositoryProvider);
    final seen = <String>{};
    for (final key in tutorialSpecs.keys) {
      if (await repo.hasSeenTutorial(playerId, key)) seen.add(key);
    }
    if (mounted) setState(() => _seen = seen);
  }

  final LessonHud _hud = LessonHud();

  @override
  void dispose() {
    _moodTimer?.cancel();
    _hud.dispose();
    super.dispose();
  }

  LessonSession _newSession(Book b, Level l) {
    final pool = b.niveles.expand((x) => x.palabrasConImagen).toSet().toList();
    return LessonSession(ActivityGenerator().generate(l, distractorPool: pool));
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

  void _finish(Book b, Level level, int playerId, LessonSession s) {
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
    unawaited(ref.read(speechServiceProvider).speak('Felicitaciones'));
    _setMood(LaloMood.happy);
  }

  @override
  Widget build(BuildContext context) {
    final book = ref.watch(bookProvider(currentBookId));
    final player = ref.watch(currentPlayerProvider);

    final error = book.error ?? player.error;
    if (error != null) {
      return Scaffold(body: Center(child: Text('No se pudo abrir: $error')));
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
    final s = _session ??= _newSession(b, level);
    final speech = ref.read(speechServiceProvider);

    final seen = _seen;
    if (seen == null) {
      if (!_seenLoading) {
        _seenLoading = true;
        unawaited(_loadSeen(p.id));
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // La primera vez que aparece un tipo de actividad: tarjeta de tutorial y
    // luego una práctica sin puntos.
    final cur = s.current;
    final typeKey = cur == null ? null : activityTypeKey(cur);
    final needsTutorial = typeKey != null && !seen.contains(typeKey);
    final showCard = needsTutorial && _tutorialDismissed != typeKey;
    final practice = needsTutorial && !showCard;

    final Widget body;
    if (s.isFinished) {
      body = _ResultView(
        book: b,
        level: level,
        result: s.result(),
        hasNext: next != null,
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
                    if (s.isFinished) {
                      _finish(b, level, p.id, s);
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

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Tokens.sky,
              Tokens.skyLight,
              Tokens.grassLight,
              Tokens.grass,
            ],
            stops: [0, 0.45, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _TopBar(
                progress: s.progress,
                onClose: () => context.go('/'),
              ),
              ListenableBuilder(
                listenable: _hud,
                builder: (_, _) => _Stage(
                  mood: _mood,
                  message: s.isFinished
                      ? '¡Felicitaciones!'
                      : (tutorialTitle ?? _hud.message),
                  // La tarjeta de tutorial trae su propio altavoz.
                  onSpeak: s.isFinished
                      ? () => unawaited(speech.speak('Felicitaciones'))
                      : (showCard ? null : _hud.onSpeak),
                ),
              ),
              if (s.isFinished)
                Expanded(child: shown)
              else
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(
                      Tokens.s16,
                      Tokens.s8,
                      Tokens.s16,
                      Tokens.s16,
                    ),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Tokens.cream,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Tokens.white, width: 5),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, offset: Offset(0, 8)),
                      ],
                    ),
                    child: shown,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Escenario: el búho con su globo de diálogo y el altavoz.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.mood,
    required this.message,
    required this.onSpeak,
  });

  final LaloMood mood;
  final String message;
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Tokens.s16),
    child: Row(
      children: [
        LaloMascot(mood: mood, size: 92),
        const SizedBox(width: Tokens.s4),
        CustomPaint(
          size: const Size(12, 20),
          painter: _BubbleTail(),
        ),
        Expanded(
          child: Container(
            key: const Key('lesson-bubble'),
            constraints: const BoxConstraints(minHeight: Tokens.minTouch),
            padding: const EdgeInsets.all(Tokens.s8),
            decoration: BoxDecoration(
              color: Tokens.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(color: Colors.black26, offset: Offset(0, 4)),
              ],
            ),
            child: Row(
              children: [
                if (onSpeak != null) ...[
                  _StageSpeaker(onTap: onSpeak!),
                  const SizedBox(width: Tokens.s8),
                ],
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 18.4,
                      fontWeight: FontWeight.bold,
                      color: Tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Flecha del globo, apuntando al búho (a la izquierda).
class _BubbleTail extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Tokens.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StageSpeaker extends StatelessWidget {
  const _StageSpeaker({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Escuchar otra vez',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: Tokens.minTouch,
        height: Tokens.minTouch,
        decoration: const BoxDecoration(
          color: Color(0xFF3A86FF),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black26, offset: Offset(0, 4)),
          ],
        ),
        child: const Icon(
          Icons.volume_up_rounded,
          size: 34,
          color: Tokens.white,
        ),
      ),
    ),
  );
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
      '¡Practicamos! Aquí no se pierden puntos',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.progress,
    required this.onClose,
  });

  final double progress;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Tokens.s16,
      vertical: Tokens.s8,
    ),
    child: Row(
      children: [
        Semantics(
          button: true,
          label: 'Salir al mapa',
          excludeSemantics: true,
          onTap: onClose,
          child: GestureDetector(
            onTap: onClose,
            child: Container(
              width: Tokens.minTouch,
              height: Tokens.minTouch,
              decoration: const BoxDecoration(
                color: Tokens.accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black26, offset: Offset(0, 4)),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 32,
                color: Tokens.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: Tokens.s16),
        Expanded(
          child: Semantics(
            label: 'Avance ${(progress * 100).round()} por ciento',
            excludeSemantics: true,
            child: Container(
              height: 22,
              decoration: BoxDecoration(
                color: Tokens.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Tokens.white, width: 3),
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: const Duration(milliseconds: 500),
                builder: (_, v, _) => FractionallySizedBox(
                  widthFactor: v.clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        end: Alignment(-0.85, 0),
                        colors: [Tokens.success, Color(0xFF6FD882)],
                        stops: [0.5, 0.5],
                        tileMode: TileMode.repeated,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ResultView extends StatefulWidget {
  const _ResultView({
    required this.book,
    required this.level,
    required this.result,
    required this.hasNext,
    required this.onMap,
    required this.onRepeat,
    required this.onNext,
  });

  final Book book;
  final Level level;
  final LevelResult result;
  final bool hasNext;
  final VoidCallback onMap;
  final VoidCallback onRepeat;
  final VoidCallback onNext;

  @override
  State<_ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<_ResultView> {
  final _starsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Una sola vez por pantalla final; los rebuilds no lo repiten.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final origin = _starsKey.currentContext;
      if (mounted && origin != null) burstConfetti(origin);
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final reduce = MediaQuery.of(context).disableAnimations;
    final word = levelIconWord(widget.level, widget.book.imagenes);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Tokens.s24),
        child: Column(
          children: [
            if (word != null) ...[
              WordImage(
                book: widget.book,
                word: word,
                size: 130,
                borderColor: const Color(0xFFFFE08A),
                borderWidth: 4,
              ),
              const SizedBox(height: Tokens.s16),
            ],
            Semantics(
              key: _starsKey,
              label: '${result.stars} estrellas',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    _AnimatedStar(
                      earned: i < result.stars,
                      delay: Duration(milliseconds: 300 * i),
                      animate: !reduce,
                    ),
                ],
              ),
            ),
            const SizedBox(height: Tokens.s16),
            Text(
              '${result.points} puntos',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Tokens.ink,
              ),
            ),
            const SizedBox(height: Tokens.s8),
            const Text(
              '¡Ganaste un sticker!',
              style: TextStyle(fontSize: 20, color: Tokens.ink),
            ),
            const SizedBox(height: Tokens.s24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Tokens.s16,
              runSpacing: Tokens.s16,
              children: [
                _ResultButton(
                  icon: Icons.replay_rounded,
                  label: 'Repetir',
                  color: const Color(0xFF3A86FF),
                  onTap: widget.onRepeat,
                ),
                _ResultButton(
                  icon: Icons.map_rounded,
                  label: 'Mapa',
                  color: Tokens.success,
                  onTap: widget.onMap,
                ),
                if (widget.hasNext)
                  _ResultButton(
                    icon: Icons.arrow_forward_rounded,
                    label: 'Siguiente',
                    color: Tokens.danger,
                    onTap: widget.onNext,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedStar extends StatelessWidget {
  const _AnimatedStar({
    required this.earned,
    required this.delay,
    required this.animate,
  });

  final bool earned;
  final Duration delay;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final star = Icon(
      Icons.star_rounded,
      size: 80,
      color: earned ? Tokens.accent : const Color(0x66FFFFFF),
    );
    if (!earned || !animate) return star;
    return star
        .animate(delay: delay)
        .scale(
          begin: Offset.zero,
          end: const Offset(1, 1),
          duration: 500.ms,
          curve: Curves.elasticOut,
        );
  }
}

class _ResultButton extends StatelessWidget {
  const _ResultButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Tokens.white, width: 5),
          boxShadow: const [
            BoxShadow(color: Colors.black26, offset: Offset(0, 5)),
          ],
        ),
        child: Icon(icon, size: 44, color: Tokens.white),
      ),
    ),
  );
}

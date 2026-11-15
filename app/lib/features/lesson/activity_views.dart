import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/lesson_hud.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

/// Lo que cada vista necesita del exterior.
class ActivityContext {
  const ActivityContext({
    required this.book,
    required this.level,
    required this.speech,
    required this.hud,
    required this.onMistake,
    required this.onDone,
  });

  final Book book;
  final Level level;
  final SpeechService speech;

  /// Mensaje del globo y altavoz del escenario de la lección.
  final LessonHud hud;

  /// Se llama en cada fallo.
  final VoidCallback onMistake;

  /// Se llama cuando la actividad quedó resuelta (tras una breve pausa).
  final VoidCallback onDone;

  void say(String text) => unawaited(speech.speak(text));

  /// Fija el mensaje del globo y el altavoz (llamar tras el primer frame).
  void announce(String message, VoidCallback? speaker) {
    hud
      ..setMessage(message)
      ..setSpeaker(speaker);
  }
}

/// Elige la vista según el tipo de actividad (`switch` exhaustivo).
Widget buildActivityView(
  Activity activity,
  ActivityContext ctx,
) => switch (activity) {
  LookActivity() => LookView(ctx: ctx),
  LearnActivity() => LearnView(ctx: ctx),
  SyllableListenActivity() => SyllableListenView(activity: activity, ctx: ctx),
  ImageToWordActivity() => ImageToWordView(activity: activity, ctx: ctx),
  BuildWordActivity() => BuildWordView(activity: activity, ctx: ctx),
  OrderSentenceActivity() => OrderSentenceView(activity: activity, ctx: ctx),
};

const _doneDelay = Duration(milliseconds: 900);
const _wrongFlash = Duration(milliseconds: 450);

/// Resuelve la actividad una sola vez y avisa tras una pausa para celebrar.
mixin _Solvable<T extends StatefulWidget> on State<T> {
  bool solved = false;
  Timer? _timer;
  Timer? _flashTimer;

  /// Quita el destello de error tras una pausa (se cancela al salir).
  void flash(VoidCallback clear) {
    _flashTimer?.cancel();
    _flashTimer = Timer(_wrongFlash, () {
      if (mounted) setState(clear);
    });
  }

  void solve(VoidCallback onDone) {
    if (solved) return;
    setState(() => solved = true);
    _timer = Timer(_doneDelay, () {
      if (mounted) onDone();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flashTimer?.cancel();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Piezas comunes
// ---------------------------------------------------------------------------

/// Dibujo de una palabra (JPG o SVG). No revela la palabra a lectores de
/// pantalla: en "imagen → palabra" sería la respuesta.
class WordImage extends StatelessWidget {
  const WordImage({
    required this.book,
    required this.word,
    this.size = 170,
    super.key,
  });

  final Book book;
  final String word;
  final double size;

  @override
  Widget build(BuildContext context) {
    final path = book.imagenes[word];
    final Widget child;
    if (path == null) {
      child = Center(
        child: Text(word, style: const TextStyle(fontSize: 32)),
      );
    } else if (path.endsWith('.svg')) {
      child = Padding(
        padding: const EdgeInsets.all(Tokens.s8),
        child: SvgPicture.asset(path),
      );
    } else {
      child = Image.asset(path, fit: BoxFit.cover);
    }
    return Semantics(
      label: 'Dibujo',
      image: true,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Tokens.white,
          borderRadius: BorderRadius.circular(Tokens.radiusL),
          border: Border.all(color: Tokens.white, width: 5),
          boxShadow: const [
            BoxShadow(color: Colors.black26, offset: Offset(0, 5)),
          ],
        ),
        child: child,
      ),
    );
  }
}

class SpeakerButton extends StatelessWidget {
  const SpeakerButton({required this.onTap, super.key});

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
          color: Tokens.accent,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black26, offset: Offset(0, 4)),
          ],
        ),
        child: const Icon(
          Icons.volume_up_rounded,
          size: 34,
          color: Tokens.ink,
        ),
      ),
    ),
  );
}

/// Casillas donde se van colocando sílabas o palabras.
class _Slots extends StatelessWidget {
  const _Slots({required this.filled, required this.total});

  final List<String> filled;
  final int total;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: Tokens.s8,
    runSpacing: Tokens.s8,
    children: [
      for (var i = 0; i < total; i++)
        Container(
          constraints: const BoxConstraints(
            minWidth: Tokens.minTouch,
            minHeight: 56,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: i < filled.length ? Tokens.success : const Color(0x66FFFFFF),
            borderRadius: BorderRadius.circular(Tokens.radiusM),
            border: Border.all(color: Tokens.white, width: 3),
          ),
          alignment: Alignment.center,
          child: Text(
            i < filled.length ? filled[i] : '',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Tokens.white,
            ),
          ),
        ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Actividades
// ---------------------------------------------------------------------------

/// Mira y escucha el dibujo del nivel.
class LookView extends StatefulWidget {
  const LookView({required this.ctx, super.key});

  final ActivityContext ctx;

  @override
  State<LookView> createState() => _LookViewState();
}

class _LookViewState extends State<LookView>
    with SingleTickerProviderStateMixin {
  late final String _word = widget.ctx.level.palabrasConImagen.isNotEmpty
      ? widget.ctx.level.palabrasConImagen.first
      : widget.ctx.level.etiqueta;

  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  bool _bobStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _bob
        ..stop()
        ..value = 0.5;
      _bobStarted = false;
    } else if (!_bobStarted) {
      _bobStarted = true;
      unawaited(_bob.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.ctx
        ..announce('Mira y escucha', () => widget.ctx.say(_word))
        ..say(_word);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctx;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Tokens.s16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Tokens.white, width: 5),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFBFE9FF),
            Color(0xFFE8F8FF),
            Color(0xFF8FDC6A),
            Color(0xFF6CC24A),
          ],
          stops: [0, 0.55, 0.55, 1],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _bob,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, 8 * (2 * _bob.value - 1)),
              child: child,
            ),
            child: GestureDetector(
              onTap: () => c.say(_word),
              child: WordImage(book: c.book, word: _word, size: 230),
            ),
          ),
          const SizedBox(height: Tokens.s16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
            decoration: BoxDecoration(
              color: Tokens.white,
              borderRadius: BorderRadius.circular(Tokens.radiusL),
              border: Border.all(color: const Color(0xFFFFE08A), width: 4),
            ),
            child: Text(
              _word,
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: Tokens.pink,
              ),
            ),
          ),
          const SizedBox(height: Tokens.s16),
          OptionButton(
            label: 'Seguir ▶',
            fontSize: 24,
            color: Tokens.optionColors[3],
            onTap: c.onDone,
          ),
        ],
      ),
    );
  }
}

/// Aprende: toca la sílaba o palabra que se pide.
class LearnView extends StatefulWidget {
  const LearnView({required this.ctx, super.key});

  final ActivityContext ctx;

  @override
  State<LearnView> createState() => _LearnViewState();
}

class _LearnViewState extends State<LearnView> with _Solvable<LearnView> {
  late final List<String> _items;
  late final List<String> _queue;
  final Set<String> _found = {};
  String? _wrong;

  @override
  void initState() {
    super.initState();
    final l = widget.ctx.level;
    final words = l.palabrasConImagen.take(6).toList();
    _items = [...l.silabas, ...words];
    _queue = ([..._items]..shuffle(Random()));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _askNext();
    });
  }

  String? get _target =>
      _found.length < _queue.length ? _queue[_found.length] : null;

  void _askNext() {
    final t = _target;
    if (t != null) widget.ctx.say(t);
    _syncHud();
  }

  void _syncHud() {
    final t = _target;
    if (t == null) {
      widget.ctx.announce('¡Muy bien!', null);
      return;
    }
    final kind = widget.ctx.level.silabas.contains(t) ? 'sílaba' : 'palabra';
    widget.ctx.announce('Toca la $kind: $t', _askNext);
  }

  void _tap(String item) {
    if (solved) return;
    if (item == _target) {
      setState(() => _found.add(item));
      if (_target == null) {
        _syncHud();
        widget.ctx.say('Muy bien');
        solve(widget.ctx.onDone);
      } else {
        _askNext();
      }
    } else if (!_found.contains(item)) {
      widget.ctx.onMistake();
      setState(() => _wrong = item);
      flash(() => _wrong = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s8,
          runSpacing: Tokens.s8,
          children: [
            for (final item in _items)
              OptionButton(
                label: item,
                fontSize: 24,
                state: _found.contains(item)
                    ? OptionState.right
                    : (_wrong == item ? OptionState.wrong : OptionState.idle),
                onTap: () => _tap(item),
              ),
          ],
        ),
        const SizedBox(height: Tokens.s16),
        Text(
          '✔ ${_found.length} de ${_queue.length}',
          style: const TextStyle(fontSize: 18, color: Tokens.ink),
        ),
      ],
    );
  }
}

/// Escucha una sílaba y tócala.
class SyllableListenView extends StatefulWidget {
  const SyllableListenView({
    required this.activity,
    required this.ctx,
    super.key,
  });

  final SyllableListenActivity activity;
  final ActivityContext ctx;

  @override
  State<SyllableListenView> createState() => _SyllableListenViewState();
}

class _SyllableListenViewState extends State<SyllableListenView>
    with _Solvable<SyllableListenView> {
  String? _wrong;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final syl = widget.activity.syllable;
      widget.ctx
        ..announce('Escucha y toca', () => widget.ctx.say(syl))
        ..say(syl);
    });
  }

  void _tap(String option) {
    if (solved) return;
    if (option == widget.activity.syllable) {
      solve(widget.ctx.onDone);
    } else {
      widget.ctx.onMistake();
      setState(() => _wrong = option);
      flash(() => _wrong = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s16,
          runSpacing: Tokens.s16,
          children: [
            for (final o in a.options)
              OptionButton(
                label: o,
                fontSize: 36,
                state: solved && o == a.syllable
                    ? OptionState.right
                    : (_wrong == o ? OptionState.wrong : OptionState.idle),
                onTap: () => _tap(o),
              ),
          ],
        ),
      ],
    );
  }
}

/// Ve el dibujo y elige cómo se llama.
class ImageToWordView extends StatefulWidget {
  const ImageToWordView({required this.activity, required this.ctx, super.key});

  final ImageToWordActivity activity;
  final ActivityContext ctx;

  @override
  State<ImageToWordView> createState() => _ImageToWordViewState();
}

class _ImageToWordViewState extends State<ImageToWordView>
    with _Solvable<ImageToWordView> {
  String? _wrong;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.ctx.announce(
        '¿Cómo se llama?',
        () => widget.ctx.say(widget.activity.word),
      );
    });
  }

  void _tap(String option) {
    if (solved) return;
    if (option == widget.activity.word) {
      widget.ctx.say(option);
      solve(widget.ctx.onDone);
    } else {
      widget.ctx.onMistake();
      setState(() => _wrong = option);
      flash(() => _wrong = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        WordImage(book: widget.ctx.book, word: a.word, size: 180),
        const SizedBox(height: Tokens.s24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s16,
          runSpacing: Tokens.s16,
          children: [
            for (final o in a.options)
              OptionButton(
                label: o,
                fontSize: 28,
                state: solved && o == a.word
                    ? OptionState.right
                    : (_wrong == o ? OptionState.wrong : OptionState.idle),
                onTap: () => _tap(o),
              ),
          ],
        ),
      ],
    );
  }
}

/// Arma la palabra tocando sus sílabas en orden.
class BuildWordView extends StatefulWidget {
  const BuildWordView({required this.activity, required this.ctx, super.key});

  final BuildWordActivity activity;
  final ActivityContext ctx;

  @override
  State<BuildWordView> createState() => _BuildWordViewState();
}

class _BuildWordViewState extends State<BuildWordView>
    with _Solvable<BuildWordView> {
  late final List<String> _chips = ([...widget.activity.syllables]
    ..shuffle(Random()));
  final Set<int> _used = {};
  final List<String> _placed = [];
  int? _wrong;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final w = widget.activity.word;
      widget.ctx
        ..announce('Arma la palabra', () => widget.ctx.say(w))
        ..say(w);
    });
  }

  void _tap(int i) {
    if (solved || _used.contains(i)) return;
    final expected = widget.activity.syllables[_placed.length];
    if (_chips[i] == expected) {
      setState(() {
        _used.add(i);
        _placed.add(_chips[i]);
      });
      if (_placed.length == widget.activity.syllables.length) {
        widget.ctx.say(widget.activity.word);
        solve(widget.ctx.onDone);
      }
    } else {
      widget.ctx.onMistake();
      setState(() => _wrong = i);
      flash(() => _wrong = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => widget.ctx.say(a.word),
          child: WordImage(book: widget.ctx.book, word: a.word, size: 150),
        ),
        const SizedBox(height: Tokens.s16),
        _Slots(filled: _placed, total: a.syllables.length),
        const SizedBox(height: Tokens.s24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s16,
          runSpacing: Tokens.s16,
          children: [
            for (var i = 0; i < _chips.length; i++)
              if (!_used.contains(i))
                OptionButton(
                  label: _chips[i],
                  state: _wrong == i ? OptionState.wrong : OptionState.idle,
                  onTap: () => _tap(i),
                ),
          ],
        ),
      ],
    );
  }
}

/// Ordena la frase tocando sus palabras en orden.
class OrderSentenceView extends StatefulWidget {
  const OrderSentenceView({
    required this.activity,
    required this.ctx,
    super.key,
  });

  final OrderSentenceActivity activity;
  final ActivityContext ctx;

  @override
  State<OrderSentenceView> createState() => _OrderSentenceViewState();
}

class _OrderSentenceViewState extends State<OrderSentenceView>
    with _Solvable<OrderSentenceView> {
  late final List<String> _words = widget.activity.words;
  late final List<String> _chips = ([..._words]..shuffle(Random()));
  final Set<int> _used = {};
  final List<String> _placed = [];
  int? _wrong;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sen = widget.activity.sentence;
      widget.ctx
        ..announce('Ordena la frase', () => widget.ctx.say(sen))
        ..say(sen);
    });
  }

  void _tap(int i) {
    if (solved || _used.contains(i)) return;
    if (_chips[i] == _words[_placed.length]) {
      setState(() {
        _used.add(i);
        _placed.add(_chips[i]);
      });
      if (_placed.length == _words.length) {
        widget.ctx.say(widget.activity.sentence);
        solve(widget.ctx.onDone);
      }
    } else {
      widget.ctx.onMistake();
      setState(() => _wrong = i);
      flash(() => _wrong = null);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _Slots(filled: _placed, total: _words.length),
      const SizedBox(height: Tokens.s24),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: Tokens.s16,
        runSpacing: Tokens.s16,
        children: [
          for (var i = 0; i < _chips.length; i++)
            if (!_used.contains(i))
              OptionButton(
                label: _chips[i],
                fontSize: 24,
                state: _wrong == i ? OptionState.wrong : OptionState.idle,
                onTap: () => _tap(i),
              ),
        ],
      ),
    ],
  );
}

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';
import 'package:silabilandia/domain/highlight.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Elemento de la cola de Aprende: una sílaba o una palabra del nivel.
typedef _LearnItem = ({bool syl, String text});

const _learnWords = 12;
const _learnWrongFlash = Duration(milliseconds: 700);

/// Aprende: toca la sílaba o palabra que se pide.
class LearnView extends StatefulWidget {
  const LearnView({required this.ctx, super.key});

  final ActivityContext ctx;

  @override
  State<LearnView> createState() => _LearnViewState();
}

class _LearnViewState extends State<LearnView> {
  late final List<_LearnItem> _sylItems;
  late final List<_LearnItem> _wordItems;
  late final List<_LearnItem> _queue;
  final Set<_LearnItem> _done = {};
  int _ti = 0;

  /// Índice mostrado: solo avanza en `_ask`, junto con el mensaje.
  int _shown = 0;
  int _errs = 0;
  bool _advancing = false;
  _LearnItem? _wrong;
  _LearnItem? _hint;
  Timer? _advanceTimer;
  Timer? _flashTimer;
  Timer? _introTimer;

  /// La instrucción hablada se dice solo en el primer turno de sílaba y en el
  /// primer turno de palabra; los demás turnos dicen solo el objetivo.
  bool _saidSylIntro = false;
  bool _saidWordIntro = false;
  final GlobalKey _practiceKey = GlobalKey();

  ActivityContext get _c => widget.ctx;
  _LearnItem? get _target => _ti < _queue.length ? _queue[_ti] : null;
  bool get _finished => _ti >= _queue.length;
  bool get _shownFinished => _shown >= _queue.length;

  @override
  void initState() {
    super.initState();
    final rnd = Random();
    _sylItems = [for (final s in _c.level.silabas) (syl: true, text: s)];
    _wordItems = [
      for (final w in _c.level.palabrasConImagen.take(_learnWords))
        (syl: false, text: w),
    ];
    _queue = [
      ...([..._sylItems]..shuffle(rnd)),
      ...([..._wordItems]..shuffle(rnd)),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ask();
    });
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _flashTimer?.cancel();
    _introTimer?.cancel();
    super.dispose();
  }

  /// Pide el elemento actual (o cierra la actividad si ya no quedan).
  void _ask() {
    _introTimer?.cancel();
    setState(() {
      _errs = 0;
      _shown = _ti;
      _hint = null;
      _advancing = false;
    });
    final t = _target;
    if (t == null) {
      _c
        ..announce('¡Muy bien! Ya sabes todo', null)
        ..say('Muy bien');
      _revealPractice();
      return;
    }
    _c.announce(
      'Toca la ${t.syl ? 'sílaba' : 'palabra'}: ${t.text}',
      () => _c.say(t.text),
      letters: t.text,
    );
    final intro = _introFor(t);
    if (intro == null) {
      _c.say(t.text);
      return;
    }
    _introTimer = _c.sayInstruction(
      intro.$1,
      intro.$2,
      t.text,
      isActive: () => mounted,
    );
  }

  /// Instrucción hablada y su espera si es el primer turno de su tipo (una vez
  /// por tipo); null si este turno dice solo el objetivo.
  (String, Duration)? _introFor(_LearnItem t) {
    if (t.syl) {
      if (_saidSylIntro) return null;
      _saidSylIntro = true;
      return (kListenTapSyllable, kListenTapSyllableWait);
    }
    if (_saidWordIntro) return null;
    _saidWordIntro = true;
    return (kTapWord, kTapWordWait);
  }

  /// En pantallas chicas "Practicar ▶" queda bajo el pliegue: al terminar se
  /// desplaza lo justo para mostrarlo.
  void _revealPractice() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _practiceKey.currentContext;
      if (target == null) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  void _tap(_LearnItem item, BuildContext tileContext) {
    // Si el niño ya responde, no se le corta la voz con el objetivo.
    _introTimer?.cancel();
    if (_done.contains(item)) {
      _c.say(item.text);
      return;
    }
    if (_finished || _advancing) return;
    if (item == _target) {
      _c
        ..hit()
        ..say(item.text);
      setState(() {
        _done.add(item);
        _ti++;
        _advancing = true;
        _hint = null;
        _wrong = null;
      });
      burstConfetti(tileContext);
      _advanceTimer?.cancel();
      _advanceTimer = Timer(kDoneDelay, () {
        if (mounted) _ask();
      });
      return;
    }
    _errs++;
    _c.miss();
    final t = _target!;
    setState(() {
      _wrong = item;
      if (_errs >= 2) _hint = t;
    });
    _flashTimer?.cancel();
    _flashTimer = Timer(_learnWrongFlash, () {
      if (mounted) setState(() => _wrong = null);
    });
  }

  _LearnTileState _stateOf(_LearnItem item) {
    if (_done.contains(item)) return _LearnTileState.done;
    if (_wrong == item) return _LearnTileState.wrong;
    if (_hint == item) return _LearnTileState.hint;
    return _LearnTileState.idle;
  }

  Widget _tile(_LearnItem item, {required Widget child, double? size}) =>
      _LearnTile(
        key: Key('${item.syl ? 'syl' : 'word'}-${item.text}'),
        label: item.text,
        state: _stateOf(item),
        size: size,
        onTap: (ctx) => _tap(item, ctx),
        syllable: item.syl,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final target = _shown < _queue.length ? _queue[_shown] : null;
    final level = _c.level;
    final showPreview = target != null && !target.syl;
    final total = _queue.length;
    final letters = LetterStyleScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          decoration: BoxDecoration(
            color: Tokens.learnDoneBg,
            borderRadius: BorderRadius.circular(Tokens.radiusL),
          ),
          child: Text(
            '✔ $_shown de $total',
            style: const TextStyle(
              fontSize: Tokens.fontSmall,
              fontWeight: FontWeight.bold,
              color: Tokens.learnDoneInk,
            ),
          ),
        ),
        const SizedBox(height: Tokens.s16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s8,
          runSpacing: Tokens.s8,
          children: [
            for (final item in _sylItems)
              _tile(
                item,
                size: 76,
                // Siempre en un renglón y entera ("que", "pra" con texto
                // grande): se achica lo justo para caber en la ficha.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Letras3d(
                    jugada: _stateOf(item),
                    child: LetterText(
                      item.text,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: Tokens.fontHeading,
                        fontWeight: FontWeight.bold,
                        color: Tokens.pink,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Tokens.s16),
        SizedBox(
          height: 120,
          child: showPreview
              ? WordImage(book: _c.book, word: target.text, size: 120)
              : null,
        ),
        const SizedBox(height: Tokens.s16),
        LayoutBuilder(
          builder: (context, box) {
            const gap = Tokens.s8;
            final w = (box.maxWidth - 2 * gap) / 3;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final item in _wordItems)
                  SizedBox(
                    width: w,
                    child: _tile(
                      item,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Letras3d(
                          jugada: _stateOf(item),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                for (final h in highlightSyllables(
                                  item.text,
                                  level.silabas,
                                ))
                                  TextSpan(
                                    text: letters.show(h.text),
                                    style: TextStyle(
                                      color: h.hit
                                          ? Tokens.pink
                                          : _stateInk(_stateOf(item)),
                                    ),
                                  ),
                              ],
                            ),
                            style: letters.style(
                              const TextStyle(
                                fontSize: Tokens.fontBody,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: Tokens.s16),
        KeyedSubtree(
          key: _practiceKey,
          child: Opacity(
            key: const Key('practicar-opacity'),
            opacity: _shownFinished ? 1 : 0.35,
            child: OptionButton(
              label: 'Practicar ▶',
              fontSize: Tokens.fontTitle,
              color: Tokens.optionColors[3],
              onTap: _shownFinished ? _c.onDone : null,
            ),
          ),
        ),
      ],
    );
  }
}

Color _stateInk(_LearnTileState s) => switch (s) {
  _LearnTileState.done => Tokens.learnDoneInk,
  _LearnTileState.wrong => Tokens.learnWrongInk,
  _ => Tokens.ink,
};

enum _LearnTileState { idle, done, wrong, hint }

/// Botón de Aprende: sílaba (azul) o palabra (blanco), con insignia ✔/✖.
class _LearnTile extends StatefulWidget {
  const _LearnTile({
    required this.label,
    required this.state,
    required this.onTap,
    required this.child,
    required this.syllable,
    this.size,
    super.key,
  });

  final String label;
  final _LearnTileState state;
  final void Function(BuildContext) onTap;
  final Widget child;
  final bool syllable;
  final double? size;

  @override
  State<_LearnTile> createState() => _LearnTileStateImpl();
}

class _LearnTileStateImpl extends State<_LearnTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didUpdateWidget(_LearnTile old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state) _play();
  }

  void _play() {
    _ctrl
      ..stop()
      ..value = 0;
    if (MediaQuery.disableAnimationsOf(context)) return;
    switch (widget.state) {
      case _LearnTileState.wrong:
        _ctrl.duration = const Duration(milliseconds: 450);
        unawaited(_ctrl.forward());
      case _LearnTileState.hint:
        _ctrl.duration = const Duration(milliseconds: 700);
        unawaited(_ctrl.repeat(reverse: true));
      case _LearnTileState.idle:
      case _LearnTileState.done:
        break;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final bg = switch (s) {
      _LearnTileState.done => Tokens.learnDoneBg,
      _LearnTileState.wrong => Tokens.learnWrongBg,
      _ => widget.syllable ? Tokens.syllableBlue : Tokens.white,
    };
    final border = switch (s) {
      _LearnTileState.done => Tokens.success,
      _LearnTileState.wrong => Tokens.learnWrongBorder,
      _LearnTileState.hint => Tokens.accent,
      _ => Colors.transparent,
    };
    final badge = switch (s) {
      _LearnTileState.done => ('✔', Tokens.success),
      _LearnTileState.wrong => ('✖', Tokens.learnWrongBorder),
      _ => null,
    };
    final body = AppTile(
      width: widget.size,
      height: widget.size,
      color: bg,
      borderColor: border,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      shadow: Tokens.shadowM,
      alignment: Alignment.center,
      child: widget.child,
    );
    final label = s == _LearnTileState.done
        ? '${widget.label}, hecho'
        : widget.label;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: () => widget.onTap(context),
      child: Builder(
        builder: (inner) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onTap(inner),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, child) {
              final t = _ctrl.value;
              final dx = s == _LearnTileState.wrong
                  ? 10 * sin(4 * pi * t) * (1 - t)
                  : 0.0;
              final scale = s == _LearnTileState.hint ? 1 + 0.12 * t : 1.0;
              return Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.passthrough,
              children: [
                body,
                if (s == _LearnTileState.hint)
                  const SizedBox.shrink(key: Key('learn-hint')),
                if (badge != null)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badge.$2,
                        shape: BoxShape.circle,
                        border: Border.all(color: Tokens.white, width: 2),
                      ),
                      child: Text(
                        badge.$1,
                        style: const TextStyle(
                          fontSize: Tokens.fontSmall,
                          fontWeight: FontWeight.bold,
                          color: Tokens.white,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

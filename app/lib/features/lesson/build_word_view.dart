import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/word_image_button.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/dashed_slots.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';

/// Espera antes de decir la palabra completa: debe superar lo que dura la
/// última sílaba (~0,9 s con el audio lento), o la palabra la cortaría.
const _kSayWordDelay = Duration(milliseconds: 1000);

/// Lo que dura la palabra completa (~0,8 s con margen): la lección no avanza
/// hasta que termina de sonar.
const _kWordSpeakTime = Duration(milliseconds: 1200);

/// Arma la palabra tocando o arrastrando sus sílabas en orden.
class BuildWordView extends StatefulWidget {
  const BuildWordView({required this.activity, required this.ctx, super.key});

  final BuildWordActivity activity;
  final ActivityContext ctx;

  @override
  State<BuildWordView> createState() => _BuildWordViewState();
}

class _BuildWordViewState extends State<BuildWordView>
    with SolvableMixin<BuildWordView> {
  late final List<String> _chips = ([...widget.activity.syllables]
    ..shuffle(Random()));
  final Set<int> _used = {};
  final List<String> _placed = [];
  final GlobalKey _slotsBox = GlobalKey();
  int? _wrong;
  bool _hint = false;

  /// Falló la sílaba que toca ahora.
  bool _missed = false;
  Timer? _sayTimer;
  Timer? _introTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final w = widget.activity.word;
      widget.ctx.announce(kOrderWord, () => widget.ctx.say(w));
      _introTimer = widget.ctx.sayInstruction(
        kOrderWord,
        kOrderWordWait,
        w,
        isActive: () => mounted,
      );
    });
  }

  @override
  void dispose() {
    _sayTimer?.cancel();
    _introTimer?.cancel();
    super.dispose();
  }

  /// Toque o arrastre soltado sobre el contenedor: misma lógica.
  void _try(int i) {
    if (solved || _used.contains(i)) return;
    // Si el niño ya juega, no se le corta la voz con el objetivo.
    _introTimer?.cancel();
    final expected = widget.activity.syllables[_placed.length];
    final correct = _chips[i] == expected;
    // Con una sola ficha distinta no hay nada que reconocer.
    final choices = {
      for (var k = 0; k < _chips.length; k++)
        if (!_used.contains(k)) _chips[k],
    };
    if (!_missed && choices.length > 1) {
      widget.ctx.onSyllable?.call(expected, correct: correct);
    }
    _missed = !correct;
    if (correct) {
      setState(() {
        _used.add(i);
        _placed.add(_chips[i]);
        _hint = false;
      });
      widget.ctx.say(_chips[i]);
      if (_placed.length == widget.activity.syllables.length) {
        widget.ctx.hit();
        _sayTimer = Timer(_kSayWordDelay, () {
          if (mounted) widget.ctx.say(widget.activity.word);
        });
        final box = _slotsBox.currentContext;
        if (box != null) burstConfetti(box);
        solve(widget.ctx.onDone, delay: _kSayWordDelay + _kWordSpeakTime);
      }
    } else {
      widget.ctx.miss();
      setState(() {
        _wrong = i;
        _hint = true;
      });
      flash(() => _wrong = null);
    }
  }

  /// Ficha de la siguiente sílaba esperada que aún no se usó.
  int? get _hintIndex {
    if (!_hint || solved) return null;
    final expected = widget.activity.syllables[_placed.length];
    for (var i = 0; i < _chips.length; i++) {
      if (!_used.contains(i) && _chips[i] == expected) return i;
    }
    return null;
  }

  OptionState _stateOf(int i, int? hint) {
    if (_used.contains(i)) return OptionState.used;
    if (_wrong == i) return OptionState.wrong;
    if (hint == i) return OptionState.hint;
    return OptionState.idle;
  }

  Widget _chip(int i, int? hint) {
    final button = OptionButton(
      label: _chips[i],
      letters: true,
      color: Tokens.optionColors[1 + i % 4],
      state: _stateOf(i, hint),
      onTap: () => _try(i),
    );
    if (_used.contains(i)) return KeyedSubtree(key: ValueKey(i), child: button);
    return Draggable<int>(
      key: ValueKey(i),
      data: i,
      maxSimultaneousDrags: 1,
      // Se pinta fuera de la lección: hay que llevarle el tipo de letra.
      feedback: LetterStyleScope(
        letterStyle: LetterStyleScope.of(context),
        child: Material(
          type: MaterialType.transparency,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Tokens.radiusM),
              boxShadow: const [
                Tokens.shadowDrag,
              ],
            ),
            child: OptionButton(
              label: _chips[i],
              letters: true,
              color: Tokens.optionColors[1 + i % 4],
              onTap: null,
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: button),
      child: button,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    final hint = _hintIndex;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        WordImageButton(
 book: widget.ctx.book,
 word: a.word,
 onTap: () => widget.ctx.say(a.word),
 ),
        const SizedBox(height: Tokens.s16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tokens.s16),
          child: SizedBox(
            key: _slotsBox,
            width: double.infinity,
            child: DragTarget<int>(
              onWillAcceptWithDetails: (_) => !solved,
              onAcceptWithDetails: (d) => _try(d.data),
              builder: (context, candidates, rejected) => DashedSlots(
                key: const Key('build-slots'),
                placed: _placed,
                letters: true,
                placeholder: 'toca o arrastra',
              ),
            ),
          ),
        ),
        const SizedBox(height: Tokens.s24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [for (var i = 0; i < _chips.length; i++) _chip(i, hint)],
        ),
      ],
    );
  }
}

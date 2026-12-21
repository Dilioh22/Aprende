import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/dashed_slots.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Máximo de mini-dibujos sobre las casillas.
const _kMaxMinis = 3;

/// Ordena la frase tocando sus palabras en orden; con `trace` termina
/// copiándola con el dedo en un [TracePad].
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
    with SolvableMixin<OrderSentenceView> {
  late final List<String> _words = widget.activity.words;
  late final List<String> _chips = ([..._words]..shuffle(Random()));
  final Set<int> _used = {};
  final List<String> _placed = [];
  final GlobalKey _slotsBox = GlobalKey();
  int? _wrong;
  bool _hint = false;
  bool _tracing = false;
  Timer? _traceTimer;
  Timer? _sayTimer;
  Timer? _copyTimer;
  Timer? _introTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sen = widget.activity.sentence;
      widget.ctx.announce(kListenOrderSentence, () => widget.ctx.say(sen));
      _introTimer = widget.ctx.sayInstruction(
        kListenOrderSentence,
        kListenOrderSentenceWait,
        sen,
        isActive: () => mounted,
      );
    });
  }

  @override
  void dispose() {
    _traceTimer?.cancel();
    _sayTimer?.cancel();
    _copyTimer?.cancel();
    _introTimer?.cancel();
    super.dispose();
  }

  /// Con palabras repetidas ('mi ... mi') vale cualquier ficha sin usar con
  /// el mismo texto que la esperada (igual que en `BuildWordView`).
  void _tap(int i) {
    if (solved || _used.contains(i)) return;
    // Si el niño ya juega, no se le corta la voz con la frase.
    _introTimer?.cancel();
    if (_chips[i] == _words[_placed.length]) {
      setState(() {
        _used.add(i);
        _placed.add(_chips[i]);
        _hint = false;
      });
      widget.ctx.say(_chips[i]);
      if (_placed.length == _words.length) _complete();
    } else {
      widget.ctx.miss();
      setState(() {
        _wrong = i;
        _hint = true;
      });
      flash(() => _wrong = null);
    }
  }

  void _complete() {
    widget.ctx.hit();
    // La palabra recién dicha termina antes de decir la frase completa.
    _sayTimer = Timer(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      widget.ctx.say(widget.activity.sentence);
      // Con trazado: cuando termina la frase, se dice la instrucción.
      if (widget.activity.trace) {
        _copyTimer = Timer(const Duration(milliseconds: 3000), () {
          if (mounted) widget.ctx.say(kCopyIt);
        });
      }
    });
    final box = _slotsBox.currentContext;
    if (box != null) burstConfetti(box);
    if (!widget.activity.trace) {
      // La frase empieza a los 1000 ms y dura hasta ~3 s: se espera a que acabe.
      solve(widget.ctx.onDone, delay: const Duration(milliseconds: 4000));
      return;
    }
    setState(() => solved = true);
    _traceTimer = Timer(kDoneDelay, () {
      if (!mounted) return;
      widget.ctx.announce(kCopyIt, null);
      setState(() => _tracing = true);
    });
  }

  /// Trazo sin terminar: se anima a seguir, pero no resta estrellas (a esta
  /// edad cuesta controlar el dedo).
  void _retryTrace() {
    _sayTimer?.cancel();
    _copyTimer?.cancel();
    widget.ctx.hud.setMessage(kTryAgain);
    widget.ctx.say(kTryAgain);
  }

  /// Ficha de la siguiente palabra esperada que aún no se usó.
  int? get _hintIndex {
    if (!_hint || solved) return null;
    final expected = _words[_placed.length];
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

  /// Palabras de la frase con dibujo (sin repetir, en orden), hasta 3.
  List<String> get _miniWords => [
    for (final w in _words.toSet())
      if (widget.ctx.book.imagenes.containsKey(w)) w,
  ].take(_kMaxMinis).toList();

  Widget _minis() {
    final minis = _miniWords;
    if (minis.isEmpty) {
      return const Text('📖', style: TextStyle(fontSize: Tokens.fontHero));
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Tokens.s16,
      runSpacing: Tokens.s8,
      children: [
        for (final w in minis)
          Semantics(
            button: true,
            label: w,
            excludeSemantics: true,
            onTap: () => widget.ctx.say(w),
            child: GestureDetector(
              onTap: () => widget.ctx.say(w),
              child: WordImage(
                book: widget.ctx.book,
                word: w,
                size: 86,
                borderColor: Tokens.rimAmber,
                borderWidth: 3,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_tracing) {
      return Center(
        child: TracePad(
          phrase: widget.activity.sentence,
          onDone: widget.ctx.onDone,
          onRetry: _retryTrace,
        ),
      );
    }
    final hint = _hintIndex;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _minis(),
        const SizedBox(height: Tokens.s16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tokens.s16),
          child: SizedBox(
            key: _slotsBox,
            width: double.infinity,
            child: DashedSlots(
              key: const Key('order-slots'),
              placed: _placed,
              placeholder: 'toca en orden',
              chipFontSize: 22,
              chipPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
          ),
        ),
        const SizedBox(height: Tokens.s24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            for (var i = 0; i < _chips.length; i++)
              OptionButton(
                key: ValueKey(i),
                label: _chips[i],
                color: Tokens.optionColors[i % 5],
                fontSize: Tokens.fontTitle,
                state: _stateOf(i, hint),
                onTap: () => _tap(i),
              ),
          ],
        ),
      ],
    );
  }
}

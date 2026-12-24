import 'dart:async';

import 'package:flutter/material.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';

/// Lo que se deja sonar lo trazado antes de decir la frase completa.
const kTracedWait = Duration(milliseconds: 1800);

/// Lo que se deja sonar la frase completa (la más larga dura ~3 s).
const kTraceSentenceWait = Duration(milliseconds: 3000);

/// Repasa con el dedo una sílaba, palabra o frase corta. Al terminar se
/// escucha lo trazado y luego la frase completa del nivel.
class TraceView extends StatefulWidget {
  const TraceView({required this.activity, required this.ctx, super.key});

  final TraceActivity activity;
  final ActivityContext ctx;

  @override
  State<TraceView> createState() => _TraceViewState();
}

class _TraceViewState extends State<TraceView> with SolvableMixin<TraceView> {
  Timer? _introTimer;
  Timer? _sentenceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final text = widget.activity.text;
      widget.ctx.announce(kCopyIt, () => widget.ctx.say(text));
      _introTimer = widget.ctx.sayInstruction(
        kCopyIt,
        kCopyItWait,
        text,
        isActive: () => mounted,
      );
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _sentenceTimer?.cancel();
    super.dispose();
  }

  void _done() {
    _introTimer?.cancel();
    widget.ctx
      ..hit()
      ..say(widget.activity.text);
    final sentence = widget.activity.sentence;
    if (sentence == null) {
      solve(widget.ctx.onDone, delay: kTracedWait);
      return;
    }
    _sentenceTimer = Timer(kTracedWait, () {
      if (!mounted) return;
      widget.ctx.hud.setMessage(sentence, letters: sentence);
      widget.ctx.say(sentence);
    });
    solve(widget.ctx.onDone, delay: kTracedWait + kTraceSentenceWait);
  }

  /// Trazo sin terminar: se anima a seguir, pero no resta estrellas (a esta
  /// edad cuesta controlar el dedo).
  void _retry() {
    _introTimer?.cancel();
    widget.ctx.hud.setMessage(kTryAgain);
    widget.ctx.say(kTryAgain);
  }

  @override
  Widget build(BuildContext context) => Center(
    child: TracePad(
      phrase: widget.activity.text,
      onDone: _done,
      onRetry: _retry,
      onLetter: widget.ctx.onCheer,
    ),
  );
}

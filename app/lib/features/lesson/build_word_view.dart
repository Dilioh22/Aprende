import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/answer_slots.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Arma la palabra tocando sus sílabas en orden.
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
        AnswerSlots(filled: _placed, total: a.syllables.length),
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

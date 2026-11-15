import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/answer_slots.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';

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
    with SolvableMixin<OrderSentenceView> {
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
      AnswerSlots(filled: _placed, total: _words.length),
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

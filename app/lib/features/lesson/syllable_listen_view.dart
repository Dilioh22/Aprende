import 'dart:async';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';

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
    with SolvableMixin<SyllableListenView> {
  String? _wrong;
  bool _hint = false;

  /// Ya respondió: solo la primera respuesta dice si reconoce la sílaba.
  bool _answered = false;
  Timer? _introTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final syl = widget.activity.syllable;
      widget.ctx.announce(kListenTapSyllable, () => widget.ctx.say(syl));
      _introTimer = widget.ctx.sayInstruction(
        kListenTapSyllable,
        kListenTapSyllableWait,
        syl,
        isActive: () => mounted,
      );
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    super.dispose();
  }

  void _tap(String option) {
    if (solved) return;
    // Si el niño ya respondió, no se le corta la voz con el objetivo.
    _introTimer?.cancel();
    final correct = option == widget.activity.syllable;
    if (!_answered) {
      _answered = true;
      widget.ctx.onSyllable?.call(widget.activity.syllable, correct: correct);
    }
    if (correct) {
      widget.ctx
        ..hit()
        ..say('muy bien');
      burstConfetti(context);
      solve(widget.ctx.onDone);
    } else {
      widget.ctx.miss();
      setState(() {
        _wrong = option;
        _hint = true;
      });
      flash(() => _wrong = null);
    }
  }

  OptionState _stateOf(String o) {
    final correct = o == widget.activity.syllable;
    if (solved && correct) return OptionState.right;
    if (_wrong == o) return OptionState.wrong;
    if (_hint && correct) return OptionState.hint;
    return OptionState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.activity.options;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AppCircleButton(
          icon: Icons.hearing_rounded,
          label: 'Escuchar otra vez',
          color: Tokens.blueAction,
          size: 80,
          iconSize: 44,
          onTap: () => widget.ctx.say(widget.activity.syllable),
        ),
        const SizedBox(height: Tokens.s16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            for (var i = 0; i < options.length; i++)
              OptionButton(
                label: options[i],
                letters: true,
                fontSize: Tokens.fontDisplay,
                color: Tokens.optionColors[i % Tokens.optionColors.length],
                state: _stateOf(options[i]),
                onTap: () => _tap(options[i]),
              ),
          ],
        ),
      ],
    );
  }
}

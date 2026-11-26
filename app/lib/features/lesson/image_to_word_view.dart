import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Ve el dibujo y elige cómo se llama.
class ImageToWordView extends StatefulWidget {
  const ImageToWordView({required this.activity, required this.ctx, super.key});

  final ImageToWordActivity activity;
  final ActivityContext ctx;

  @override
  State<ImageToWordView> createState() => _ImageToWordViewState();
}

class _ImageToWordViewState extends State<ImageToWordView>
    with SolvableMixin<ImageToWordView> {
  String? _wrong;
  bool _hint = false;

  @override
  void initState() {
    super.initState();
    // No se dice la palabra al abrir: sería la respuesta.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.ctx.announce(
        '¿Cómo se llama?',
        () => widget.ctx.say('¿Cómo se llama?'),
      );
    });
  }

  void _tap(String option) {
    if (solved) return;
    if (option == widget.activity.word) {
      widget.ctx
        ..hit()
        ..say(option);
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
    final correct = o == widget.activity.word;
    if (solved && correct) return OptionState.right;
    if (_wrong == o) return OptionState.wrong;
    if (_hint && correct) return OptionState.hint;
    return OptionState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => widget.ctx.say(a.word),
          child: WordImage(
            book: widget.ctx.book,
            word: a.word,
            size: 150,
            borderColor: const Color(0xFFFFE08A),
            borderWidth: 4,
          ),
        ),
        const SizedBox(height: Tokens.s24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            for (var i = 0; i < a.options.length; i++)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: OptionButton(
                    label: a.options[i],
                    fontSize: 28,
                    color: Tokens.optionColors[i % Tokens.optionColors.length],
                    state: _stateOf(a.options[i]),
                    onTap: () => _tap(a.options[i]),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

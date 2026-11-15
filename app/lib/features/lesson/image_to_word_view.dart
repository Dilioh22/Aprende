import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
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

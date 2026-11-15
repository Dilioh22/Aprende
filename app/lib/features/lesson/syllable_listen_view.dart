import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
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

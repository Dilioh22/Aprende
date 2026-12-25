import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';

/// Botones con números, uno solo correcto. Un fallo señala la respuesta.
class MathOptions extends StatefulWidget {
  const MathOptions({
    required this.options,
    required this.answer,
    required this.ctx,
    required this.said,
    this.onWrong,
    this.onSolved,
    this.wait = const Duration(milliseconds: 1500),
    super.key,
  });

  final List<int> options;
  final int answer;
  final LessonContext ctx;

  /// Lo que se dice al acertar.
  final String said;
  final VoidCallback? onWrong;
  final VoidCallback? onSolved;

  /// Pausa antes de seguir: lo que tarda en decirse [said].
  final Duration wait;

  @override
  State<MathOptions> createState() => _MathOptionsState();
}

class _MathOptionsState extends State<MathOptions>
    with SolvableMixin<MathOptions> {
  int? _wrong;
  bool _hint = false;

  void _tap(int option) {
    if (solved) return;
    if (option != widget.answer) {
      widget.ctx.miss();
      widget.onWrong?.call();
      setState(() {
        _wrong = option;
        _hint = true;
      });
      flash(() => _wrong = null);
      return;
    }
    widget.ctx
      ..hit()
      ..say(widget.said);
    burstConfetti(context);
    widget.onSolved?.call();
    solve(widget.ctx.onDone, delay: widget.wait);
  }

  OptionState _stateOf(int n) {
    final right = n == widget.answer;
    if (solved && right) return OptionState.right;
    if (_wrong == n) return OptionState.wrong;
    return _hint && right ? OptionState.hint : OptionState.idle;
  }

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: Tokens.s16,
    runSpacing: Tokens.s16,
    children: [
      for (final (i, n) in widget.options.indexed)
        OptionButton(
          key: ValueKey('option-$n'),
          label: '$n',
          fontSize: Tokens.fontNumber,
          color: Tokens.optionColors[i % Tokens.optionColors.length],
          state: _stateOf(n),
          onTap: () => _tap(n),
        ),
    ],
  );
}

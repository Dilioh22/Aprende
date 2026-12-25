import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/domain/math/math_activity.dart';
import 'package:silabilandia/domain/math/math_speech.dart';
import 'package:silabilandia/domain/math/number_words.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/math/math_options.dart';
import 'package:silabilandia/features/math/math_views.dart';
import 'package:silabilandia/features/math/number_3d.dart';

/// Una cuenta con sus objetos: al sumar se juntan dos grupos, al restar unos
/// se tachan, al multiplicar hay grupos iguales y al dividir se reparten.
class OperationView extends StatefulWidget {
  const OperationView({required this.activity, required this.ctx, super.key});

  final Operation activity;
  final LessonContext ctx;

  @override
  State<OperationView> createState() => _OperationViewState();
}

class _OperationViewState extends State<OperationView>
    with AskOnStart<OperationView> {
  late bool _help = widget.activity.help;
  bool _solved = false;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question {
    final a = widget.activity;
    return sayOperation(a.op, a.a, a.b);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    final result = _solved ? '${a.answer}' : '?';
    return Column(
      children: [
        Semantics(
          label: question,
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Number3d('${a.a}', size: Tokens.fontNumberHero * .55),
                _sign(a.op.sign),
                Number3d(
                  '${a.b}',
                  size: Tokens.fontNumberHero * .55,
                  color: Tokens.optionColors[4],
                ),
                _sign('='),
                Number3d(
                  result,
                  size: Tokens.fontNumberHero * .55,
                  color: _solved ? Tokens.learnDoneInk : Tokens.optionColors[2],
                ),
              ],
            ),
          ),
        ),
        if (_help && a.canDraw) ...[
          const SizedBox(height: Tokens.s12),
          _Drawing(a),
        ],
        const SizedBox(height: Tokens.s24),
        MathOptions(
          options: a.options,
          answer: a.answer,
          ctx: ctx,
          said: a.op == MathOp.multiply
              ? sayFact(a.a, a.b)
              : numberWord(a.answer),
          wait: Duration(milliseconds: a.op == MathOp.multiply ? 3200 : 1700),
          onWrong: () => setState(() => _help = true),
          onSolved: () => setState(() => _solved = true),
        ),
      ],
    );
  }

  Widget _sign(String s) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Tokens.s8),
    child: Number3d(
      s,
      size: Tokens.fontNumberHero * .45,
      color: Tokens.optionColors[0],
    ),
  );
}

class _Drawing extends StatelessWidget {
  const _Drawing(this.a);

  final Operation a;

  /// Grupos que se dibujan: cuántos objetos tiene cada uno.
  List<int> get _groups => switch (a.op) {
    MathOp.add => [a.a, a.b],
    MathOp.subtract => [a.a],
    MathOp.multiply => List.filled(a.a, a.b),
    MathOp.divide => List.filled(a.b, a.answer),
  };

  @override
  Widget build(BuildContext context) {
    final groups = _groups;
    final size = switch (a.drawn) {
      <= 6 => 50.0,
      <= 12 => 40.0,
      _ => 30.0,
    };
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Tokens.s8,
        runSpacing: Tokens.s8,
        children: [
          for (final (g, count) in groups.indexed)
            AppCard(
              key: ValueKey('operation-group-$g'),
              padding: const EdgeInsets.all(Tokens.s6),
              radius: Tokens.radiusS,
              color: Tokens.amberFill,
              borderColor: Tokens.rimAmber,
              borderWidth: 3,
              shadow: Tokens.shadowS,
              child: ConstrainedBox(
                // Filas de cinco: se cuentan de un vistazo.
                constraints: BoxConstraints(maxWidth: size * 5),
                child: Wrap(
                  children: [
                    for (var i = 0; i < count; i++) _item(i, count, size),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _item(int i, int count, double size) {
    final object = Objeto3d(
      item: a.item,
      size: size,
      delay: Duration(milliseconds: 60 * i),
    );
    // Los últimos son los que se quitan.
    if (a.op != MathOp.subtract || i < count - a.b) return object;
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: .35, child: object),
        Icon(Icons.close_rounded, size: size, color: Tokens.danger),
      ],
    );
  }
}

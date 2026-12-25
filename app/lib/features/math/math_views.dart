import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/domain/math/math_activity.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/domain/math/math_speech.dart';
import 'package:silabilandia/domain/math/number_words.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/math/item_tray.dart';
import 'package:silabilandia/features/math/math_options.dart';
import 'package:silabilandia/features/math/number_3d.dart';
import 'package:silabilandia/features/math/operation_view.dart';

Widget buildMathView(MathActivity activity, LessonContext ctx) =>
    switch (activity) {
      final MeetNumber a => MeetNumberView(activity: a, ctx: ctx),
      final PickNumber a => PickNumberView(activity: a, ctx: ctx),
      final CountItems a => CountItemsView(activity: a, ctx: ctx),
      final TakeItems a => TakeItemsView(activity: a, ctx: ctx),
      final OrderNumbers a => OrderNumbersView(activity: a, ctx: ctx),
      final MoreItems a => MoreItemsView(activity: a, ctx: ctx),
      final Operation a => OperationView(activity: a, ctx: ctx),
    };

/// Al abrir el ejercicio pone la pregunta en el globo y lo dice.
mixin AskOnStart<T extends StatefulWidget> on State<T> {
  LessonContext get ctx;
  String get question;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ctx
        ..announce(question, () => ctx.say(question))
        ..say(question);
    });
  }
}

/// Presenta un número grande y sus objetos: se tocan todos para contarlos.
class MeetNumberView extends StatefulWidget {
  const MeetNumberView({required this.activity, required this.ctx, super.key});

  final MeetNumber activity;
  final LessonContext ctx;

  @override
  State<MeetNumberView> createState() => _MeetNumberViewState();
}

class _MeetNumberViewState extends State<MeetNumberView>
    with SolvableMixin<MeetNumberView>, AskOnStart<MeetNumberView> {
  final List<int> _counted = [];

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => sayMeet(widget.activity.number);

  void _tap(int i) {
    if (solved || _counted.contains(i)) return;
    setState(() => _counted.add(i));
    ctx.say(numberWord(_counted.length));
    if (_counted.length < widget.activity.number) return;
    ctx.hit();
    burstConfetti(context);
    solve(ctx.onDone, delay: const Duration(milliseconds: 1600));
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.activity.number;
    return Column(
      children: [
        Semantics(
          label: '$n',
          excludeSemantics: true,
          child: Number3d('$n', size: Tokens.fontNumberHero, jugada: solved),
        ),
        const SizedBox(height: Tokens.s8),
        if (n == 0) ...[
          // Un plato vacío: cero es que no hay nada.
          const EmptyPlate(),
          const SizedBox(height: Tokens.s24),
          OptionButton(
            label: 'Siguiente ▶',
            semanticLabel: 'Siguiente',
            fontSize: Tokens.fontTitle,
            color: Tokens.optionColors[3],
            onTap: solved
                ? null
                : () => solve(ctx.onDone, delay: Duration.zero),
          ),
        ] else
          ItemTray(
            items: List.filled(n, widget.activity.item),
            counted: _counted,
            onTap: _tap,
          ),
      ],
    );
  }
}

class EmptyPlate extends StatelessWidget {
  const EmptyPlate({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Un plato vacío',
    child: Container(
      width: 200,
      height: 90,
      decoration: BoxDecoration(
        color: Tokens.white,
        borderRadius: const BorderRadius.all(Radius.elliptical(200, 90)),
        border: Border.all(color: Tokens.syllableBlue, width: 8),
        boxShadow: const [Tokens.shadowL],
      ),
    ),
  );
}

class PickNumberView extends StatefulWidget {
  const PickNumberView({required this.activity, required this.ctx, super.key});

  final PickNumber activity;
  final LessonContext ctx;

  @override
  State<PickNumberView> createState() => _PickNumberViewState();
}

class _PickNumberViewState extends State<PickNumberView>
    with AskOnStart<PickNumberView> {
  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => sayPick(widget.activity.number);

  @override
  Widget build(BuildContext context) => MathOptions(
    options: widget.activity.options,
    answer: widget.activity.number,
    ctx: ctx,
    said: numberWord(widget.activity.number),
  );
}

/// Cuenta los objetos (tocarlos ayuda) y elige cuántos hay.
class CountItemsView extends StatefulWidget {
  const CountItemsView({required this.activity, required this.ctx, super.key});

  final CountItems activity;
  final LessonContext ctx;

  @override
  State<CountItemsView> createState() => _CountItemsViewState();
}

class _CountItemsViewState extends State<CountItemsView>
    with AskOnStart<CountItemsView> {
  final List<int> _counted = [];
  bool _solved = false;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => sayHowMany(widget.activity.target);

  void _tap(int i) {
    final target = widget.activity.target;
    if (_solved || _counted.contains(i)) return;
    // Tocar es solo una ayuda: lo que no se pregunta no cuenta ni es fallo.
    if (target != null && widget.activity.items[i] != target) return;
    setState(() => _counted.add(i));
    ctx.say(numberWord(_counted.length));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ItemTray(items: widget.activity.items, counted: _counted, onTap: _tap),
      const SizedBox(height: Tokens.s24),
      MathOptions(
        options: widget.activity.options,
        answer: widget.activity.answer,
        ctx: ctx,
        said: numberWord(widget.activity.answer),
        // Se empieza a contar de nuevo.
        onWrong: () => setState(_counted.clear),
        onSolved: () => _solved = true,
      ),
    ],
  );
}

/// Toca la cantidad pedida de un objeto.
class TakeItemsView extends StatefulWidget {
  const TakeItemsView({required this.activity, required this.ctx, super.key});

  final TakeItems activity;
  final LessonContext ctx;

  @override
  State<TakeItemsView> createState() => _TakeItemsViewState();
}

class _TakeItemsViewState extends State<TakeItemsView>
    with SolvableMixin<TakeItemsView>, AskOnStart<TakeItemsView> {
  final List<int> _taken = [];

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question =>
      sayTake(widget.activity.target, widget.activity.number);

  void _tap(int i) {
    if (solved || _taken.contains(i)) return;
    if (widget.activity.items[i] != widget.activity.target) {
      ctx.miss();
      return;
    }
    setState(() => _taken.add(i));
    ctx
      ..hud.setMessage(question)
      ..say(numberWord(_taken.length));
    if (_taken.length < widget.activity.number) return;
    ctx.hit();
    burstConfetti(context);
    solve(ctx.onDone, delay: const Duration(milliseconds: 1600));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Number3d(
        '${widget.activity.number}',
        size: Tokens.fontNumberHero * .7,
        jugada: solved,
      ),
      const SizedBox(height: Tokens.s8),
      ItemTray(items: widget.activity.items, counted: _taken, onTap: _tap),
    ],
  );
}

/// Toca los números de menor a mayor.
class OrderNumbersView extends StatefulWidget {
  const OrderNumbersView({
    required this.activity,
    required this.ctx,
    super.key,
  });

  final OrderNumbers activity;
  final LessonContext ctx;

  @override
  State<OrderNumbersView> createState() => _OrderNumbersViewState();
}

class _OrderNumbersViewState extends State<OrderNumbersView>
    with SolvableMixin<OrderNumbersView>, AskOnStart<OrderNumbersView> {
  late final List<int> _sorted = [...widget.activity.numbers]..sort();
  int _done = 0;
  int? _wrong;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => kOrderNumbers;

  void _tap(int n) {
    if (solved) return;
    if (n != _sorted[_done]) {
      ctx.miss();
      setState(() => _wrong = n);
      flash(() => _wrong = null);
      return;
    }
    setState(() => _done++);
    ctx
      ..hud.setMessage(question)
      ..say(numberWord(n));
    if (_done < _sorted.length) return;
    ctx.hit();
    burstConfetti(context);
    solve(ctx.onDone, delay: const Duration(milliseconds: 1600));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: Tokens.s6,
        runSpacing: Tokens.s6,
        children: [
          for (final (i, n) in _sorted.indexed)
            AppCard(
              width: Tokens.minTouch - Tokens.s8,
              height: Tokens.minTouch,
              color: i < _done ? Tokens.learnDoneBg : Tokens.amberFill,
              borderColor: i < _done ? Tokens.success : Tokens.rimAmber,
              radius: Tokens.radiusS,
              shadow: Tokens.shadowS,
              child: i < _done
                  ? Center(
                      child: FittedBox(
                        child: Number3d('$n', color: Tokens.learnDoneInk),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
        ],
      ),
      const SizedBox(height: Tokens.s24),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: Tokens.s16,
        runSpacing: Tokens.s16,
        children: [
          for (final (i, n) in widget.activity.numbers.indexed)
            OptionButton(
              key: ValueKey('order-$n'),
              label: '$n',
              fontSize: Tokens.fontNumber,
              color: Tokens.optionColors[i % Tokens.optionColors.length],
              state: _sorted.indexOf(n) < _done
                  ? OptionState.used
                  : (_wrong == n ? OptionState.wrong : OptionState.idle),
              onTap: () => _tap(n),
            ),
        ],
      ),
    ],
  );
}

/// Dos grupos: se toca el que tiene más.
class MoreItemsView extends StatefulWidget {
  const MoreItemsView({required this.activity, required this.ctx, super.key});

  final MoreItems activity;
  final LessonContext ctx;

  @override
  State<MoreItemsView> createState() => _MoreItemsViewState();
}

class _MoreItemsViewState extends State<MoreItemsView>
    with SolvableMixin<MoreItemsView>, AskOnStart<MoreItemsView> {
  /// Tras un fallo se ve cuántos hay en cada grupo.
  bool _numbers = false;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => kWhereMore;

  void _tap(int count, int other) {
    if (solved) return;
    setState(() => _numbers = true);
    if (count < other) {
      ctx.miss();
      return;
    }
    ctx
      ..hit()
      ..say('muy bien');
    burstConfetti(context);
    solve(ctx.onDone, delay: const Duration(milliseconds: 1600));
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      children: [
        _group(a.left, a.leftCount, a.rightCount),
        const SizedBox(height: Tokens.s16),
        _group(a.right, a.rightCount, a.leftCount),
      ],
    );
  }

  Widget _group(MathItem item, int count, int other) => Semantics(
    key: ValueKey('group-$count'),
    button: true,
    label: item.cantidad(count),
    excludeSemantics: true,
    onTap: () => _tap(count, other),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(count, other),
      child: AppCard(
        padding: const EdgeInsets.all(Tokens.s8),
        borderColor: solved && count > other ? Tokens.success : Tokens.rimAmber,
        child: Row(
          children: [
            Expanded(
              child: ItemTray(items: List.filled(count, item), onTap: null),
            ),
            SizedBox(
              width: 48,
              child: _numbers
                  ? Center(child: Number3d('$count', size: Tokens.fontBig))
                  : null,
            ),
          ],
        ),
      ),
    ),
  );
}

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/math/math_views.dart';

/// Elegir una opción por su posición: marca el acierto o destella el fallo.
mixin PickMixin<T extends StatefulWidget> on State<T>, SolvableMixin<T> {
  LessonContext get ctx;
  int? _wrong;
  int? _right;

  OptionState stateOf(int i) => _right == i
      ? OptionState.right
      : _wrong == i
      ? OptionState.wrong
      : OptionState.idle;

  void pick(
    int i, {
    required bool ok,
    String? say,
    Duration delay = const Duration(milliseconds: 1500),
  }) {
    if (solved) return;
    if (!ok) {
      setState(() => _wrong = i);
      flash(() => _wrong = null);
      ctx.miss();
      return;
    }
    setState(() {
      _wrong = null;
      _right = i;
    });
    ctx.hit();
    if (say != null) ctx.say(say);
    burstConfetti(context);
    solve(ctx.onDone, delay: delay);
  }
}

/// "¿Qué sigue?": un tren de dibujos que se repiten y un vagón vacío.
class SeriesView extends StatefulWidget {
  const SeriesView({required this.activity, required this.ctx, super.key});

  final SeriesGame activity;
  final LessonContext ctx;

  @override
  State<SeriesView> createState() => _SeriesViewState();
}

class _SeriesViewState extends State<SeriesView>
    with
        SolvableMixin<SeriesView>,
        PickMixin<SeriesView>,
        AskOnStart<SeriesView> {
  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => kWhatNext;

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              for (final (i, item) in a.shown.indexed)
                _wagon(
                  Objeto3d(
                    item: item,
                    size: 62,
                    delay: Duration(milliseconds: 180 * i),
                  ),
                  item.singular,
                  Tokens.optionColors[i % Tokens.optionColors.length],
                ),
              _wagon(
                solved
                    ? Objeto3d(item: a.answer, size: 62)
                    : const Text(
                        '?',
                        style: TextStyle(
                          fontSize: Tokens.fontHero,
                          fontWeight: FontWeight.bold,
                          color: Tokens.ink,
                        ),
                      ),
                solved ? a.answer.singular : 'vagón vacío',
                Tokens.gold,
              ),
            ],
          ),
        ),
        const SizedBox(height: Tokens.s24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s12,
          runSpacing: Tokens.s12,
          children: [
            for (final (i, item) in a.options.indexed)
              SlabButton(
                key: ValueKey('pick-$i'),
                label: item.singular,
                width: 92,
                height: 100,
                state: stateOf(i),
                onTap: () => pick(
                  i,
                  ok: item == a.answer,
                  say: item.singular,
                ),
                child: Objeto3d(item: item, size: 72, jugada: stateOf(i)),
              ),
          ],
        ),
      ],
    );
  }

  /// Vagón de tren: caja gruesa con dos ruedas.
  Widget _wagon(Widget load, String label, Color color) => Semantics(
    label: label,
    excludeSemantics: true,
    child: SizedBox(
      width: 82,
      height: 108,
      child: CustomPaint(
        painter: _WagonPainter(color),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox.square(dimension: 66, child: Center(child: load)),
        ),
      ),
    ),
  );
}

class _WagonPainter extends CustomPainter {
  const _WagonPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final box = RRect.fromRectAndRadius(
      Rect.fromLTRB(3, s.height * .56, s.width - 3, s.height * .84),
      const Radius.circular(9),
    );
    // Enganche con el vagón de al lado.
    canvas
      ..drawRect(
        Rect.fromLTWH(0, s.height * .74, s.width, 5),
        Paint()..color = Tokens.ink,
      )
      ..drawRRect(box.shift(const Offset(0, 5)), Paint()..color = shade(color))
      ..drawRRect(
        box,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(color, Tokens.white, .5)!, color],
          ).createShader(box.outerRect),
      );
    for (final x in [.26, .74]) {
      final at = Offset(s.width * x, s.height * .88);
      canvas
        ..drawCircle(at + const Offset(0, 2), 12, Paint()..color = Tokens.ink)
        ..drawCircle(
          at,
          11,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.4, -.5),
              colors: [Tokens.white, Tokens.lockedGrey],
            ).createShader(Rect.fromCircle(center: at, radius: 11)),
        )
        ..drawCircle(at, 4, Paint()..color = Tokens.ink);
    }
  }

  @override
  bool shouldRepaint(_WagonPainter old) => old.color != color;
}

/// "¿Cuál es su sombra?".
class ShadowView extends StatefulWidget {
  const ShadowView({required this.activity, required this.ctx, super.key});

  final ShadowGame activity;
  final LessonContext ctx;

  @override
  State<ShadowView> createState() => _ShadowViewState();
}

class _ShadowViewState extends State<ShadowView>
    with
        SolvableMixin<ShadowView>,
        PickMixin<ShadowView>,
        AskOnStart<ShadowView> {
  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => kWhichShadow;

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: a.item.singular,
          child: Objeto3d(item: a.item, size: 128, jugada: solved),
        ),
        const SizedBox(height: Tokens.s16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Tokens.s8,
          runSpacing: Tokens.s8,
          children: [
            for (final (i, item) in a.options.indexed)
              SlabButton(
                key: ValueKey('pick-$i'),
                label: 'Sombra ${i + 1}: ${item.singular}',
                width: 84,
                height: 92,
                color: Tokens.skyLight,
                state: stateOf(i),
                onTap: () => pick(
                  i,
                  ok: item == a.item,
                  say: item.singular,
                ),
                // La sombra elegida recupera sus colores.
                child: stateOf(i) == OptionState.right
                    ? Objeto3d(item: item, size: 70)
                    : Silhouette(
                        color: Tokens.ink,
                        child: Objeto3d(item: item, size: 70),
                      ),
              ),
          ],
        ),
      ],
    );
  }
}

/// El que no es igual o no es del grupo.
class OddView extends StatefulWidget {
  const OddView({required this.activity, required this.ctx, super.key});

  final OddGame activity;
  final LessonContext ctx;

  @override
  State<OddView> createState() => _OddViewState();
}

class _OddViewState extends State<OddView>
    with SolvableMixin<OddView>, PickMixin<OddView>, AskOnStart<OddView> {
  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => widget.activity.byGroup ? kWhichOther : kWhichOdd;

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return SizedBox(
      width: 280,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: Tokens.s16,
        runSpacing: Tokens.s16,
        children: [
          for (final (i, item) in a.items.indexed)
            SlabButton(
              key: ValueKey('pick-$i'),
              label: item.singular,
              width: 124,
              height: 130,
              color: Tokens.amberFill,
              state: stateOf(i),
              onTap: () => pick(i, ok: i == a.odd, say: item.singular),
              child: Objeto3d(
                item: item,
                size: 98,
                jugada: stateOf(i),
                delay: Duration(milliseconds: 150 * i),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dos canastas: el objeto se arrastra a la suya, o se toca la canasta.
class SortView extends StatefulWidget {
  const SortView({required this.activity, required this.ctx, super.key});

  final SortGame activity;
  final LessonContext ctx;

  @override
  State<SortView> createState() => _SortViewState();
}

class _SortViewState extends State<SortView>
    with SolvableMixin<SortView>, AskOnStart<SortView> {
  /// Cuántos objetos ya están guardados: el que sigue es el que se ve.
  int _done = 0;
  int? _wrongBin;

  SortGame get _a => widget.activity;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => saySort(_a.by);

  void _put(int bin) {
    if (solved) return;
    if (_a.items[_done].bin != bin) {
      setState(() => _wrongBin = bin);
      flash(() => _wrongBin = null);
      ctx.miss();
      return;
    }
    ctx
      ..hit()
      ..say(_a.items[_done].item.singular);
    setState(() => _done++);
    if (_done < _a.items.length) return;
    burstConfetti(context);
    solve(ctx.onDone, delay: const Duration(milliseconds: 1500));
  }

  bool get _bySize => _a.by == SortBy.tamano;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final item = min(box.maxHeight * .32, 130).toDouble();
      final next = _done < _a.items.length ? _a.items[_done] : null;
      return Padding(
        padding: const EdgeInsets.all(Tokens.s12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 520),
            child: Column(
              children: [
                SizedBox(
                  height: item,
                  child: next == null
                      ? null
                      : Draggable<int>(
                          key: ValueKey('sort-item-$_done'),
                          data: _done,
                          feedback: SortItemView(next, size: item * 1.1),
                          childWhenDragging: const SizedBox.shrink(),
                          child: Semantics(
                            label: SortItemView.label(next, bySize: _bySize),
                            child: SortItemView(next, size: item),
                          ),
                        ),
                ),
                const SizedBox(height: Tokens.s12),
                Expanded(
                  child: Row(
                    children: [
                      for (final (i, bin) in _a.bins.indexed) ...[
                        if (i > 0) const SizedBox(width: Tokens.s12),
                        Expanded(child: _basket(i, bin)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _basket(int i, SortItem bin) => DragTarget<int>(
    onAcceptWithDetails: (_) => _put(i),
    builder: (context, over, _) {
      final inside = [
        for (final it in _a.items.take(_done))
          if (it.bin == i) it,
      ];
      return Semantics(
        button: true,
        label:
            'Canasta: ${SortItemView.label(bin, bySize: _bySize)}. '
            '${inside.length} guardados',
        excludeSemantics: true,
        onTap: () => _put(i),
        child: GestureDetector(
          key: ValueKey('bin-$i'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _put(i),
          child: AnimatedScale(
            scale: over.isNotEmpty ? 1.05 : 1,
            duration: const Duration(milliseconds: 120),
            child: LayoutBuilder(
              builder: (_, box) => CustomPaint(
                painter: _BasketPainter(
                  color: bin.tint == null
                      ? Tokens.boardWood
                      : tintColor(bin.tint!),
                  wrong: _wrongBin == i,
                ),
                child: Stack(
                  children: [
                    // Lo guardado asoma por la boca de la canasta.
                    Positioned(
                      left: box.maxWidth * .1,
                      right: box.maxWidth * .1,
                      bottom: box.maxHeight * .5,
                      height: box.maxHeight * .34,
                      child: FittedBox(
                        alignment: Alignment.bottomCenter,
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            for (final it in inside) SortItemView(it, size: 52),
                          ],
                        ),
                      ),
                    ),
                    // Etiqueta con la muestra.
                    Positioned.fill(
                      top: box.maxHeight * .52,
                      bottom: box.maxHeight * .06,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(Tokens.s4),
                          decoration: BoxDecoration(
                            color: Tokens.cream,
                            borderRadius: BorderRadius.circular(Tokens.radiusS),
                            boxShadow: const [Tokens.shadowS],
                          ),
                          child: SortItemView(
                            bin,
                            size: min(box.maxHeight * .3, box.maxWidth * .5),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Canasta tejida, con volumen.
class _BasketPainter extends CustomPainter {
  const _BasketPainter({required this.color, required this.wrong});

  final Color color;
  final bool wrong;

  @override
  void paint(Canvas canvas, Size s) {
    final top = s.height * .46;
    final body = Path()
      ..moveTo(0, top)
      ..lineTo(s.width, top)
      ..lineTo(s.width * .9, s.height - 14)
      ..quadraticBezierTo(
        s.width * .89,
        s.height - 2,
        s.width * .8,
        s.height - 2,
      )
      ..lineTo(s.width * .2, s.height - 2)
      ..quadraticBezierTo(
        s.width * .11,
        s.height - 2,
        s.width * .1,
        s.height - 14,
      )
      ..close();
    final rect = Offset.zero & s;
    // Boca: el fondo oscuro que se ve detrás de lo guardado.
    canvas
      ..drawOval(
        Rect.fromLTRB(0, top - s.height * .07, s.width, top + s.height * .07),
        Paint()..color = shade(color, .55),
      )
      ..drawPath(
        body.shift(const Offset(0, 5)),
        Paint()
          ..color = Tokens.ink.withValues(alpha: .2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(
        body,
        Paint()
          ..shader = LinearGradient(
            colors: [
              shade(color, .2),
              Color.lerp(color, Tokens.white, .3)!,
              color,
              shade(color),
            ],
            stops: const [0, .3, .65, 1],
          ).createShader(rect),
      )
      ..save()
      ..clipPath(body);
    final weave = Paint()
      ..color = shade(color, .4).withValues(alpha: .35)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (var y = top + 16; y < s.height; y += 16) {
      canvas.drawLine(Offset(0, y), Offset(s.width, y), weave);
    }
    for (var x = 12.0; x < s.width; x += 22) {
      canvas.drawLine(
        Offset(x, top),
        Offset(s.width / 2 + (x - s.width / 2) * .8, s.height),
        weave,
      );
    }
    canvas.restore();
    // Borde grueso.
    final rim = RRect.fromRectAndRadius(
      Rect.fromLTRB(-2, top - 4, s.width + 2, top + 13),
      const Radius.circular(9),
    );
    canvas
      ..drawRRect(rim.shift(const Offset(0, 3)), Paint()..color = shade(color))
      ..drawRRect(
        rim,
        Paint()
          ..color = wrong
              ? Tokens.danger
              : Color.lerp(color, Tokens.white, .45)!,
      );
  }

  @override
  bool shouldRepaint(_BasketPainter old) =>
      old.color != color || old.wrong != wrong;
}

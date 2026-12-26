import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/figura_3d.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/domain/games/letter_names.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/games/logic_views.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/math/math_views.dart';

/// Dibujo recortado de una palabra.
class LetterWordPicture extends StatelessWidget {
  const LetterWordPicture(
    this.word, {
    required this.size,
    this.happy = false,
    super.key,
  });

  final LetterWord word;
  final double size;
  final bool happy;

  @override
  Widget build(BuildContext context) => word.item == null
      ? Figura3d(
          levelId: word.figure!,
          estado: happy ? FiguraEstado.fiesta : FiguraEstado.reposo,
          size: size,
          respaldo: SizedBox.square(dimension: size),
        )
      : Objeto3d(item: word.item!, size: size, jugada: happy);
}

/// "¿Con qué letra empieza?": la sombra cuelga en el bosque entre hojas con
/// letras; al tocar la correcta, la hoja que tapa la palabra se va y la
/// sombra toma color.
class FirstLetterView extends StatefulWidget {
  const FirstLetterView({required this.activity, required this.ctx, super.key});

  final FirstLetterGame activity;
  final LessonContext ctx;

  @override
  State<FirstLetterView> createState() => _FirstLetterViewState();
}

class _FirstLetterViewState extends State<FirstLetterView>
    with
        SolvableMixin<FirstLetterView>,
        PickMixin<FirstLetterView>,
        AskOnStart<FirstLetterView> {
  /// "¿Con qué letra empieza?" dura 1,7 s.
  static const _questionTime = Duration(milliseconds: 2000);
  Timer? _word;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => kWhichLetter;

  String get _said => widget.activity.word.word;

  @override
  void initState() {
    super.initState();
    _word = Timer(_questionTime, () {
      if (!mounted || solved) return;
      ctx
        ..say(_said)
        ..hud.setSpeaker(() => ctx.say(_said));
    });
  }

  @override
  void dispose() {
    _word?.cancel();
    super.dispose();
  }

  void _tap(int i, String letter) {
    _word?.cancel();
    final ok = letter == widget.activity.word.letter;
    pick(i, ok: ok, say: _said, delay: const Duration(milliseconds: 2400));
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final leaf = min(
          w / (a.options.length + .6),
          min(h * .3, 120),
        ).toDouble();
        final picture = min(h * .36, w * .5);
        return Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: ForestPainter()),
            ),
            // La sombra cuelga de su hilo.
            Positioned(
              left: 0,
              right: 0,
              top: h * .37,
              height: picture,
              child: Center(
                child: Semantics(
                  label: solved ? _said : 'Dibujo escondido',
                  excludeSemantics: true,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: solved
                        ? LetterWordPicture(
                            a.word,
                            key: const ValueKey('color'),
                            size: picture,
                            happy: true,
                          )
                        : Silhouette(
                            key: const ValueKey('sombra'),
                            color: Tokens.blueAction,
                            child: LetterWordPicture(a.word, size: picture),
                          ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, l) in a.options.indexed)
                    HangingLeaf(
                      key: ValueKey('pick-$i'),
                      letter: l,
                      size: leaf,
                      // Unas cuelgan más abajo que otras.
                      drop: h * (i.isEven ? .05 : .01) + 8,
                      state: stateOf(i),
                      onTap: () => _tap(i, l),
                    ),
                ],
              ),
            ),
            Positioned(
              left: Tokens.s16,
              right: Tokens.s16,
              bottom: h * .02,
              height: min(h * .24, 110),
              child: _WoodSign(word: a.word.word, open: solved),
            ),
          ],
        );
      },
    );
  }
}

/// Hoja con una letra, colgada de un hilo, que se mece.
class HangingLeaf extends StatefulWidget {
  const HangingLeaf({
    required this.letter,
    required this.size,
    required this.drop,
    required this.state,
    required this.onTap,
    super.key,
  });

  final String letter;
  final double size;
  final double drop;
  final OptionState state;
  final VoidCallback? onTap;

  @override
  State<HangingLeaf> createState() => _HangingLeafState();
}

class _HangingLeafState extends State<HangingLeaf>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      unawaited(_c.repeat());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final right = widget.state == OptionState.right;
    final wrong = widget.state == OptionState.wrong;
    final height = widget.drop + widget.size * 1.15;
    return Semantics(
      button: true,
      label: 'letra ${kLetterNames[widget.letter]}',
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.rotate(
            alignment: Alignment.topCenter,
            angle:
                (wrong ? .16 : .045) *
                sin(2 * pi * (_c.value + widget.letter.codeUnitAt(0) / 7)),
            child: child,
          ),
          child: SizedBox(
            width: widget.size,
            height: height,
            child: CustomPaint(
              painter: LeafPainter(
                drop: widget.drop,
                color: right
                    ? Tokens.gold
                    : wrong
                    ? Tokens.learnWrongBorder
                    : Tokens.grass,
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  top: widget.drop + widget.size * .22,
                  bottom: widget.size * .2,
                ),
                child: FittedBox(
                  child: LetterText(
                    widget.letter,
                    style: TextStyle(
                      fontSize: Tokens.fontHero,
                      height: 1.1,
                      fontWeight: FontWeight.bold,
                      color: right ? Tokens.ink : Tokens.white,
                      shadows: right ? null : const [Tokens.textShadow],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hoja gruesa con nervadura, colgada de un hilo de largo [drop].
class LeafPainter extends CustomPainter {
  const LeafPainter({required this.color, this.drop = 0});

  final Color color;
  final double drop;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(0, drop, size.width, size.height);
    Offset at(double x, double y) =>
        Offset(r.left + x * r.width, r.top + y * r.height);
    if (drop > 0) {
      canvas.drawLine(
        Offset(size.width / 2, 0),
        at(.5, .06),
        Paint()
          ..color = Tokens.cream
          ..strokeWidth = 3,
      );
    }
    Path leaf() {
      final p = Path()..moveTo(at(.5, .03).dx, at(.5, .03).dy);
      void curve(Offset a, Offset b, Offset c) =>
          p.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
      curve(at(.78, .10), at(1.02, .32), at(.93, .58));
      curve(at(.87, .78), at(.68, .88), at(.5, .97));
      curve(at(.32, .88), at(.13, .78), at(.07, .58));
      curve(at(-.02, .32), at(.22, .10), at(.5, .03));
      return p..close();
    }

    final path = leaf();
    for (var d = 6.0; d > 0; d--) {
      canvas.drawPath(
        path.shift(Offset(0, d)),
        Paint()..color = shade(color, .45),
      );
    }
    canvas
      ..drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.5),
            radius: 1,
            colors: [
              Color.lerp(color, Tokens.white, .4)!,
              color,
              shade(color, .35),
            ],
            stops: const [0, .5, 1],
          ).createShader(r),
      )
      ..save()
      ..clipPath(path);
    final vein = Paint()
      ..color = shade(color, .4).withValues(alpha: .4)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(at(.5, .05), at(.5, .95), vein);
    for (final y in [.32, .5, .68]) {
      canvas
        ..drawLine(at(.5, y + .1), at(.12, y - .06), vein)
        ..drawLine(at(.5, y + .1), at(.88, y - .06), vein);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LeafPainter old) => old.color != color || old.drop != drop;
}

/// Letrero de madera con la palabra; una hoja tapa la primera letra.
class _WoodSign extends StatelessWidget {
  const _WoodSign({required this.word, required this.open});

  final String word;
  final bool open;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: Tokens.fontHero,
      fontWeight: FontWeight.bold,
      height: 1.2,
      color: Tokens.white,
      shadows: [Tokens.textShadow],
    );
    return Semantics(
      label: open ? word : 'Palabra sin la primera letra',
      excludeSemantics: true,
      child: CustomPaint(
        painter: const _SignPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Tokens.s24,
            Tokens.s6,
            Tokens.s24,
            Tokens.s16,
          ),
          child: FittedBox(
            child: open
                ? LetterText(word, style: style)
                : Row(
                    children: [
                      const SizedBox(
                        width: 44,
                        height: 50,
                        child: CustomPaint(
                          painter: LeafPainter(color: Tokens.grass),
                        ),
                      ),
                      const SizedBox(width: Tokens.s4),
                      LetterText(word.substring(1), style: style),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _SignPainter extends CustomPainter {
  const _SignPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height * .84;
    final notch = h * .22;
    final post = Paint()..color = Tokens.boardWoodDark;
    for (final x in [.2, .8]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(s.width * x, s.height * .85),
          width: 18,
          height: s.height * .3,
        ),
        post,
      );
    }
    final plank = Path()
      ..moveTo(notch, 0)
      ..lineTo(s.width - notch, 0)
      ..lineTo(s.width, h / 2)
      ..lineTo(s.width - notch, h)
      ..lineTo(notch, h)
      ..lineTo(0, h / 2)
      ..close();
    canvas
      ..drawPath(plank.shift(const Offset(0, 7)), post)
      ..drawPath(
        plank,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Tokens.boardWood,
              shade(Tokens.boardWoodDark, .05),
              shade(Tokens.boardWoodDark, .2),
            ],
            stops: const [0, .25, 1],
          ).createShader(Offset.zero & s),
      )
      ..save()
      ..clipPath(plank);
    final grain = Paint()
      ..color = Tokens.ink.withValues(alpha: .14)
      ..strokeWidth = 2;
    for (final y in [.3, .55, .78]) {
      canvas.drawLine(Offset(0, h * y), Offset(s.width, h * y - 4), grain);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SignPainter old) => false;
}

/// Bosque: cielo, árboles con volumen y pasto.
class ForestPainter extends CustomPainter {
  const ForestPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final all = Offset.zero & s;
    canvas
      ..save()
      ..clipRect(all);
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Tokens.lookSkyTop, Tokens.lookSkyBottom],
        ).createShader(all),
    );
    void hill(double y, double lift, Color c) {
      final p = Path()
        ..moveTo(0, s.height * y)
        ..quadraticBezierTo(
          s.width * .3,
          s.height * (y - lift),
          s.width * .6,
          s.height * y,
        )
        ..quadraticBezierTo(
          s.width * .85,
          s.height * (y + lift * .6),
          s.width,
          s.height * (y - lift * .3),
        )
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close();
      canvas.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(c, Tokens.white, .25)!, c],
          ).createShader(Rect.fromLTRB(0, s.height * (y - lift), 1, s.height)),
      );
    }

    void tree(double x, double base, double r, Color c) {
      final foot = Offset(s.width * x, s.height * base);
      final trunk = Rect.fromCenter(
        center: foot - Offset(0, r * .5),
        width: r * .42,
        height: r * 1.3,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(trunk, Radius.circular(r * .12)),
        Paint()
          ..shader = const LinearGradient(
            colors: [Tokens.boardWood, Tokens.boardWoodDark],
          ).createShader(trunk),
      );
      for (final (dx, dy, k) in const [
        (-.6, -1.5, .72),
        (.6, -1.5, .72),
        (0.0, -2.1, .9),
        (0.0, -1.35, .85),
      ]) {
        final at = foot + Offset(dx * r, dy * r);
        canvas.drawCircle(
          at,
          r * k,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.4, -.5),
              colors: [
                Color.lerp(c, Tokens.white, .35)!,
                c,
                shade(c, .25),
              ],
              stops: const [0, .55, 1],
            ).createShader(Rect.fromCircle(center: at, radius: r * k)),
        );
      }
    }

    final r = s.shortestSide * .13;
    hill(.72, .1, Tokens.grassLight);
    tree(.06, .82, r, Tokens.grass);
    tree(.93, .8, r * 1.1, Tokens.grass);
    tree(.2, .74, r * .6, Tokens.success);
    tree(.8, .73, r * .55, Tokens.success);
    hill(.82, .05, Tokens.meadowLight);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ForestPainter old) => false;
}

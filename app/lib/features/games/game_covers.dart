import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/figura_3d.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/emotion.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/features/games/emotion_views.dart';
import 'package:silabilandia/features/games/first_letter_view.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/games/jigsaw.dart';
import 'package:silabilandia/features/math/number_3d.dart';

/// Portada 3D de un juego. Se dibuja a 300 x 170 y se escala.
class Cover extends StatelessWidget {
  const Cover({required this.child, super.key});

  final Widget child;

  static const size = Size(300, 170);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Tokens.sky,
          Tokens.skyLight,
          Tokens.grassLight,
          Tokens.grass,
        ],
        stops: [0, .66, .66, 1],
      ),
    ),
    // Es solo un dibujo: sus fichas no deben quedarse con el toque.
    child: IgnorePointer(
      child: FittedBox(
        child: SizedBox.fromSize(size: size, child: child),
      ),
    ),
  );
}

class GameCover extends StatelessWidget {
  const GameCover(this.game, {super.key});

  final Game game;

  @override
  Widget build(BuildContext context) => Cover(
    child: switch (game) {
      Game.memoria => _row([
        _card(const Objeto3d(item: MathItem.estrella, size: 66)),
        _card(
          const Icon(Icons.star_rounded, size: 52, color: Tokens.rimAmber),
          color: Tokens.worldAccents[2],
        ),
        _card(const Objeto3d(item: MathItem.estrella, size: 66)),
      ]),
      Game.rompecabezas => const JigsawCover(),
      Game.logica => _row(const [
        Objeto3d(item: MathItem.circulo, size: 66),
        Objeto3d(item: MathItem.triangulo, size: 66),
        Objeto3d(item: MathItem.circulo, size: 66),
        Number3d('?', size: 72, color: Tokens.pink),
      ]),
      Game.letra => _row([
        const SizedBox(
          width: 92,
          height: 104,
          child: CustomPaint(
            painter: LeafPainter(color: Tokens.success),
            child: Center(
              child: Number3d('P', size: 52, color: Tokens.white),
            ),
          ),
        ),
        const Silhouette(
          color: Tokens.blueAction,
          child: Objeto3d(item: MathItem.pato, size: 110),
        ),
      ]),
      Game.emociones => _row(const [
        EmotionFace(Emotion.alegre, EmotionActor.nino, size: 118),
        EmotionFace(Emotion.sorprendido, EmotionActor.nina, size: 118),
      ]),
    },
  );

  static Widget _row(List<Widget> children) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: children,
  );

  static Widget _card(Widget child, {Color color = Tokens.cream}) => SlabButton(
    label: '',
    onTap: null,
    width: 82,
    height: 104,
    color: color,
    child: child,
  );
}

/// Piezas de colores, la última a medio poner.
class JigsawCover extends StatelessWidget {
  const JigsawCover({this.columns = 2, this.rows = 2, super.key});

  final int columns;
  final int rows;

  @override
  Widget build(BuildContext context) {
    final cut = JigsawCut(columns, rows, 5);
    final cell = Size.square(130 / rows);
    final n = columns * rows;
    final m = PiecePainter.margin(cell);
    final full = PiecePainter.fullSize(cell);
    const colors = [
      Tokens.learnWrongBorder,
      Tokens.gold,
      Tokens.blueAction,
      Tokens.success,
    ];
    return Stack(
      children: [
        for (var i = 0; i < n; i++)
          Positioned(
            left:
                (Cover.size.width - columns * cell.width) / 2 +
                (i % columns) * cell.width -
                m +
                (i == n - 1 ? cell.width * .4 : 0),
            top:
                14 +
                (i ~/ columns) * cell.height -
                m +
                (i == n - 1 ? cell.width * .16 : 0),
            width: full.width,
            height: full.height,
            child: Transform.rotate(
              angle: i == n - 1 ? .2 : 0,
              child: CustomPaint(
                painter: PiecePainter(
                  cut: cut,
                  index: i,
                  cell: cell,
                  color: colors[(i + i ~/ columns) % colors.length],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Portada de toda la sección: piezas, una carta y un personaje.
class GamesCover extends StatelessWidget {
  const GamesCover({super.key});

  @override
  Widget build(BuildContext context) => Cover(
    child: Stack(
      children: [
        const Positioned.fill(left: -76, right: 76, child: JigsawCover()),
        Positioned(
          right: 92,
          top: 38,
          child: Transform.rotate(
            angle: -.12,
            child: GameCover._card(
              const Objeto3d(item: MathItem.estrella, size: 66),
            ),
          ),
        ),
        const Positioned(
          right: 2,
          bottom: 10,
          child: EmotionFace(Emotion.alegre, EmotionActor.nina, size: 104),
        ),
      ],
    ),
  );
}

class CreateCover extends StatelessWidget {
  const CreateCover({super.key});

  @override
  Widget build(BuildContext context) => const Cover(
    child: Stack(
      children: [
        Positioned(
          left: 24,
          bottom: 14,
          child: Figura3d(
            levelId: 'v',
            estado: FiguraEstado.saludo,
            size: 104,
            respaldo: SizedBox(),
          ),
        ),
        Positioned(
          right: 26,
          bottom: 12,
          child: Objeto3d(item: MathItem.flor, size: 84),
        ),
        Positioned(
          right: 96,
          top: 6,
          child: Objeto3d(item: MathItem.globo, size: 72),
        ),
      ],
    ),
  );
}

/// Texto con volumen y los colores del arcoíris.
class RainbowText extends StatelessWidget {
  const RainbowText(this.text, {required this.size, super.key});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => ShaderMask(
    shaderCallback: (r) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [for (final c in kRainbow) Color.lerp(c, Tokens.white, .15)!],
    ).createShader(r),
    child: Number3d(text, size: size, color: Tokens.white),
  );
}

class TraceCover extends StatelessWidget {
  const TraceCover({super.key});

  @override
  Widget build(BuildContext context) =>
      const Cover(child: Center(child: RainbowText('A 1', size: 110)));
}

/// Ítem del nivel para su tarjeta.
Widget levelArt(GameLevel level) => Cover(
  child: Center(
    child: switch (level.spec) {
      MemorySpec(kind: MemoryKind.dibujos, :final pairs) => GameCover._row([
        for (var i = 0; i < 2; i++)
          Objeto3d(
            item: switch (pairs) {
              3 => MathItem.pato,
              6 => MathItem.pez,
              _ => MathItem.carro,
            },
            size: 96,
          ),
      ]),
      MemorySpec(kind: MemoryKind.numeros, :final pairs) => GameCover._row([
        Number3d('$pairs', size: 96),
        CountedItems(MathItem.manzana, pairs, size: 120),
      ]),
      MemorySpec(kind: MemoryKind.letras, :final pairs) => () {
        final l = switch (pairs) {
          3 => 'a',
          6 => 'e',
          _ => 'g',
        };
        return GameCover._row([
          Number3d(l.toUpperCase(), size: 96, color: Tokens.pink),
          Number3d(l, size: 96),
        ]);
      }(),
      PuzzleSpec(:final columns, :final rows) => JigsawCover(
        columns: columns,
        rows: rows,
      ),
      SeriesSpec() => GameCover._row(const [
        Objeto3d(item: MathItem.manzana, size: 66),
        Objeto3d(item: MathItem.pez, size: 66),
        Objeto3d(item: MathItem.manzana, size: 66),
        Number3d('?', size: 72, color: Tokens.pink),
      ]),
      ShadowSpec() => GameCover._row(const [
        Objeto3d(item: MathItem.carro, size: 100),
        Silhouette(
          color: Tokens.ink,
          child: Objeto3d(item: MathItem.carro, size: 100),
        ),
      ]),
      OddSpec(:final byGroup) => GameCover._row([
        const Objeto3d(item: MathItem.fresa, size: 72),
        Objeto3d(item: byGroup ? MathItem.manzana : MathItem.fresa, size: 72),
        const Objeto3d(item: MathItem.pez, size: 72),
      ]),
      SortSpec(:final by) => GameCover._row([
        for (final it in switch (by) {
          SortBy.color => const [
            SortItem(MathItem.circulo, tint: Tint.rojo),
            SortItem(MathItem.cuadrado, tint: Tint.azul),
            SortItem(MathItem.estrella, tint: Tint.rojo),
          ],
          SortBy.forma => const [
            SortItem(MathItem.circulo),
            SortItem(MathItem.triangulo),
            SortItem(MathItem.circulo),
          ],
          SortBy.tamano => const [
            SortItem(MathItem.pato),
            SortItem(MathItem.pato, big: false),
          ],
          SortBy.grupo => const [
            SortItem(MathItem.manzana),
            SortItem(MathItem.pato),
            SortItem(MathItem.fresa),
          ],
        })
          SortItemView(it, size: 84),
      ]),
      FirstLetterSpec(:final consonants, :final vowels) => GameCover._row([
        for (final l in [if (vowels) 'A', if (consonants) 'M'])
          SizedBox(
            width: 92,
            height: 104,
            child: CustomPaint(
              painter: const LeafPainter(color: Tokens.success),
              child: Center(
                child: Number3d(l, size: 52, color: Tokens.white),
              ),
            ),
          ),
      ]),
      MeetEmotionsSpec() => const EmotionFace(
        Emotion.alegre,
        EmotionActor.nino,
        size: 130,
      ),
      PickEmotionSpec(:final options) => GameCover._row([
        for (final e in Emotion.values.skip(1).take(options == 2 ? 2 : 3))
          EmotionFace(e, EmotionActor.gato, size: options == 2 ? 116 : 90),
      ]),
      SituationsSpec(:final part) => GameCover._row([
        ClipRRect(
          borderRadius: BorderRadius.circular(Tokens.radiusM),
          child: ColoredBox(
            color: Tokens.fondoDibujo,
            child: Image.asset(
              'assets/palabras3d/${part == 0 ? 'helado' : 'regalo'}.webp',
              width: 104,
              height: 104,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.square(dimension: 104),
            ),
          ),
        ),
        const EmotionFace(Emotion.triste, EmotionActor.nina, size: 116),
      ]),
    },
  ),
);

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/games/game_activity.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/memory_view.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/math/math_views.dart';
import 'package:silabilandia/features/math/number_3d.dart';

/// Memoria de la sección Juegos. Destapar dos distintas no es un fallo.
class MemoryGameView extends StatefulWidget {
  const MemoryGameView({required this.activity, required this.ctx, super.key});

  final MemoryGame activity;
  final LessonContext ctx;

  @override
  State<MemoryGameView> createState() => _MemoryGameViewState();
}

class _MemoryGameViewState extends State<MemoryGameView>
    with SolvableMixin<MemoryGameView>, AskOnStart<MemoryGameView> {
  final List<int> _open = [];
  final Set<int> _matched = {};
  Timer? _closeTimer;

  List<GameCard> get _cards => widget.activity.cards;

  @override
  LessonContext get ctx => widget.ctx;

  @override
  String get question => kFindPairs;

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  void _tap(int i) {
    if (solved) return;
    ctx.say(_cards[i].spoken);
    if (_matched.contains(i) || _open.contains(i)) return;
    // Si el niño sigue tocando, no espera: se tapan las dos anteriores.
    if (_open.length == 2) _closeOpen();
    setState(() => _open.add(i));
    if (_open.length < 2) return;
    if (_cards[_open[0]].pair == _cards[_open[1]].pair) {
      setState(() {
        _matched.addAll(_open);
        _open.clear();
      });
      ctx.hit();
      burstConfetti(context);
      if (_matched.length == _cards.length) {
        solve(ctx.onDone, delay: kMemoryDoneDelay);
      }
    } else {
      ctx.hud.setMessage(kTryAgain);
      _closeTimer = Timer(kMemoryPeek, () {
        if (mounted) _closeOpen();
      });
    }
  }

  void _closeOpen() {
    _closeTimer?.cancel();
    setState(_open.clear);
    ctx.hud.setMessage(kFindPairs);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = Tokens.s8;
      const pad = Tokens.s12;
      final w = box.maxWidth - 2 * pad;
      final h = box.maxHeight - 2 * pad;
      // La cuadrícula que deja las cartas más grandes.
      var columns = 2;
      var size = 0.0;
      for (var c = 2; c <= 8; c++) {
        if (_cards.length % c != 0) continue;
        final rows = _cards.length ~/ c;
        final s = min((w - gap * (c - 1)) / c, (h - gap * (rows - 1)) / rows);
        if (s > size) {
          size = s;
          columns = c;
        }
      }
      size = min(size, 170).floorToDouble();
      return Center(
        child: SizedBox(
          width: size * columns + gap * (columns - 1),
          child: Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (i, card) in _cards.indexed)
                _FlipCard(
                  key: ValueKey('card-$i'),
                  card: card,
                  size: size,
                  number: i + 1,
                  faceUp: _open.contains(i) || _matched.contains(i),
                  matched: _matched.contains(i),
                  onTap: () => _tap(i),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Carta gruesa que gira al destaparse.
class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.card,
    required this.size,
    required this.number,
    required this.faceUp,
    required this.matched,
    required this.onTap,
    super.key,
  });

  final GameCard card;
  final double size;
  final int number;
  final bool faceUp;
  final bool matched;
  final VoidCallback onTap;

  Widget _slab(Color color, Color border, Widget child) {
    final depth = size * .07;
    final radius = BorderRadius.circular(size * .18);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            top: depth,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: shade(border, .25),
                borderRadius: radius,
                boxShadow: const [Tokens.shadowS],
              ),
            ),
          ),
          Positioned.fill(
            bottom: depth,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(color, Tokens.white, .35)!, color],
                ),
                border: Border.all(color: border, width: 3),
              ),
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }

  Widget _face() {
    final inner = size * .76;
    return switch (card.face) {
      final ItemFace f => Objeto3d(item: f.item, size: inner, jugada: matched),
      final CountFace f => CountedItems(f.item, f.number, size: inner),
      final NumberFace f => _glyph('${f.number}', Tokens.blueAction),
      final LetterFace f => _glyph(
        f.letter,
        f.letter == f.letter.toUpperCase() ? Tokens.pink : Tokens.blueAction,
      ),
    };
  }

  Widget _glyph(String text, Color color) => SizedBox.square(
    dimension: size * .74,
    child: FittedBox(
      child: Number3d(
        text,
        size: Tokens.fontNumberHero,
        color: color,
        jugada: matched,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: faceUp
        ? 'Carta $number, ${card.label}${matched ? ', con pareja' : ''}'
        : 'Carta $number, tapada',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: faceUp ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        builder: (_, t, _) {
          final front = t >= .5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .0015)
              ..rotateY(front ? (t - 1) * pi : t * pi),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (front)
                  _slab(
                    Tokens.cream,
                    matched ? Tokens.success : Tokens.rimAmber,
                    _face(),
                  )
                else
                  _slab(
                    Tokens.worldAccents[2],
                    Tokens.white,
                    Icon(
                      Icons.star_rounded,
                      size: size * .6,
                      color: Tokens.rimAmber,
                      shadows: const [Tokens.textShadow],
                    ),
                  ),
                if (front && matched)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Tokens.success,
                      size: min(30, size * .36),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';
import 'package:silabilandia/features/lesson/word_image.dart';

/// Tiempo que dos cartas distintas quedan destapadas: alcanza para verlas y
/// oír la segunda.
const kMemoryPeek = Duration(milliseconds: 1800);

/// Pausa al juntar la última pareja, para que se oiga completa.
const kMemoryDoneDelay = Duration(milliseconds: 1800);

/// Juego de memoria: junta cada sílaba con el dibujo que la lleva.
///
/// Destapar dos cartas distintas no cuenta como fallo: al principio nadie sabe
/// dónde está cada una, y restar estrellas castigaría la mala suerte.
class MemoryView extends StatefulWidget {
  const MemoryView({required this.activity, required this.ctx, super.key});

  final MemoryActivity activity;
  final ActivityContext ctx;

  @override
  State<MemoryView> createState() => _MemoryViewState();
}

class _MemoryViewState extends State<MemoryView>
    with SolvableMixin<MemoryView> {
  /// Cartas destapadas que aún no tienen pareja (índices).
  final List<int> _open = [];
  final Set<int> _matched = {};
  Timer? _closeTimer;

  List<MemoryCard> get _cards => widget.activity.cards;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.ctx
        ..announce(kFindPairs, () => widget.ctx.say(kFindPairs))
        ..say(kFindPairs);
    });
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  void _tap(int i) {
    if (solved) return;
    widget.ctx.say(_cards[i].spoken);
    // Una carta ya destapada solo repite su sonido.
    if (_matched.contains(i) || _open.contains(i)) return;
    // Si el niño sigue tocando, no espera: se tapan las dos anteriores.
    if (_open.length == 2) _closeOpen();
    setState(() => _open.add(i));
    if (_open.length < 2) return;

    final a = _cards[_open[0]];
    final b = _cards[_open[1]];
    if (a.isImage != b.isImage && a.pair.syllable == b.pair.syllable) {
      setState(() {
        _matched.addAll(_open);
        _open.clear();
      });
      widget.ctx.hit();
      burstConfetti(context);
      if (_matched.length == _cards.length) {
        solve(widget.ctx.onDone, delay: kMemoryDoneDelay);
      }
    } else {
      widget.ctx.hud.setMessage(kTryAgain);
      _closeTimer = Timer(kMemoryPeek, () {
        if (mounted) _closeOpen();
      });
    }
  }

  void _closeOpen() {
    _closeTimer?.cancel();
    setState(_open.clear);
    widget.ctx.hud.setMessage(kFindPairs);
  }

  @override
  Widget build(BuildContext context) {
    final columns = _cards.length <= 4 ? 2 : 3;
    const gap = Tokens.s12;
    return LayoutBuilder(
      builder: (context, box) {
        final size = min(
          150,
          (box.maxWidth - gap * (columns - 1)) / columns,
        ).floorToDouble();
        return Center(
          child: SizedBox(
            width: size * columns + gap * (columns - 1),
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < _cards.length; i++)
                  _CardTile(
                    key: Key('memory-$i'),
                    card: _cards[i],
                    book: widget.ctx.book,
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
}

/// Carta que gira al destaparse. El reverso dice si esconde una sílaba o un
/// dibujo, para que el niño busque una de cada tipo.
class _CardTile extends StatelessWidget {
  const _CardTile({
    required this.card,
    required this.book,
    required this.size,
    required this.number,
    required this.faceUp,
    required this.matched,
    required this.onTap,
    super.key,
  });

  final MemoryCard card;
  final Book book;
  final double size;
  final int number;
  final bool faceUp;
  final bool matched;
  final VoidCallback onTap;

  String get _label {
    final kind = card.isImage ? 'dibujo' : 'sílaba';
    if (!faceUp) return 'Carta $number, $kind, tapada';
    final shown = card.isImage ? 'dibujo' : 'sílaba ${card.pair.syllable}';
    return 'Carta $number, $shown${matched ? ', con pareja' : ''}';
  }

  Widget _back() {
    final color = card.isImage ? Tokens.accent : Tokens.blueAction;
    return AppCard(
      width: size,
      height: size,
      color: color,
      borderColor: Tokens.white,
      child: Icon(
        card.isImage ? Icons.image_rounded : Icons.abc_rounded,
        size: size * 0.6,
        color: Tokens.onColor(color),
      ),
    );
  }

  Widget _front() {
    final border = matched ? Tokens.success : Tokens.rimAmber;
    if (card.isImage) {
      return WordImage(
        book: book,
        word: card.pair.word,
        size: size,
        borderColor: border,
      );
    }
    return AppCard(
      width: size,
      height: size,
      borderColor: border,
      borderWidth: 5,
      padding: const EdgeInsets.all(Tokens.s8),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Letras3d(
            jugada: matched,
            child: LetterText(
              card.pair.syllable,
              maxLines: 1,
              style: const TextStyle(
                fontSize: Tokens.fontBig,
                fontWeight: FontWeight.bold,
                color: Tokens.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: _label,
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
          final front = t >= 0.5;
          // Pasada la mitad se muestra el frente, sin quedar en espejo.
          final angle = front ? (t - 1) * pi : t * pi;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (front) _front() else _back(),
                // La pareja lograda no se distingue solo por el color.
                if (front && matched)
                  const Positioned(
                    top: -6,
                    right: -6,
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Tokens.success,
                      size: 30,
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

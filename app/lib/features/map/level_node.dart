import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:silabilandia/core/plural.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/level_status.dart';

/// Nodo de un nivel en el mapa: botón "físico" con estrellas debajo.
/// El nivel actual late y muestra una burbuja que rebota; los bloqueados se
/// sacuden y vibran al tocarlos.
class LevelNode extends StatefulWidget {
  const LevelNode({
    required this.level,
    required this.status,
    required this.stars,
    required this.onOpen,
    required this.onLockedTap,
    this.imagePath,
    this.art,
    super.key,
  });

  static const width = 120.0;
  static const circle = 96.0;
  static const height = 146.0;

  /// Distancia del borde superior del nodo al círculo (deja sitio al pulso).
  static const circleTop = 4.0;

  final Level level;
  final LevelStatus status;
  final int stars;
  final VoidCallback onOpen;
  final VoidCallback onLockedTap;

  /// Asset del dibujo del nivel; null muestra la etiqueta como texto.
  final String? imagePath;

  /// Dibujo propio del nivel cuando no hay [imagePath] (null = la etiqueta).
  final Widget? art;

  @override
  State<LevelNode> createState() => _LevelNodeState();
}

class _LevelNodeState extends State<LevelNode>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _tap() {
    if (widget.status == LevelStatus.locked) {
      unawaited(HapticFeedback.mediumImpact());
      if (!MediaQuery.of(context).disableAnimations) {
        unawaited(_shake.forward(from: 0));
      }
      widget.onLockedTap();
    } else {
      unawaited(HapticFeedback.lightImpact());
      widget.onOpen();
    }
  }

  String get _semantics {
    final l = widget.level;
    return switch (widget.status) {
      LevelStatus.locked => 'Nivel ${l.etiqueta}, bloqueado',
      LevelStatus.current => 'Nivel ${l.etiqueta}, toca para jugar',
      LevelStatus.completed =>
        'Nivel ${l.etiqueta}, ${estrellasTexto(widget.stars)}, '
            'toca para repetir',
    };
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final locked = widget.status == LevelStatus.locked;
    final current = widget.status == LevelStatus.current;
    final base = locked
        ? Tokens.lockedGrey
        : Tokens.accessibleFill(Color(widget.level.color));
    final onBase = Tokens.onColor(base);

    final done = widget.status == LevelStatus.completed;
    final path = widget.imagePath;
    final borderColor = done
        ? Tokens.gold
        : path != null
        ? base
        : Tokens.white;

    final labelText = Padding(
      padding: const EdgeInsets.all(10),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.level.etiqueta,
            style: TextStyle(
              color: onBase,
              fontSize: Tokens.fontDisplay,
              fontWeight: FontWeight.bold,
              shadows: onBase == Tokens.white ? [Tokens.textShadow] : null,
            ),
          ),
        ),
      ),
    );
    // Si el dibujo no carga se muestra lo mismo que sin imagen (la etiqueta).
    Widget onError(BuildContext _, Object _, StackTrace? _) =>
        ColoredBox(color: base, child: labelText);

    final Widget content;
    if (path != null) {
      content = Stack(
        fit: StackFit.expand,
        children: [
          if (path.endsWith('.svg'))
            SvgPicture.asset(path, fit: BoxFit.cover, errorBuilder: onError)
          else
            Image.asset(path, fit: BoxFit.cover, errorBuilder: onError),
          if (locked) ...[
            ColoredBox(color: Tokens.lockedGrey.withValues(alpha: 0.55)),
            const Center(
              child: Icon(Icons.lock_rounded, color: Tokens.white, size: 34),
            ),
          ],
        ],
      );
    } else {
      content = locked
          ? const Center(
              child: Icon(Icons.lock_rounded, color: Tokens.white, size: 34),
            )
          : (widget.art == null
                ? labelText
                : Padding(
                    padding: const EdgeInsets.all(6),
                    child: FittedBox(child: widget.art),
                  ));
    }

    Widget button = Container(
      key: const ValueKey('level-circle'),
      width: LevelNode.circle,
      height: LevelNode.circle,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: path != null ? Tokens.white : base,
        border: Border.all(color: borderColor, width: 6),
        boxShadow: [
          Tokens.shadowNode,
          if (done) const BoxShadow(color: Tokens.glowYellow, spreadRadius: 4),
          if (current)
            BoxShadow(
              color: Tokens.accent.withValues(alpha: 0.8),
              blurRadius: 18,
              spreadRadius: 4,
            ),
        ],
      ),
      child: content,
    );

    if (current && !reduce) {
      button = button
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
            begin: const Offset(1, 1),
            end: const Offset(1.1, 1.1),
            duration: 800.ms,
            curve: Curves.easeInOut,
          );
    }

    Widget bubble = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Tokens.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          Tokens.shadowS,
        ],
      ),
      child: const Text(
        '¡Juega!',
        style: TextStyle(fontWeight: FontWeight.bold, color: Tokens.ink),
      ),
    );
    if (!reduce) {
      bubble = bubble
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: 0, end: -6, duration: 600.ms, curve: Curves.easeInOut);
    }

    return Semantics(
      button: true,
      label: _semantics,
      excludeSemantics: true,
      onTap: _tap,
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            sin(_shake.value * pi * 6) * 8 * (1 - _shake.value),
            0,
          ),
          child: child,
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tap,
          child: SizedBox(
            width: LevelNode.width,
            height: LevelNode.height,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Positioned(top: LevelNode.circleTop, child: button),
                if (path != null)
                  Positioned(
                    top: LevelNode.circleTop + LevelNode.circle - 14,
                    child: Container(
                      key: const ValueKey('level-pill'),
                      constraints: const BoxConstraints(
                        maxWidth: LevelNode.width,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: base,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Tokens.white, width: 3),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.level.etiqueta,
                          style: TextStyle(
                            color: onBase,
                            fontSize: Tokens.fontSmall,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (done)
                  Positioned(
                    top: LevelNode.circleTop + LevelNode.circle + 20,
                    child: _Stars(count: widget.stars),
                  ),
                if (current) Positioned(top: -30, child: bubble),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Icon(
          Icons.star_rounded,
          size: 22,
          color: i < count ? Tokens.accent : Tokens.whiteVeil,
        ),
    ],
  );
}

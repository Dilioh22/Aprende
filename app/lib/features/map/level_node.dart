import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
    super.key,
  });

  static const width = 120.0;
  static const circle = 84.0;
  static const height = 120.0;

  final Level level;
  final LevelStatus status;
  final int stars;
  final VoidCallback onOpen;
  final VoidCallback onLockedTap;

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
        'Nivel ${l.etiqueta}, ${widget.stars} estrellas, toca para repetir',
    };
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final locked = widget.status == LevelStatus.locked;
    final current = widget.status == LevelStatus.current;
    final base = locked ? const Color(0xFFB8B8B8) : Color(widget.level.color);

    Widget button = Container(
      width: LevelNode.circle,
      height: LevelNode.circle,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: base,
        border: Border.all(color: Tokens.white, width: 5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            offset: const Offset(0, 6),
          ),
          if (current)
            BoxShadow(
              color: Tokens.accent.withValues(alpha: 0.8),
              blurRadius: 18,
              spreadRadius: 4,
            ),
        ],
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(10),
      child: locked
          ? const Icon(Icons.lock_rounded, color: Tokens.white, size: 34)
          : FittedBox(
              child: Text(
                widget.level.etiqueta,
                style: const TextStyle(
                  color: Tokens.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(color: Colors.black38, offset: Offset(0, 2)),
                  ],
                ),
              ),
            ),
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
          BoxShadow(color: Colors.black26, offset: Offset(0, 3)),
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
                Positioned(top: 4, child: button),
                if (widget.status == LevelStatus.completed)
                  Positioned(
                    top: LevelNode.circle + 8,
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
              size: 26,
              color: i < count ? Tokens.accent : const Color(0x66FFFFFF),
            ),
        ],
      );
}

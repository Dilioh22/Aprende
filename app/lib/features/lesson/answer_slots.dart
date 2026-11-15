import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Casillas donde se van colocando sílabas o palabras.
class AnswerSlots extends StatelessWidget {
  const AnswerSlots({required this.filled, required this.total, super.key});

  final List<String> filled;
  final int total;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: Tokens.s8,
    runSpacing: Tokens.s8,
    children: [
      for (var i = 0; i < total; i++)
        Container(
          constraints: const BoxConstraints(
            minWidth: Tokens.minTouch,
            minHeight: 56,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: i < filled.length ? Tokens.success : const Color(0x66FFFFFF),
            borderRadius: BorderRadius.circular(Tokens.radiusM),
            border: Border.all(color: Tokens.white, width: 3),
          ),
          alignment: Alignment.center,
          child: Text(
            i < filled.length ? filled[i] : '',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Tokens.white,
            ),
          ),
        ),
    ],
  );
}

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/parents/parents_providers.dart';

/// Muestra [child] (un cuento o una canción) con el tipo de letra del jugador.
class PlayerLetters extends ConsumerWidget {
  const PlayerLetters({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(currentPlayerProvider).value?.id;
    final style = id == null
        ? null
        : ref.watch(playerLetterStyleProvider(id)).value;
    return LetterStyleScope(
      letterStyle: style ?? LetterStyle.lower,
      child: child,
    );
  }
}

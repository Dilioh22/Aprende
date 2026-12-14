import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/avatars.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// El compañero del niño: muestra el avatar que eligió al registrarse. Si
/// eligió a Lalo (o aún no hay jugador, o no hay base de datos) se ve a Lalo.
class PlayerMascot extends StatelessWidget {
  const PlayerMascot({super.key, this.mood = LaloMood.idle, this.size = 120});

  final LaloMood mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    try {
      ProviderScope.containerOf(context);
    } on Object {
      // Sin ProviderScope (p. ej. en una vista aislada): se ve a Lalo.
      return LaloMascot(mood: mood, size: size);
    }
    return _Watched(mood: mood, size: size);
  }
}

/// Escucha al jugador actual para mostrar su avatar apenas esté cargado.
class _Watched extends ConsumerWidget {
  const _Watched({required this.mood, required this.size});

  final LaloMood mood;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = ref.watch(currentPlayerProvider).value?.avatar;
    if (key == null || key == 'lalo') {
      return LaloMascot(mood: mood, size: size);
    }
    final reduce = MediaQuery.of(context).disableAnimations;
    final face = Text(
      avatarEmoji(key),
      key: ValueKey('player-mascot-$key-${mood.name}'),
      style: TextStyle(fontSize: size * 0.72, height: 1),
    );
    return Semantics(
      label: 'Tu compañero',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: reduce
              ? face
              : face
                    .animate(
                      key: ValueKey(mood),
                      onPlay: (c) => c.repeat(reverse: true),
                    )
                    .moveY(begin: 0, end: -size * 0.06, duration: 900.ms),
        ),
      ),
    );
  }
}

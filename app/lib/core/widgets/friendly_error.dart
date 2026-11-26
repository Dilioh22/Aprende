import 'package:flutter/material.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/mascot/lalo_mood.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

/// Pantalla amable cuando algo falla al cargar: Lalo, un mensaje corto y
/// botones grandes. Nunca muestra la excepción (un niño no puede usarla).
class FriendlyError extends StatelessWidget {
  const FriendlyError({required this.onRetry, this.onBack, super.key});

  final VoidCallback onRetry;

  /// Si es null no se muestra "Volver al mapa" (p. ej. en el propio mapa).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(Tokens.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LaloMascot(mood: LaloMood.sad, size: 130),
          const SizedBox(height: Tokens.s16),
          const Text(
            'Algo no salió bien',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: Tokens.fontHeading,
              fontWeight: FontWeight.bold,
              color: Tokens.ink,
            ),
          ),
          const SizedBox(height: Tokens.s24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Tokens.s16,
            runSpacing: Tokens.s16,
            children: [
              OptionButton(
                label: 'Intentar otra vez',
                fontSize: Tokens.fontTitle,
                color: Tokens.success,
                onTap: onRetry,
              ),
              if (onBack != null)
                OptionButton(
                  label: 'Volver al mapa',
                  fontSize: Tokens.fontTitle,
                  color: Tokens.optionColors[1],
                  onTap: onBack,
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

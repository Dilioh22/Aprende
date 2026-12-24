import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';

/// Un cuento o una canción de la lista.
class ExtraItem {
  const ExtraItem({
    required this.title,
    required this.picture,
    required this.route,
    required this.unlocked,
    required this.lockedHint,
  });

  final String title;
  final Widget picture;
  final String route;
  final bool unlocked;

  /// Qué falta para abrirlo ("Completa el nivel T").
  final String lockedHint;
}

/// Lista de cuentos o canciones; los que aún no tocan salen con candado.
class ExtrasList extends ConsumerWidget {
  const ExtrasList({required this.title, required this.items, super.key});

  final String title;
  final List<ExtraItem> items;

  void _locked(BuildContext context, WidgetRef ref, ExtraItem item) {
    unawaited(ref.read(speechServiceProvider).speak(kLockedLevel));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            item.lockedHint,
            style: const TextStyle(fontSize: Tokens.fontBody),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(Tokens.s16),
        children: [
          ExtrasHeader(title: title),
          for (final item in items)
            _Card(
              item: item,
              onTap: item.unlocked
                  ? () => unawaited(context.push(item.route))
                  : () => _locked(context, ref, item),
            ),
        ],
      ),
    ),
  );
}

/// Botón de volver y título de las pantallas de cuentos y canciones.
class ExtrasHeader extends StatelessWidget {
  const ExtrasHeader({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      AppCircleButton(
        icon: Icons.arrow_back_rounded,
        label: 'Volver',
        color: Tokens.blueAction,
        onTap: () => context.canPop() ? context.pop() : context.go('/'),
      ),
      const SizedBox(width: Tokens.s12),
      Expanded(
        child: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: Tokens.fontTitle,
            fontWeight: FontWeight.bold,
            color: Tokens.ink,
          ),
        ),
      ),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.item, required this.onTap});

  final ExtraItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final open = item.unlocked;
    return Semantics(
      button: true,
      label: open ? item.title : '${item.title}. ${item.lockedHint}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: AppCard(
          margin: const EdgeInsets.only(top: Tokens.s16),
          padding: const EdgeInsets.all(Tokens.s12),
          child: Row(
            children: [
              Opacity(opacity: open ? 1 : 0.35, child: item.picture),
              const SizedBox(width: Tokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: Tokens.fontBody,
                        fontWeight: FontWeight.bold,
                        color: Tokens.ink,
                      ),
                    ),
                    if (!open)
                      Text(
                        item.lockedHint,
                        style: const TextStyle(
                          fontSize: Tokens.fontSmall,
                          color: Tokens.ink,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Tokens.s8),
              Icon(
                open ? Icons.play_circle_fill_rounded : Icons.lock_rounded,
                size: 40,
                color: open ? Tokens.success : Tokens.lockedGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

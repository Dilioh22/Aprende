import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/avatars.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/player_repository.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Elegir quién juega o crear un jugador nuevo (alias + avatar).
class PlayersScreen extends ConsumerStatefulWidget {
  const PlayersScreen({super.key});

  @override
  ConsumerState<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends ConsumerState<PlayersScreen> {
  final _name = TextEditingController();
  bool _creating = false;
  String _avatar = avatars.keys.first;
  String? _error;

  /// Ya se dijo "¿Cómo te llamas?" en esta apertura del formulario.
  bool _askedName = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _select(int id) {
    ref.read(activePlayerIdProvider.notifier).select(id);
    context.go('/inicio');
  }

  Future<void> _create() async {
    try {
      final id = await ref
          .read(playerRepositoryProvider)
          .create(name: _name.text, avatar: _avatar);
      if (!mounted) return;
      _select(id);
      // Un adulto puede elegir ya en qué enfocarse, o dejarlo para después.
      unawaited(context.push('/areas/$id'));
    } on InvalidPlayerName {
      if (mounted) {
        setState(() => _error = 'Escribe tu nombre (hasta 20 letras)');
      }
    } on TooManyPlayers {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final players = ref.watch(playersProvider);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Tokens.sky, Tokens.skyLight],
          ),
        ),
        child: SafeArea(
          child: players.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                FriendlyError(onRetry: () => ref.invalidate(playersProvider)),
            data: (list) {
              final form = _creating || list.isEmpty;
              if (form && !_askedName) {
                _askedName = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    unawaited(ref.read(speechServiceProvider).speak(kAskName));
                  }
                });
              }
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Tokens.s24),
                  child: Column(
                    children: [
                      const LaloMascot(size: 110),
                      const SizedBox(height: Tokens.s8),
                      Text(
                        form
                            ? (list.isEmpty
                                ? '¡Hola! ¿Cómo te llamas?'
                                : 'Nuevo jugador')
                            : '¿Quién juega?',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: Tokens.fontHeading,
                          fontWeight: FontWeight.bold,
                          color: Tokens.ink,
                        ),
                      ),
                      const SizedBox(height: Tokens.s16),
                      if (form)
                        _buildForm(canCancel: list.isNotEmpty)
                      else
                        _buildList(list),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<Player> list) => Column(
        children: [
          for (final p in list)
            Padding(
              padding: const EdgeInsets.only(bottom: Tokens.s16),
              child: Semantics(
                button: true,
                label: 'Jugar como ${p.name}',
                excludeSemantics: true,
                onTap: () => _select(p.id),
                child: GestureDetector(
                  onTap: () => _select(p.id),
                  child: AppCard(
 width: double.infinity,
 padding: const EdgeInsets.all(Tokens.s16),
 child: Row(
                      children: [
                        Text(
                          avatarEmoji(p.avatar),
                          style: const TextStyle(fontSize: Tokens.fontBig),
                        ),
                        const SizedBox(width: Tokens.s16),
                        Expanded(
                          child: Text(
                            p.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: Tokens.fontHeading,
                              fontWeight: FontWeight.bold,
                              color: Tokens.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (list.length < PlayerRepository.maxPlayers)
            OptionButton(
              label: '＋ Nuevo jugador',
              fontSize: Tokens.fontBody,
              onTap: () => setState(() {
                _creating = true;
                _error = null;
              }),
            ),
          // Si ya hay un jugador en uso, se puede volver sin elegir otro.
          if (ref.watch(currentPlayerProvider).value != null) ...[
            const SizedBox(height: Tokens.s16),
            OptionButton(
              label: 'Volver',
              fontSize: Tokens.fontBody,
              onTap: () => context.go('/inicio'),
            ),
          ],
          const SizedBox(height: Tokens.s16),
          TextButton.icon(
            onPressed: () => unawaited(context.push('/parents')),
            icon: const Icon(Icons.bar_chart_rounded, color: Tokens.ink),
            label: const Text(
              'Para padres',
              style: TextStyle(fontSize: Tokens.fontSmall, color: Tokens.ink),
            ),
          ),
        ],
      );

  Widget _buildForm({required bool canCancel}) => Column(
        children: [
          TextField(
            controller: _name,
            maxLength: 20,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: Tokens.fontHeading, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: 'Tu nombre',
              filled: true,
              fillColor: Tokens.white,
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Tokens.radiusM),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: Tokens.s16),
          const Text(
            'Elige tu amigo',
            style: TextStyle(fontSize: Tokens.fontBody, color: Tokens.ink),
          ),
          const SizedBox(height: Tokens.s8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Tokens.s16,
            runSpacing: Tokens.s16,
            children: [
              for (final e in avatars.entries)
                Semantics(
                  button: true,
                  selected: _avatar == e.key,
                  label: 'Avatar ${e.key}',
                  excludeSemantics: true,
                  onTap: () => setState(() => _avatar = e.key),
                  child: GestureDetector(
                    onTap: () => setState(() => _avatar = e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 76,
                      height: 76,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Tokens.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _avatar == e.key
                              ? Tokens.success
                              : Colors.transparent,
                          width: 6,
                        ),
                        boxShadow: const [
                          Tokens.shadowM,
                        ],
                      ),
                      child: Text(e.value, style: const TextStyle(fontSize: Tokens.fontBig)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Tokens.s24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Tokens.s16,
            runSpacing: Tokens.s16,
            children: [
              if (canCancel)
                OptionButton(
                  label: 'Atrás',
                  fontSize: Tokens.fontBody,
                  onTap: () => setState(() {
                    _creating = false;
                    _askedName = false;
                  }),
                ),
              OptionButton(
                label: '¡Listo!',
                fontSize: Tokens.fontTitle,
                state: OptionState.right,
                onTap: _create,
              ),
            ],
          ),
        ],
      );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/avatars.dart';
import 'package:silabilandia/core/mascot/lalo_mascot.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/player_repository.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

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

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _select(int id) {
    ref.read(activePlayerIdProvider.notifier).select(id);
    context.go('/');
  }

  Future<void> _create() async {
    try {
      final id = await ref
          .read(playerRepositoryProvider)
          .create(name: _name.text, avatar: _avatar);
      if (mounted) _select(id);
    } on InvalidPlayerName {
      if (mounted) {
        setState(() => _error = 'Escribe tu nombre (hasta 20 letras)');
      }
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
                          fontSize: 30,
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
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(Tokens.s16),
                    decoration: BoxDecoration(
                      color: Tokens.white,
                      borderRadius: BorderRadius.circular(Tokens.radiusL),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, offset: Offset(0, 5)),
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(
                          avatarEmoji(p.avatar),
                          style: const TextStyle(fontSize: 44),
                        ),
                        const SizedBox(width: Tokens.s16),
                        Expanded(
                          child: Text(
                            p.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 28,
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
          OptionButton(
            label: '＋ Nuevo jugador',
            fontSize: 22,
            onTap: () => setState(() {
              _creating = true;
              _error = null;
            }),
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
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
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
            style: TextStyle(fontSize: 20, color: Tokens.ink),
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
                          BoxShadow(
                            color: Colors.black26,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(e.value, style: const TextStyle(fontSize: 40)),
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
                  fontSize: 22,
                  onTap: () => setState(() => _creating = false),
                ),
              OptionButton(
                label: '¡Listo!',
                fontSize: 26,
                state: OptionState.right,
                onTap: _create,
              ),
            ],
          ),
        ],
      );
}

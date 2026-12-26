import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/avatars.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/db/app_database.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/domain/syllable_stats.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/parents/adult_gate.dart';
import 'package:silabilandia/features/parents/parents_providers.dart';
import 'package:silabilandia/features/trace_free/trace_screen.dart';

const _body = TextStyle(fontSize: Tokens.fontSmall, color: Tokens.ink);
const _title = TextStyle(
  fontSize: Tokens.fontBody,
  fontWeight: FontWeight.bold,
  color: Tokens.ink,
);

/// Resumen para padres: cómo va cada niño, su tipo de letra y borrar perfiles.
class ParentsScreen extends ConsumerStatefulWidget {
  const ParentsScreen({super.key});

  @override
  ConsumerState<ParentsScreen> createState() => _ParentsScreenState();
}

class _ParentsScreenState extends ConsumerState<ParentsScreen> {
  bool _open = false;

  /// Jugador elegido (null = el que está jugando, o el primero).
  int? _selected;

  void _back() => context.canPop() ? context.pop() : context.go('/players');

  Future<void> _delete(Player p) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Borrar el perfil de ${p.name}?'),
        content: const Text(
          'Se borran sus estrellas, sus niveles, sus obras y su resumen. '
          'No se puede deshacer.',
          style: _body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar', style: _body),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Borrar perfil',
              style: _body.copyWith(color: Tokens.danger),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final repo = ref.read(playerRepositoryProvider);
    await repo.delete(p.id);
    if (await repo.savedActivePlayerId() == p.id) {
      await repo.saveActivePlayerId(null);
    }
    if (!mounted) return;
    if (ref.read(activePlayerIdProvider) == p.id) {
      ref.read(activePlayerIdProvider.notifier).select(null);
    }
    ref.invalidate(currentPlayerProvider);
    setState(() => _selected = null);
  }

  Widget _content() {
    final players = ref.watch(playersProvider);
    final book = ref.watch(bookProvider(currentBookId));
    final current = ref.watch(currentPlayerProvider);
    if (players.hasError || book.hasError) {
      return FriendlyError(
        onRetry: () => ref
          ..invalidate(playersProvider)
          ..invalidate(bookProvider(currentBookId)),
      );
    }
    final list = players.value;
    final b = book.value;
    if (list == null || b == null || current.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (list.isEmpty) {
      return const Text(
        'Todavía no hay perfiles.',
        textAlign: TextAlign.center,
        style: _body,
      );
    }
    final wanted = _selected ?? current.value?.id;
    final player = list.firstWhere(
      (p) => p.id == wanted,
      orElse: () => list.first,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.length > 1) ...[
          Wrap(
            spacing: Tokens.s8,
            runSpacing: Tokens.s8,
            children: [
              for (final p in list)
                ChoiceChip(
                  label: Text('${avatarEmoji(p.avatar)} ${p.name}'),
                  labelStyle: _body,
                  selected: p.id == player.id,
                  onSelected: (_) => setState(() => _selected = p.id),
                ),
            ],
          ),
          const SizedBox(height: Tokens.s16),
        ],
        _Summary(key: ValueKey(player.id), player: player, book: b),
        const SizedBox(height: Tokens.s16),
        TextButton.icon(
          onPressed: () => unawaited(_delete(player)),
          icon: const Icon(Icons.delete_outline, color: Tokens.danger),
          label: Text(
            'Borrar el perfil de ${player.name}',
            style: _body.copyWith(color: Tokens.danger),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Tokens.s16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppCircleButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Volver',
                      onTap: _back,
                    ),
                    const SizedBox(width: Tokens.s16),
                    const Expanded(
                      child: Text(
                        'Para padres',
                        style: TextStyle(
                          fontSize: Tokens.fontHeading,
                          fontWeight: FontWeight.bold,
                          color: Tokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Tokens.s16),
                if (_open)
                  _content()
                else
                  AdultGate(onPass: () => setState(() => _open = true)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.player, required this.book, super.key});

  final Player player;
  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final levels = ref.watch(playerLevelsProvider(player.id));
    final stats = ref.watch(playerSyllablesProvider(player.id));
    final letters = ref.watch(playerLetterStyleProvider(player.id));
    if (levels.hasError || stats.hasError || letters.hasError) {
      return FriendlyError(
        onRetry: () => ref
          ..invalidate(playerLevelsProvider(player.id))
          ..invalidate(playerSyllablesProvider(player.id))
          ..invalidate(playerLetterStyleProvider(player.id)),
      );
    }
    final rows = levels.value;
    final s = stats.value;
    final style = letters.value;
    if (rows == null || s == null || style == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final stars = rows.values.fold<int>(0, (sum, r) => sum + r.stars);
    final groups = groupSyllables(book, s);
    final hard = groups[SyllableMastery.hard]!;
    final mastered = groups[SyllableMastery.mastered]!;
    final practicing = groups[SyllableMastery.practicing]!;
    final unseen = groups[SyllableMastery.unseen]!.length;
    final noData = hard.isEmpty && mastered.isEmpty && practicing.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          title: '${avatarEmoji(player.avatar)} ${player.name}',
          children: [
            Text(
              'Español: ${rows.length} de ${book.niveles.length} niveles\n'
              '$stars de ${book.niveles.length * 3} estrellas',
              style: _body,
            ),
          ],
        ),
        _OtherProgress(player: player),
        if (noData)
          _Section(
            title: 'Sílabas',
            children: [
              Text(
                'Todavía no hay datos. Aparecerán cuando ${player.name} '
                'juegue lecciones con esta versión.',
                style: _body,
              ),
            ],
          )
        else ...[
          _Section(
            title: 'Le cuestan (${hard.length})',
            children: [
              if (hard.isEmpty)
                const Text('Ninguna por ahora.', style: _body)
              else ...[
                _SyllableChips(
                  hard,
                  color: Tokens.learnWrongBg,
                  detail: (syllable) {
                    final r = s.recent(syllable);
                    return '${r.where((ok) => ok).length} de ${r.length}';
                  },
                ),
                const SizedBox(height: Tokens.s8),
                const Text(
                  'El número son los aciertos a la primera en sus últimas '
                  'respuestas. El juego las repasa en las próximas lecciones.',
                  style: _body,
                ),
              ],
            ],
          ),
          _Section(
            title: 'Domina (${mastered.length})',
            children: [
              if (mastered.isEmpty)
                const Text(
                  'Una sílaba pasa aquí con $kMasteredStreak aciertos '
                  'seguidos.',
                  style: _body,
                )
              else
                _SyllableChips(mastered, color: Tokens.learnDoneBg),
            ],
          ),
          if (practicing.isNotEmpty)
            _Section(
              title: 'En práctica (${practicing.length})',
              children: [_SyllableChips(practicing, color: Tokens.amberFill)],
            ),
          if (unseen > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: Tokens.s16),
              child: Text(
                'Sílabas que aún no ha practicado: $unseen.',
                style: _body,
              ),
            ),
        ],
        _Section(
          title: 'Tipo de letra',
          children: [
            RadioGroup<LetterStyle>(
              groupValue: style,
              onChanged: (v) {
                if (v == null) return;
                unawaited(
                  ref
                      .read(settingsRepositoryProvider)
                      .saveLetterStyle(player.id, v),
                );
              },
              child: Column(
                children: [
                  for (final l in LetterStyle.values)
                    RadioListTile<LetterStyle>(
                      value: l,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.label, style: _body),
                      secondary: ExcludeSemantics(
                        child: Text(
                          l.show('mamá'),
                          style: l.style(
                            const TextStyle(
                              fontSize: Tokens.fontHeading,
                              fontWeight: FontWeight.bold,
                              color: Tokens.pink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Matemáticas, Juegos, trazos, obras y las áreas elegidas.
class _OtherProgress extends ConsumerWidget {
  const _OtherProgress({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final math = ref.watch(playerMathProvider(player.id)).value ?? const {};
    final games = ref.watch(playerGamesProvider(player.id)).value ?? const {};
    final traced = ref.watch(playerTraceProvider(player.id)).value ?? const {};
    final works = ref.watch(playerWorksProvider(player.id)).value ?? const [];
    final areas = ref.watch(playerAreasProvider(player.id)).value ?? const [];

    String summary(int done, int total, int stars) =>
        '$done de $total niveles, $stars de ${total * 3} estrellas';
    int stars(Iterable<LevelProgressRow?> rows) =>
        rows.nonNulls.fold(0, (sum, r) => sum + r.stars);

    final mathRows = [for (final l in mathLevels) ?math[l.id]];
    final tables = [
      for (final n in kTables)
        if (math.containsKey(tableLevelId(n))) n,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          title: 'Matemáticas',
          children: [
            Text(
              [
                summary(mathRows.length, mathLevels.length, stars(mathRows)),
                if (tables.isNotEmpty)
                  'Tablas practicadas: ${tables.join(', ')}',
              ].join('\n'),
              style: _body,
            ),
          ],
        ),
        _Section(
          title: 'Juegos',
          children: [
            for (final g in Game.values)
              Padding(
                padding: const EdgeInsets.only(bottom: Tokens.s4),
                child: Text(
                  '${g.title}: ${() {
                    final all = gameLevelsOf(g);
                    final done = [for (final l in all) ?games[l.id]];
                    return summary(done.length, all.length, stars(done));
                  }()}',
                  style: _body,
                ),
              ),
            Text(
              'Letras trazadas: '
              '${kTraceLetters.where(traced.containsKey).length} de '
              '${kTraceLetters.length}\n'
              'Números trazados: '
              '${kTraceNumbers.where(traced.containsKey).length} de '
              '${kTraceNumbers.length}\n'
              'Obras guardadas: ${works.length}',
              style: _body,
            ),
          ],
        ),
        _Section(
          title: 'Áreas para empezar',
          children: [
            Text(
              areas.isEmpty
                  ? 'Ninguna elegida. El inicio muestra todo por igual.'
                  : areas.map((a) => a.title).join(', '),
              style: _body,
            ),
            const SizedBox(height: Tokens.s8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () =>
                    unawaited(context.push('/areas/${player.id}')),
                child: Text(
                  areas.isEmpty ? 'Elegir áreas' : 'Cambiar áreas',
                  style: const TextStyle(fontSize: Tokens.fontSmall),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    margin: const EdgeInsets.only(bottom: Tokens.s16),
    padding: const EdgeInsets.all(Tokens.s16),
    shadow: Tokens.shadowCard,
    // Las opciones de letra pintan su toque sobre este material.
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: _title)),
          const SizedBox(height: Tokens.s8),
          ...children,
        ],
      ),
    ),
  );
}

class _SyllableChips extends StatelessWidget {
  const _SyllableChips(this.syllables, {required this.color, this.detail});

  final List<String> syllables;
  final Color color;

  /// Dato que acompaña a cada sílaba.
  final String Function(String syllable)? detail;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Tokens.s8,
    runSpacing: Tokens.s8,
    children: [
      for (final s in syllables)
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Tokens.s12,
            vertical: Tokens.s6,
          ),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(Tokens.radiusS),
          ),
          child: Text.rich(
            TextSpan(
              text: s,
              style: _title,
              children: [
                if (detail != null)
                  TextSpan(text: '  ${detail!(s)}', style: _body),
              ],
            ),
          ),
        ),
    ],
  );
}

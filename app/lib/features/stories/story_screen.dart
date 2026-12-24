import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/figura/figura_estado.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/speech/track_player.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/extras_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/story.dart';
import 'package:silabilandia/features/extras/character.dart';
import 'package:silabilandia/features/extras/extras_list.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/lesson/word_image.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/stories/story_narrator.dart';

/// Lee un cuento página a página, iluminando cada palabra al sonar.
class StoryScreen extends ConsumerWidget {
  const StoryScreen({required this.storyId, super.key});

  final String storyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(bookProvider(currentBookId));
    final stories = ref.watch(storiesProvider(currentBookId));
    final story = stories.value?.where((s) => s.id == storyId).firstOrNull;
    final missing = stories.hasValue && story == null;
    if (book.hasError || stories.hasError || missing) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref
            ..invalidate(bookProvider(currentBookId))
            ..invalidate(storiesProvider(currentBookId)),
        ),
      );
    }
    if (book.value == null || story == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _Reader(book: book.value!, story: story);
  }
}

class _Reader extends ConsumerStatefulWidget {
  const _Reader({required this.book, required this.story});

  final Book book;
  final Story story;

  @override
  ConsumerState<_Reader> createState() => _ReaderState();
}

class _ReaderState extends ConsumerState<_Reader> {
  late final TrackPlayer _player = ref.read(trackPlayerFactoryProvider)();
  late final StoryNarrator _narrator = ref.read(storyNarratorFactoryProvider)(
    _player,
  );
  late final AppLifecycleListener _lifecycle;

  int _page = 0;
  int? _word;
  bool _reading = false;

  StoryPage get _current => widget.story.paginas[_page];
  bool get _isLast => _page == widget.story.paginas.length - 1;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () => unawaited(_silence()));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_read());
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_narrator.stop().whenComplete(_player.dispose));
    super.dispose();
  }

  Future<void> _read() async {
    setState(() => _reading = true);
    final finished = await _narrator.read(_current.palabras, (i) {
      if (mounted) setState(() => _word = i);
    });
    if (finished && mounted) setState(() => _reading = false);
  }

  Future<void> _silence() async {
    if (mounted) {
      setState(() {
        _reading = false;
        _word = null;
      });
    }
    await _narrator.stop();
  }

  /// Dice solo la palabra tocada.
  Future<void> _say(int i) async {
    setState(() => _reading = false);
    await _narrator.read([_current.palabras[i]], (w) {
      if (mounted) setState(() => _word = w == null ? null : i);
    });
  }

  void _goTo(int page) {
    setState(() {
      _page = page;
      _word = null;
    });
    unawaited(_read());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Tokens.s16),
          child: Column(
            children: [
              ExtrasHeader(title: widget.story.titulo),
              const SizedBox(height: Tokens.s12),
              Expanded(
                flex: 3,
                child: _Scene(
                  key: ValueKey('escena-$_page'),
                  book: widget.book,
                  page: _current,
                  celebrating: _isLast && !_reading,
                ),
              ),
              const SizedBox(height: Tokens.s12),
              Expanded(
                flex: 2,
                child: AppCard(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Tokens.s8),
                  child: Center(
                    child: SingleChildScrollView(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          for (final (i, w) in _current.palabras.indexed)
                            _Word(
                              text: w,
                              lit: i == _word,
                              onTap: () => unawaited(_say(i)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Tokens.s12),
              Text(
                _isLast && !_reading
                    ? '¡Fin!'
                    : '${_page + 1} de ${widget.story.paginas.length}',
                style: const TextStyle(
                  fontSize: Tokens.fontSmall,
                  fontWeight: FontWeight.bold,
                  color: Tokens.ink,
                ),
              ),
              const SizedBox(height: Tokens.s8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _Slot(
                    visible: _page > 0,
                    child: AppCircleButton(
                      icon: Icons.chevron_left_rounded,
                      label: 'Página anterior',
                      color: Tokens.blueAction,
                      onTap: () => _goTo(_page - 1),
                    ),
                  ),
                  AppCircleButton(
                    icon: _reading
                        ? Icons.stop_rounded
                        : Icons.volume_up_rounded,
                    label: _reading ? 'Parar' : 'Escuchar',
                    size: 76,
                    onTap: () => unawaited(_reading ? _silence() : _read()),
                  ),
                  if (_isLast)
                    AppCircleButton(
                      icon: Icons.replay_rounded,
                      label: 'Leer otra vez',
                      color: Tokens.success,
                      onTap: () => _goTo(0),
                    )
                  else
                    AppCircleButton(
                      icon: Icons.chevron_right_rounded,
                      label: 'Página siguiente',
                      color: Tokens.blueAction,
                      onTap: () => _goTo(_page + 1),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reserva el sitio de un botón aunque no se vea, para que los demás no se
/// muevan.
class _Slot extends StatelessWidget {
  const _Slot({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      visible ? child : const SizedBox.square(dimension: Tokens.minTouch);
}

/// Cielo y pradera con los dibujos arriba y los personajes abajo.
class _Scene extends StatelessWidget {
  const _Scene({
    required this.book,
    required this.page,
    required this.celebrating,
    super.key,
  });

  final Book book;
  final StoryPage page;
  final bool celebrating;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(Tokens.s12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Tokens.radiusL),
      border: Border.all(color: Tokens.white, width: 5),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Tokens.lookSkyTop,
          Tokens.lookSkyBottom,
          Tokens.meadowLight,
          Tokens.grass,
        ],
        stops: [0, 0.6, 0.6, 1],
      ),
    ),
    child: LayoutBuilder(
      builder: (context, c) {
        final rows =
            (page.dibujos.isEmpty ? 0 : 1) + (page.figuras.isEmpty ? 0 : 1);
        // Lado de cada dibujo: lo que quepa en su fila, a lo alto y a lo ancho.
        // Con dos filas se deja aire: el personaje 3D se pinta algo más alto
        // que su lado (Figura3d.escala).
        final air = rows > 1 ? 0.88 : 1.0;
        double side(int count, double max) => [
          max,
          (c.maxHeight - Tokens.s8) / rows * air,
          (c.maxWidth - Tokens.s12 * (count - 1)) / count,
        ].reduce(min);
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (page.dibujos.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final d in page.dibujos)
                    WordImage(
                      book: book,
                      word: d,
                      size: side(page.dibujos.length, 200),
                    ),
                ],
              ),
            if (page.figuras.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final f in page.figuras)
                    Character(
                      book: book,
                      levelId: f,
                      size: side(page.figuras.length, 220),
                      estado: celebrating
                          ? FiguraEstado.fiesta
                          : FiguraEstado.reposo,
                    ),
                ],
              ),
          ],
        );
      },
    ),
  );
}

/// Palabra del cuento: se ilumina al sonar y se puede tocar para oírla sola.
class _Word extends StatelessWidget {
  const _Word({required this.text, required this.lit, required this.onTap});

  final String text;
  final bool lit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: text,
    selected: lit,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.s8,
          vertical: Tokens.s4,
        ),
        decoration: BoxDecoration(
          color: lit ? Tokens.accent : Tokens.white,
          borderRadius: BorderRadius.circular(Tokens.radiusS),
        ),
        child: Letras3d(
          jugada: lit,
          child: LetterText(
            text,
            style: const TextStyle(
              fontSize: Tokens.fontDisplay,
              fontWeight: FontWeight.bold,
              color: Tokens.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

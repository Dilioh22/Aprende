import 'dart:async';

import 'package:flutter/foundation.dart' show clampDouble;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/speech/track_player.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/core/widgets/friendly_error.dart';
import 'package:silabilandia/data/extras_repository.dart';
import 'package:silabilandia/domain/book.dart';
import 'package:silabilandia/domain/song.dart';
import 'package:silabilandia/features/extras/character.dart';
import 'package:silabilandia/features/extras/extras_list.dart';
import 'package:silabilandia/features/home/providers.dart';
import 'package:silabilandia/features/map/map_providers.dart';

/// Canción de un mundo: el personaje de cada verso baila y la letra se
/// ilumina sílaba a sílaba.
class SongScreen extends ConsumerWidget {
  const SongScreen({required this.songId, super.key});

  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(bookProvider(currentBookId));
    final songs = ref.watch(songsProvider(currentBookId));
    final song = songs.value?.where((s) => s.id == songId).firstOrNull;
    final missing = songs.hasValue && song == null;
    if (book.hasError || songs.hasError || missing) {
      return Scaffold(
        body: FriendlyError(
          onRetry: () => ref
            ..invalidate(bookProvider(currentBookId))
            ..invalidate(songsProvider(currentBookId)),
        ),
      );
    }
    if (book.value == null || song == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _Stage(book: book.value!, song: song);
  }
}

enum _Playback { playing, paused, stopped }

class _Stage extends ConsumerStatefulWidget {
  const _Stage({required this.book, required this.song});

  final Book book;
  final Song song;

  @override
  ConsumerState<_Stage> createState() => _StageState();
}

class _StageState extends ConsumerState<_Stage> {
  late final TrackPlayer _player = ref.read(trackPlayerFactoryProvider)();
  late final AppLifecycleListener _lifecycle;
  late final List<StreamSubscription<void>> _subs;

  final ValueNotifier<Duration> _time = ValueNotifier(Duration.zero);
  _Playback _state = _Playback.stopped;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () => unawaited(_pause()));
    _subs = [
      _player.position.listen((t) {
        if (_state == _Playback.playing) _time.value = t;
      }),
      _player.completed.listen((_) {
        _time.value = Duration.zero;
        setState(() => _state = _Playback.stopped);
      }),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _time.dispose();
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _start() async {
    unawaited(ref.read(speechServiceProvider).stop());
    _time.value = Duration.zero;
    setState(() => _state = _Playback.playing);
    try {
      await _player.play(widget.song.audio);
    } on Object {
      if (mounted) setState(() => _state = _Playback.stopped);
    }
  }

  Future<void> _pause() async {
    if (_state != _Playback.playing) return;
    setState(() => _state = _Playback.paused);
    await _player.pause();
  }

  Future<void> _resume() async {
    setState(() => _state = _Playback.playing);
    await _player.resume();
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final playing = _state == _Playback.playing;
    final colors = Tokens.worldGradients[(song.mundo - 1) % 3];
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Tokens.s16),
            child: Column(
              children: [
                ExtrasHeader(title: song.titulo),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: _time,
                    builder: (context, t, _) {
                      final i = song.versoEn(t);
                      final next = i + 1 < song.versos.length
                          ? song.versos[i + 1]
                          : null;
                      return Column(
                        children: [
                          Expanded(
                            flex: 3,
                            child: _Dancer(
                              book: widget.book,
                              levelId: song.versos[i].figura,
                              jump: playing ? song.saltoEn(t) : 0,
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: _Lyrics(
                              verse: song.versos[i],
                              next: next,
                              time: t,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: Tokens.s16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    AppCircleButton(
                      icon: Icons.replay_rounded,
                      label: 'Desde el principio',
                      color: Tokens.blueAction,
                      onTap: () => unawaited(_start()),
                    ),
                    AppCircleButton(
                      icon: playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      label: playing ? 'Pausar' : 'Cantar',
                      size: 76,
                      onTap: () => unawaited(
                        switch (_state) {
                          _Playback.playing => _pause(),
                          _Playback.paused => _resume(),
                          _Playback.stopped => _start(),
                        },
                      ),
                    ),
                    const SizedBox.square(dimension: Tokens.minTouch),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El personaje del verso, que salta con cada pulso de la música.
class _Dancer extends StatelessWidget {
  const _Dancer({
    required this.book,
    required this.levelId,
    required this.jump,
  });

  final Book book;
  final String levelId;

  /// Altura del salto, de 0 a 1.
  final double jump;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final size = clampDouble(c.biggest.shortestSide * 0.85, 60, 300);
        return Center(
          child: Transform.translate(
            offset: Offset(0, still ? 0 : -jump * size * 0.08),
            child: Character(
              key: ValueKey('baila-$levelId'),
              book: book,
              levelId: levelId,
              size: size,
            ),
          ),
        );
      },
    );
  }
}

/// El verso que suena, con la sílaba iluminada, y debajo el siguiente.
class _Lyrics extends StatelessWidget {
  const _Lyrics({required this.verse, required this.next, required this.time});

  final Verse verse;
  final Verse? next;
  final Duration time;

  static String _plain(Verse v) =>
      v.palabras.map((p) => p.map((s) => s.texto).join()).join(' ');

  @override
  Widget build(BuildContext context) => AppCard(
    width: double.infinity,
    padding: const EdgeInsets.all(Tokens.s12),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          // Otro verso empieza de cero: no arrastra letras del anterior.
          key: ObjectKey(verse),
          child: Semantics(
            label: _plain(verse),
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  for (final word in verse.palabras)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Tokens.s6,
                      ),
                      child: Row(
                        children: [
                          for (final s in word)
                            _Syllable(
                              text: s.texto,
                              lit: s.ini <= time && time < s.fin,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (next != null) ...[
          const SizedBox(height: Tokens.s12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: LetterText(
                _plain(next!),
                maxLines: 1,
                style: const TextStyle(
                  fontSize: Tokens.fontBody,
                  color: Tokens.ink,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _Syllable extends StatelessWidget {
  const _Syllable({required this.text, required this.lit});

  final String text;
  final bool lit;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: lit ? Tokens.accent : Tokens.white,
      borderRadius: BorderRadius.circular(Tokens.radiusS),
    ),
    child: Letras3d(
      jugada: lit,
      child: LetterText(
        text,
        style: const TextStyle(
          fontSize: Tokens.fontBig,
          fontWeight: FontWeight.bold,
          color: Tokens.ink,
        ),
      ),
    ),
  );
}

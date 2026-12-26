import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/game_generator.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/features/create/create_shell.dart';
import 'package:silabilandia/features/create/scene_art.dart';

/// Personajes y objetos para pegar, con lo que se dice al ponerlos.
final Map<String, String> kStickerWords = {
  for (final w in kLetterWords)
    if (w.figure case final f?) 'f:$f': w.word,
  for (final i in MathItem.values) i.name: i.singular,
};

/// Mi escena: un fondo y objetos 3D que se mueven, crecen y se quitan.
class SceneScreen extends ConsumerStatefulWidget {
  const SceneScreen({this.work, super.key});

  final SceneWork? work;

  @override
  ConsumerState<SceneScreen> createState() => _SceneScreenState();
}

class _SceneScreenState extends ConsumerState<SceneScreen>
    with SavesWork<SceneScreen> {
  static const _maxStickers = 12;

  late int _background = widget.work?.background ?? 0;
  late List<Sticker> _stickers = [...?widget.work?.stickers];

  /// Estados anteriores, para deshacer.
  final List<(int, List<Sticker>)> _past = [];
  int? _selected;
  double _startScale = 1;

  @override
  void initState() {
    super.initState();
    openedWork(widget.work);
  }

  @override
  Work makeWork(int id) =>
      SceneWork(id: id, background: _background, stickers: _stickers);

  void _change(VoidCallback change) => setState(() {
    _past.add((_background, [..._stickers]));
    change();
    dirty = true;
  });

  void _undo() => setState(() {
    final (background, stickers) = _past.removeLast();
    _background = background;
    _stickers = stickers;
    _selected = null;
    dirty = true;
  });

  void _add(String kind) {
    unawaited(ref.read(speechServiceProvider).speak(kStickerWords[kind]!));
    if (_stickers.length == _maxStickers) return;
    _change(() {
      // Cada uno cae en otro lugar, para que no se tapen.
      final n = _stickers.length;
      _stickers.add(Sticker(kind, .22 + .28 * (n % 3), .55 + .14 * (n % 2), 1));
      _selected = n;
    });
  }

  void _scale(double by) {
    final i = _selected!;
    _change(
      () => _stickers[i] = _stickers[i].copyWith(
        scale: _stickers[i].scale * by,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => CreateShell(
    onBack: () => unawaited(leaveWork()),
    onSave: dirty ? () => unawaited(saveWork()) : null,
    onUndo: _past.isEmpty ? null : _undo,
    onClear: _stickers.isEmpty
        ? null
        : () => _change(() {
            _stickers = [];
            _selected = null;
          }),
    canvas: LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selected = null),
        child: CustomPaint(
          painter: scenePainter(_background),
          child: SizedBox.expand(
            child: Stack(
              children: [
                for (final (i, s) in _stickers.indexed)
                  _placed(i, s, box.biggest),
                if (_selected != null)
                  Positioned(
                    right: Tokens.s8,
                    top: Tokens.s8,
                    child: _stickerTools(),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
    tools: Column(
      children: [
        ToolRow(
          children: [
            for (final (i, name) in kSceneNames.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Tokens.s4),
                child: Semantics(
                  button: true,
                  selected: _background == i,
                  label: 'Fondo: $name',
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: ValueKey('fondo-$i'),
                    onTap: () => _change(() => _background = i),
                    child: Container(
                      width: 78,
                      height: Tokens.minTouch,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Tokens.radiusS),
                      ),
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Tokens.radiusS),
                        border: Border.all(
                          color: _background == i
                              ? Tokens.success
                              : Tokens.white,
                          width: 4,
                        ),
                      ),
                      child: CustomPaint(painter: scenePainter(i)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(
          height: 84,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.s12),
            children: [
              for (final e in kStickerWords.entries)
                Semantics(
                  button: true,
                  label: 'Poner ${e.value}',
                  excludeSemantics: true,
                  onTap: () => _add(e.key),
                  child: GestureDetector(
                    key: ValueKey('poner-${e.key}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _add(e.key),
                    child: Padding(
                      padding: const EdgeInsets.all(Tokens.s4),
                      child: StickerPicture(Sticker(e.key, 0, 0, 1), size: 72),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _placed(int i, Sticker s, Size scene) {
    final side = stickerSize(scene, s);
    final word = kStickerWords[s.kind] ?? 'objeto';
    return Positioned(
      key: ValueKey('cosa-$i'),
      left: s.x * scene.width - side / 2,
      top: s.y * scene.height - side / 2,
      child: Semantics(
        button: true,
        selected: _selected == i,
        label: word,
        child: GestureDetector(
          onTap: () {
            setState(() => _selected = i);
            unawaited(ref.read(speechServiceProvider).speak(word));
          },
          onScaleStart: (_) {
            _startScale = s.scale;
            // Un solo paso para deshacer todo el arrastre.
            _change(() => _selected = i);
          },
          onScaleUpdate: (d) => setState(() {
            final now = _stickers[i];
            _stickers[i] = now.copyWith(
              x: now.x + d.focalPointDelta.dx / scene.width,
              y: now.y + d.focalPointDelta.dy / scene.height,
              scale: _startScale * d.scale,
            );
          }),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _selected == i ? Tokens.whiteVeil : null,
            ),
            child: StickerPicture(s, size: side),
          ),
        ),
      ),
    );
  }

  Widget _stickerTools() {
    Widget gap() => const SizedBox(height: Tokens.s8);
    return Column(
      children: [
        AppCircleButton(
          icon: Icons.add_rounded,
          label: 'Más grande',
          color: Tokens.success,
          onTap: () => _scale(1.25),
        ),
        gap(),
        AppCircleButton(
          icon: Icons.remove_rounded,
          label: 'Más pequeño',
          color: Tokens.blueAction,
          onTap: () => _scale(.8),
        ),
        gap(),
        AppCircleButton(
          icon: Icons.delete_rounded,
          label: 'Quitar',
          color: Tokens.optionColors[2],
          onTap: () => _change(() {
            _stickers.removeAt(_selected!);
            _selected = null;
          }),
        ),
      ],
    );
  }
}

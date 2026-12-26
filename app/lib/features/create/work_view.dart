import 'package:flutter/material.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/features/create/drawing.dart';
import 'package:silabilandia/features/create/paint_pictures.dart';
import 'package:silabilandia/features/create/scene_art.dart';

/// Una obra terminada (miniatura o pantalla completa).
class WorkView extends StatelessWidget {
  const WorkView(this.work, {super.key});

  final Work work;

  static String label(Work w) => switch (w) {
    SceneWork(:final background) =>
      'Escena: ${kSceneNames[background.clamp(0, kSceneNames.length - 1)]}',
    DrawingWork() => 'Dibujo libre',
    PaintWork(:final picture) =>
      'Colorear: '
          '${kPaintPictures[picture.clamp(0, kPaintPictures.length - 1)].name}',
  };

  @override
  Widget build(BuildContext context) => switch (work) {
    final SceneWork w => LayoutBuilder(
      builder: (_, box) => ClipRect(
        child: CustomPaint(
          painter: scenePainter(w.background),
          child: SizedBox.expand(
            child: Stack(
              children: [
                for (final s in w.stickers)
                  () {
                    final side = stickerSize(box.biggest, s);
                    return Positioned(
                      left: s.x * box.maxWidth - side / 2,
                      top: s.y * box.maxHeight - side / 2,
                      child: StickerPicture(s, size: side),
                    );
                  }(),
              ],
            ),
          ),
        ),
      ),
    ),
    final DrawingWork w => ColoredBox(
      color: Tokens.white,
      child: CustomPaint(
        painter: DrawingPainter(w.lines),
        child: const SizedBox.expand(),
      ),
    ),
    final PaintWork w => ColoredBox(
      color: Tokens.lookSkyBottom,
      child: Padding(
        padding: const EdgeInsets.all(Tokens.s8),
        child: CustomPaint(
          painter: PaintPicturePainter(
            kPaintPictures[w.picture.clamp(0, kPaintPictures.length - 1)],
            w.colors,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  };
}

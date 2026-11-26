import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:silabilandia/core/theme/tokens.dart';

/// Álbum de stickers del final del mapa: un dibujo por nivel completado.
class StickerAlbum extends StatelessWidget {
  const StickerAlbum({required this.imagePaths, super.key});

  final List<String> imagePaths;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: Tokens.s16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Tokens.white,
        borderRadius: BorderRadius.circular(Tokens.radiusL),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🎟️ Mis stickers (${imagePaths.length})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Tokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          if (imagePaths.isEmpty)
            const Text(
              'Completa niveles para llenar tu álbum',
              style: TextStyle(fontSize: 14, color: Tokens.ink),
            )
          else
            Wrap(
              children: [for (final p in imagePaths) _Sticker(path: p)],
            ),
        ],
      ),
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    Widget fallback(BuildContext _, Object _, StackTrace? _) =>
        const Center(child: Text('⭐', style: TextStyle(fontSize: 26)));
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Container(
        key: const ValueKey('sticker'),
        width: 56,
        height: 56,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8DC),
          borderRadius: BorderRadius.circular(14),
        ),
        child: path.endsWith('.svg')
            ? SvgPicture.asset(path, fit: BoxFit.cover, errorBuilder: fallback)
            : Image.asset(path, fit: BoxFit.cover, errorBuilder: fallback),
      ),
    );
  }
}

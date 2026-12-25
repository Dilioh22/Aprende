import 'package:flutter/material.dart';
import 'package:silabilandia/core/figura/objeto_3d.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/domain/math/math_item.dart';
import 'package:silabilandia/features/math/number_3d.dart';

/// Objetos sueltos que se tocan para contarlos. Los ya contados llevan su
/// número.
class ItemTray extends StatelessWidget {
  const ItemTray({
    required this.items,
    required this.onTap,
    this.counted = const [],
    super.key,
  });

  final List<MathItem> items;

  /// Posiciones contadas, en orden.
  final List<int> counted;
  final void Function(int index)? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Pocos se ven grandes; hasta veinte caben sin bajar de un dedo.
      final perRow = switch (items.length) {
        <= 6 => 3,
        <= 12 => 4,
        _ => 5,
      };
      const gap = Tokens.s4;
      final size = ((box.maxWidth - gap * perRow) / perRow).clamp(44.0, 104.0);
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: gap,
        runSpacing: Tokens.s6,
        children: [
          for (final (i, item) in items.indexed) _tile(i, item, size),
        ],
      );
    },
  );

  Widget _tile(int i, MathItem item, double size) {
    final place = counted.indexOf(i);
    final done = place >= 0;
    final tap = onTap == null ? null : () => onTap!(i);
    return Semantics(
      key: ValueKey('item-$i'),
      button: tap != null,
      label: done ? '${item.singular}, ${place + 1}' : item.singular,
      excludeSemantics: true,
      onTap: tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Objeto3d(
              item: item,
              size: size,
              jugada: done,
              delay: Duration(milliseconds: 60 * i),
            ),
            if (done)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 30),
                  padding: const EdgeInsets.symmetric(horizontal: Tokens.s4),
                  alignment: Alignment.center,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Tokens.white,
                    borderRadius: BorderRadius.circular(Tokens.radiusM),
                    border: Border.all(color: Tokens.success, width: 3),
                  ),
                  child: Number3d(
                    '${place + 1}',
                    size: Tokens.fontSmall,
                    color: Tokens.learnDoneInk,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

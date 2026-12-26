import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/data/works_repository.dart';
import 'package:silabilandia/domain/create/work.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/features/map/map_providers.dart';

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text, style: const TextStyle(fontSize: Tokens.fontBody)),
      ),
    );
}

/// Guardar una obra: la primera vez la crea y luego la actualiza.
mixin SavesWork<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  int? _savedId;
  bool _saving = false;

  /// Hay cambios sin guardar.
  bool dirty = false;

  /// La obra que se abrió para seguir, si la hay.
  void openedWork(Work? work) => _savedId = work?.id;

  Work makeWork(int id);

  Future<void> saveWork() async {
    if (_saving || !dirty) return;
    _saving = true;
    try {
      final player = await ref.read(currentPlayerProvider.future);
      if (player == null) return;
      final repo = ref.read(worksRepositoryProvider);
      if (_savedId case final id?) {
        await repo.update(player.id, makeWork(id));
      } else {
        _savedId = (await repo.add(player.id, makeWork)).id;
      }
      if (!mounted) return;
      setState(() => dirty = false);
      unawaited(ref.read(speechServiceProvider).speak(kSaved));
      _snack(context, '¡$kSaved!');
    } on TooManyWorks {
      if (mounted) {
        _snack(
          context,
          'Ya tienes ${WorksRepository.maxWorks} obras. '
          'Borra una en "$kWorks" para guardar otra.',
        );
      }
    } finally {
      _saving = false;
    }
  }

  /// Al salir con cambios se pregunta: nada se pierde sin querer.
  Future<void> leaveWork() async {
    if (dirty) {
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Guardar tu obra?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'No guardar',
                style: TextStyle(
                  fontSize: Tokens.fontSmall,
                  color: Tokens.danger,
                ),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'Guardar',
                style: TextStyle(fontSize: Tokens.fontSmall),
              ),
            ),
          ],
        ),
      );
      if (save == null || !mounted) return;
      if (save) {
        await saveWork();
        // Sin espacio no se guardó: se queda para poder borrar otra obra.
        if (!mounted || dirty) return;
      }
    }
    if (mounted) context.canPop() ? context.pop() : context.go('/crear');
  }
}

/// Marco de los tres talleres: barra con volver, deshacer, limpiar y guardar.
class CreateShell extends StatelessWidget {
  const CreateShell({
    required this.onBack,
    required this.onSave,
    required this.canvas,
    required this.tools,
    this.onUndo,
    this.onClear,
    super.key,
  });

  final VoidCallback onBack;

  /// Null cuando no hay nada nuevo que guardar.
  final VoidCallback? onSave;
  final VoidCallback? onUndo;
  final VoidCallback? onClear;
  final Widget canvas;
  final Widget tools;

  Widget _button(
    IconData icon,
    String label,
    Color color,
    VoidCallback? onTap,
  ) => Opacity(
    opacity: onTap == null ? .4 : 1,
    child: AppCircleButton(
      icon: icon,
      label: label,
      color: color,
      onTap: onTap ?? () {},
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) onBack();
    },
    child: Scaffold(
      backgroundColor: Tokens.sky,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Tokens.s12,
                Tokens.s8,
                Tokens.s12,
                Tokens.s8,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _button(
                    Icons.arrow_back_rounded,
                    'Volver',
                    Tokens.accent,
                    onBack,
                  ),
                  _button(
                    Icons.undo_rounded,
                    'Deshacer',
                    Tokens.blueAction,
                    onUndo,
                  ),
                  _button(
                    Icons.cleaning_services_rounded,
                    'Borrar todo',
                    Tokens.optionColors[2],
                    onClear,
                  ),
                  _button(
                    Icons.save_rounded,
                    'Guardar',
                    Tokens.success,
                    onSave,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: Tokens.s12),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Tokens.white,
                  borderRadius: BorderRadius.circular(Tokens.radiusL),
                  boxShadow: const [Tokens.shadowXL],
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Tokens.radiusL),
                  border: Border.all(color: Tokens.white, width: 5),
                ),
                child: canvas,
              ),
            ),
            const SizedBox(height: Tokens.s12),
            tools,
            const SizedBox(height: Tokens.s8),
          ],
        ),
      ),
    ),
  );
}

/// Fila de herramientas que se desliza si no cabe.
class ToolRow extends StatelessWidget {
  const ToolRow({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Tokens.minTouch + 8,
    child: Center(
      child: ListView(
        shrinkWrap: true,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Tokens.s12),
        children: [for (final c in children) Center(child: c)],
      ),
    ),
  );
}

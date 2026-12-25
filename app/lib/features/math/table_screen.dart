import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';
import 'package:silabilandia/domain/math/math_levels.dart';
import 'package:silabilandia/domain/math/math_speech.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/math/number_3d.dart';
import 'package:silabilandia/features/math/tables_screen.dart';

/// Una tabla para aprenderla: se oye entera, o cada cuenta al tocarla, y
/// después se practica.
class TableScreen extends ConsumerStatefulWidget {
  const TableScreen({required this.table, super.key});

  final int table;

  /// Lo que tarda en decirse una cuenta, con una pausa para repetirla.
  static const factTime = Duration(milliseconds: 3400);

  @override
  ConsumerState<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends ConsumerState<TableScreen> {
  late final SpeechService _speech = ref.read(speechServiceProvider);
  final _keys = [for (final _ in kTables) GlobalKey()];

  /// Cuenta que suena ahora (posición), o null.
  int? _playing;
  Timer? _timer;
  bool _all = false;

  @override
  void initState() {
    super.initState();
    unawaited(_speech.speak(sayTable(widget.table)));
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_speech.stop());
    super.dispose();
  }

  void _say(int i) {
    _timer?.cancel();
    setState(() => _playing = i);
    unawaited(_speech.speak(sayFact(widget.table, kTables[i])));
    final row = _keys[i].currentContext;
    if (row != null && _all) {
      unawaited(
        Scrollable.ensureVisible(
          row,
          alignment: .5,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 300),
        ),
      );
    }
    _timer = Timer(TableScreen.factTime, () {
      if (!mounted) return;
      if (_all && i + 1 < kTables.length) {
        _say(i + 1);
      } else {
        setState(() {
          _playing = null;
          _all = false;
        });
      }
    });
  }

  void _toggleAll() {
    if (_all) {
      _timer?.cancel();
      unawaited(_speech.stop());
      setState(() {
        _all = false;
        _playing = null;
      });
      return;
    }
    _all = true;
    _say(0);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Tokens.sky,
    body: SafeArea(
      child: Column(
        children: [
          TablesBar(
            title: 'Tabla del ${widget.table}',
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/tablas'),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.s16,
                vertical: Tokens.s8,
              ),
              child: Column(
                children: [
                  for (final (i, b) in kTables.indexed) _fact(i, b),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Tokens.s12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: Tokens.s12,
              runSpacing: Tokens.s12,
              children: [
                OptionButton(
                  label: _all ? 'Parar' : 'Escuchar',
                  fontSize: Tokens.fontTitle,
                  color: Tokens.blueAction,
                  onTap: _toggleAll,
                ),
                OptionButton(
                  label: 'Practicar',
                  fontSize: Tokens.fontTitle,
                  color: Tokens.optionColors[3],
                  onTap: () => context.pushReplacement(
                    '/mate/${tableLevelId(widget.table)}',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _fact(int i, int b) {
    final on = _playing == i;
    void tap() {
      _all = false;
      _say(i);
    }

    return Padding(
      key: _keys[i],
      padding: const EdgeInsets.only(bottom: Tokens.s8),
      child: Semantics(
        button: true,
        label: sayFact(widget.table, b),
        excludeSemantics: true,
        onTap: tap,
        child: GestureDetector(
          onTap: tap,
          child: AppTile(
            color: on ? Tokens.glowYellow : Tokens.white,
            borderColor: on ? Tokens.accent : Tokens.white,
            duration: const Duration(milliseconds: 200),
            shadow: Tokens.shadowS,
            padding: const EdgeInsets.symmetric(vertical: Tokens.s4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _cell('${widget.table}', Tokens.blueAction, on),
                  _cell('×', Tokens.optionColors[0], on, width: 44),
                  _cell('$b', Tokens.optionColors[4], on),
                  _cell('=', Tokens.optionColors[0], on, width: 44),
                  _cell(
                    '${widget.table * b}',
                    Tokens.learnDoneInk,
                    on,
                    width: 92,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Anchos fijos para que las columnas queden derechas.
  Widget _cell(String text, Color color, bool on, {double width = 62}) =>
      SizedBox(
        width: width,
        child: Center(
          child: Number3d(
            text,
            size: Tokens.fontBig,
            color: color,
            jugada: on,
          ),
        ),
      );
}

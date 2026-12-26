import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:silabilandia/core/speech/speech_service.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/data/providers.dart';
import 'package:silabilandia/domain/games/game_level.dart';
import 'package:silabilandia/domain/games/game_speech.dart';
import 'package:silabilandia/domain/games/letter_names.dart';
import 'package:silabilandia/domain/math/number_words.dart';
import 'package:silabilandia/domain/scoring.dart';
import 'package:silabilandia/features/games/game_widgets.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/trace_pad.dart';
import 'package:silabilandia/features/map/map_providers.dart';
import 'package:silabilandia/features/math/number_3d.dart';
import 'package:silabilandia/features/trace_free/landscape.dart';

/// Lo que se puede trazar, en orden: las letras y luego los números.
final List<String> kTraceLetters = [...kLetterNames.keys];
final List<String> kTraceNumbers = [for (var n = 0; n <= 9; n++) '$n'];

bool _isNumber(String s) => int.tryParse(s) != null;

/// Elegir una letra o un número. El check marca lo ya trazado.
class TraceMenuScreen extends ConsumerStatefulWidget {
  const TraceMenuScreen({this.numbers = false, super.key});

  final bool numbers;

  @override
  ConsumerState<TraceMenuScreen> createState() => _TraceMenuScreenState();
}

class _TraceMenuScreenState extends ConsumerState<TraceMenuScreen> {
  late bool _numbers = widget.numbers;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(speechServiceProvider).speak(kChooseTrace));
  }

  @override
  Widget build(BuildContext context) {
    final done = ref.watch(traceProgressProvider).value ?? const {};
    Widget tab(String label, {required bool numbers}) => Expanded(
      child: SlabButton(
        label: label,
        height: Tokens.minTouch,
        color: _numbers == numbers ? Tokens.gold : Tokens.white,
        onTap: () => setState(() => _numbers = numbers),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: Tokens.fontTitle,
              fontWeight: FontWeight.bold,
              color: Tokens.ink,
            ),
          ),
        ),
      ),
    );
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Tokens.s16,
              Tokens.s8,
              Tokens.s16,
              0,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    AppCircleButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Volver',
                      onTap: () => context.canPop()
                          ? context.pop()
                          : context.go('/juegos'),
                    ),
                    const SizedBox(width: Tokens.s12),
                    const Expanded(
                      child: Text(
                        kChooseTrace,
                        style: TextStyle(
                          fontSize: Tokens.fontTitle,
                          fontWeight: FontWeight.bold,
                          color: Tokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Tokens.s12),
                Row(
                  children: [
                    tab('Letras', numbers: false),
                    const SizedBox(width: Tokens.s12),
                    tab('Números', numbers: true),
                  ],
                ),
                Expanded(
                  child: GridView.extent(
                    padding: const EdgeInsets.symmetric(vertical: Tokens.s16),
                    maxCrossAxisExtent: 110,
                    mainAxisSpacing: Tokens.s12,
                    crossAxisSpacing: Tokens.s12,
                    children: [
                      for (final (i, s)
                          in (_numbers ? kTraceNumbers : kTraceLetters).indexed)
                        _tile(s, i, done: done.containsKey(s)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(String s, int i, {required bool done}) {
    final color = Tokens.optionColors[i % Tokens.optionColors.length];
    return LayoutBuilder(
      builder: (_, box) => SlabButton(
        key: ValueKey('trazar-$s'),
        label:
            '${_isNumber(s) ? 'número $s' : 'letra ${kLetterNames[s]}'}'
            '${done ? ', ya la trazaste' : ''}',
        width: box.maxWidth,
        height: box.maxHeight,
        color: color,
        onTap: () => unawaited(
          context.push('/trazar/${Uri.encodeComponent(s)}'),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.all(Tokens.s8),
              child: FittedBox(
                child: Number3d(
                  _isNumber(s) ? s : '${s.toUpperCase()}$s',
                  size: Tokens.fontHero,
                  color: Tokens.onColor(color),
                ),
              ),
            ),
            if (done)
              const Positioned(
                right: 0,
                bottom: 0,
                child: Icon(
                  Icons.star_rounded,
                  color: Tokens.gold,
                  size: 30,
                  shadows: [Tokens.textShadow],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Trazar una letra (mayúscula y minúscula) o un número con tinta de
/// arcoíris. Al terminar, el paisaje de la hoja toma color.
class TraceScreen extends ConsumerStatefulWidget {
  const TraceScreen({required this.symbol, super.key});

  final String symbol;

  @override
  ConsumerState<TraceScreen> createState() => _TraceScreenState();
}

class _TraceScreenState extends ConsumerState<TraceScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _color = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  final GlobalKey _sheet = GlobalKey();
  Timer? _name;
  int _attempt = 0;
  bool _done = false;

  bool get _number => _isNumber(widget.symbol);

  List<String> get _all => _number ? kTraceNumbers : kTraceLetters;

  /// El que sigue, o null en el último.
  String? get _next {
    final at = _all.indexOf(widget.symbol);
    return at + 1 < _all.length ? _all[at + 1] : null;
  }

  String get _said =>
      _number ? numberWord(int.parse(widget.symbol)) : sayLetter(widget.symbol);

  void _say(String text) =>
      unawaited(ref.read(speechServiceProvider).speak(text));

  @override
  void initState() {
    super.initState();
    _say(_said);
    _name = Timer(const Duration(milliseconds: 1900), () => _say(kTraceIt));
  }

  @override
  void dispose() {
    _name?.cancel();
    _color.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    _name?.cancel();
    _say(_said);
    setState(() => _done = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      _color.value = 1;
    } else {
      unawaited(_color.forward());
    }
    if (_sheet.currentContext case final sheet?) burstConfetti(sheet);
    final player = await ref.read(currentPlayerProvider.future);
    if (player == null || !mounted) return;
    await ref
        .read(progressRepositoryProvider)
        .recordLevelResult(
          playerId: player.id,
          bookId: traceBookId,
          levelId: widget.symbol,
          result: (ScoreCalculator()..answer(correctOnFirstTry: true)).result(),
        );
  }

  void _again() {
    _color.value = 0;
    setState(() {
      _attempt++;
      _done = false;
    });
    _say(kTraceIt);
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go('/trazar${_number ? '?numeros=1' : ''}');

  @override
  Widget build(BuildContext context) {
    final s = widget.symbol;
    final next = _next;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Tokens.sky,
              Tokens.skyLight,
              Tokens.grassLight,
              Tokens.grass,
            ],
            stops: [0, .7, .7, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Tokens.s16,
                  Tokens.s8,
                  Tokens.s16,
                  0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppCircleButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Volver',
                      onTap: _back,
                    ),
                    AppCircleButton(
                      icon: Icons.volume_up_rounded,
                      label: 'Escuchar otra vez',
                      color: Tokens.blueAction,
                      onTap: () => _say(_said),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      Tokens.s16,
                      0,
                      Tokens.s16,
                      Tokens.s16,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: CustomPaint(
                        key: _sheet,
                        painter: const HangingSheetPainter(),
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: HangingSheetPainter.hook + 22,
                            bottom: Tokens.s16,
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Tokens.s16,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    Tokens.radiusS,
                                  ),
                                  child: SizedBox(
                                    height: 96,
                                    width: double.infinity,
                                    child: CustomPaint(
                                      painter: LandscapePainter(_color),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: Tokens.s12),
                              TracePad(
                                key: ValueKey(_attempt),
                                phrase: _number ? s : '${s.toUpperCase()} $s',
                                rainbow: true,
                                showButtons: !_done,
                                onDone: () => unawaited(_finish()),
                                onRetry: () => _say(kTryAgain),
                              ),
                              if (_done)
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: Tokens.s16,
                                  runSpacing: Tokens.s12,
                                  children: [
                                    AppCircleButton(
                                      icon: Icons.replay_rounded,
                                      label: 'Otra vez',
                                      color: Tokens.blueAction,
                                      onTap: _again,
                                    ),
                                    OptionButton(
                                      label: next == null
                                          ? '¡Listo!'
                                          : 'Siguiente ▶',
                                      semanticLabel: next == null
                                          ? 'Listo'
                                          : 'Siguiente',
                                      fontSize: Tokens.fontTitle,
                                      color: Tokens.optionColors[3],
                                      onTap: next == null
                                          ? _back
                                          : () => context.pushReplacement(
                                              '/trazar/'
                                              '${Uri.encodeComponent(next)}',
                                            ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

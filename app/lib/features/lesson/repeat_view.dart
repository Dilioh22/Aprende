import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/letras/letras_3d.dart';
import 'package:silabilandia/core/letters/letter_style.dart';
import 'package:silabilandia/core/speech/voice_recorder.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_circle_button.dart';
import 'package:silabilandia/core/widgets/app_tile.dart';
import 'package:silabilandia/domain/activity.dart';
import 'package:silabilandia/features/lesson/activity_context.dart';
import 'package:silabilandia/features/lesson/confetti.dart';
import 'package:silabilandia/features/lesson/option_button.dart';
import 'package:silabilandia/features/lesson/phrases.dart';
import 'package:silabilandia/features/lesson/solvable.dart';

/// Lo más que dura una grabación: sobra para una sílaba.
const kMaxRecording = Duration(seconds: 4);

/// Un segundo toque antes de esto es un doble toque, no "ya terminé".
const kMinRecording = Duration(milliseconds: 600);

enum _Mic { idle, opening, recording, closing }

enum _Voice { none, model, child }

/// Repite y escúchate: el personaje dice la sílaba, el niño se graba y luego
/// suenan las dos voces, una tras otra.
///
/// No corrige ni cuenta fallos: el niño compara de oído. Tampoco obliga a
/// grabar, porque puede faltar el permiso o no ser buen momento para hablar.
class RepeatView extends ConsumerStatefulWidget {
  const RepeatView({required this.activity, required this.ctx, super.key});

  final RepeatActivity activity;
  final ActivityContext ctx;

  @override
  ConsumerState<RepeatView> createState() => _RepeatViewState();
}

class _RepeatViewState extends ConsumerState<RepeatView>
    with SolvableMixin<RepeatView>, WidgetsBindingObserver {
  late final VoiceRecorder _recorder;

  _Mic _mic = _Mic.idle;
  _Voice _sounding = _Voice.none;
  bool _hasTake = false;
  bool _celebrated = false;
  bool _micFailed = false;

  /// Instrucción inicial, turno de la otra voz o límite de la grabación: solo
  /// uno está pendiente a la vez.
  Timer? _next;
  bool _canStop = false;

  /// Cada sonido nuevo invalida al anterior.
  int _turn = 0;

  String get _syllable => widget.activity.syllable;

  @override
  void initState() {
    super.initState();
    // Se guarda ya: en dispose no se puede usar ref.
    _recorder = ref.read(voiceRecorderProvider);
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        widget.ctx.announce(kListenRepeat, _playModel);
        _next = widget.ctx.sayInstruction(
          kListenRepeat,
          kListenRepeatWait,
          _syllable,
          isActive: () => mounted,
        );
      });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _next?.cancel();
    // Al salir, la grabación se borra.
    unawaited(_recorder.discard());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Con la app en segundo plano no se graba.
    if (state != AppLifecycleState.paused || _mic != _Mic.recording) return;
    _next?.cancel();
    unawaited(_recorder.discard());
    setState(() => _mic = _Mic.idle);
    widget.ctx.hud.setMessage(kListenRepeat);
  }

  /// Calla las dos voces y cancela lo pendiente.
  void _hush() {
    _turn++;
    _next?.cancel();
    unawaited(widget.ctx.speech.stop());
    unawaited(_recorder.stopPlaying());
    if (_sounding != _Voice.none) setState(() => _sounding = _Voice.none);
  }

  void _playModel({VoidCallback? then}) {
    if (_mic != _Mic.idle || solved) return;
    _hush();
    setState(() => _sounding = _Voice.model);
    widget.ctx.say(_syllable);
    _next = Timer(kSyllableWait, () {
      if (!mounted) return;
      setState(() => _sounding = _Voice.none);
      then?.call();
    });
  }

  Future<void> _playChild() async {
    if (_mic != _Mic.idle || !_hasTake || solved) return;
    _hush();
    final mine = _turn;
    setState(() => _sounding = _Voice.child);
    await _recorder.play();
    if (!mounted || mine != _turn) return;
    setState(() => _sounding = _Voice.none);
  }

  void _tapMic() {
    if (solved) return;
    switch (_mic) {
      case _Mic.idle:
        unawaited(_record());
      case _Mic.recording:
        if (_canStop) unawaited(_finish());
      case _Mic.opening || _Mic.closing:
        break;
    }
  }

  Future<void> _record() async {
    _hush();
    // Empezar otra grabación borra la anterior.
    setState(() {
      _mic = _Mic.opening;
      _hasTake = false;
    });
    final ok = await _recorder.start();
    if (!mounted || solved) return;
    setState(() {
      _micFailed = !ok;
      _mic = ok ? _Mic.recording : _Mic.idle;
    });
    widget.ctx.hud.setMessage(ok ? kListeningToYou : kListenRepeat);
    if (!ok) return;
    _canStop = false;
    _next = Timer(kMinRecording, () {
      _canStop = true;
      _next = Timer(
        kMaxRecording - kMinRecording,
        () => unawaited(_finish()),
      );
    });
  }

  Future<void> _finish() async {
    _next?.cancel();
    setState(() => _mic = _Mic.closing);
    final ok = await _recorder.stop();
    if (!mounted || solved) return;
    setState(() {
      _mic = _Mic.idle;
      _hasTake = ok;
    });
    if (!ok) {
      widget.ctx.hud.setMessage(kTryAgain);
      return;
    }
    widget.ctx.hud.setMessage(kCompareVoices);
    widget.ctx.onCheer?.call();
    if (!_celebrated) {
      _celebrated = true;
      burstConfetti(context);
    }
    _playModel(then: () => unawaited(_playChild()));
  }

  void _continue() {
    _hush();
    solve(widget.ctx.onDone, delay: Duration.zero);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _mic != _Mic.idle;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Expanded(
              child: _VoiceTile(
                key: const Key('repeat-model'),
                title: _syllable,
                caption: widget.ctx.level.figura?.nombre ?? 'Escucha',
                semanticLabel: 'Escuchar $_syllable',
                icon: Icons.volume_up_rounded,
                sounding: _sounding == _Voice.model,
                onTap: busy ? null : _playModel,
              ),
            ),
            const SizedBox(width: Tokens.s12),
            Expanded(
              child: _VoiceTile(
                key: const Key('repeat-child'),
                caption: 'Tu voz',
                semanticLabel: _hasTake
                    ? 'Escuchar tu voz'
                    : 'Tu voz, todavía sin grabar',
                icon: Icons.face_rounded,
                sounding: _sounding == _Voice.child,
                onTap: busy || !_hasTake ? null : _playChild,
                empty: !_hasTake,
              ),
            ),
          ],
        ),
        const SizedBox(height: Tokens.s8),
        _MicButton(
          recording: _mic == _Mic.recording,
          again: _hasTake,
          level: _recorder,
          onTap: _tapMic,
        ),
        if (_micFailed) ...[
          const Text(
            kMicOff,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Tokens.fontSmall, color: Tokens.ink),
          ),
          const SizedBox(height: Tokens.s8),
        ],
        // Mientras graba se mantiene el hueco, para que nada salte de lugar.
        Visibility.maintain(
          visible: !busy,
          child: OptionButton(
            label: _hasTake ? 'Seguir ▶' : 'Saltar ▶',
            fontSize: Tokens.fontTitle,
            state: _hasTake ? OptionState.right : OptionState.idle,
            onTap: busy ? null : _continue,
          ),
        ),
      ],
    );
  }
}

/// Una de las dos voces que se comparan; se resalta mientras suena.
class _VoiceTile extends StatelessWidget {
  const _VoiceTile({
    required this.caption,
    required this.semanticLabel,
    required this.icon,
    required this.sounding,
    required this.onTap,
    this.title,
    this.empty = false,
    super.key,
  });

  /// Texto grande (la sílaba); sin él se muestra el icono grande.
  final String? title;
  final String caption;
  final String semanticLabel;
  final IconData icon;
  final bool sounding;
  final bool empty;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: semanticLabel,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: AppTile(
        height: 124,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(Tokens.s8),
        color: sounding
            ? Tokens.glowYellow
            : (empty ? Tokens.cream : Tokens.white),
        borderColor: sounding
            ? Tokens.accent
            : (empty ? Tokens.tracePhrase : Tokens.rimAmber),
        borderWidth: 5,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null)
                Letras3d(
                  jugada: sounding,
                  child: LetterText(
                    title!,
                    style: const TextStyle(
                      fontSize: Tokens.fontBig,
                      fontWeight: FontWeight.bold,
                      color: Tokens.ink,
                    ),
                  ),
                )
              else
                Icon(
                  icon,
                  size: 54,
                  color: empty ? Tokens.lockedGrey : Tokens.pink,
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!empty) ...[
                    const Icon(
                      Icons.volume_up_rounded,
                      size: 24,
                      color: Tokens.blueAction,
                    ),
                    const SizedBox(width: Tokens.s4),
                  ],
                  Text(
                    caption,
                    style: const TextStyle(
                      fontSize: Tokens.fontSmall,
                      fontWeight: FontWeight.bold,
                      color: Tokens.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Micrófono grande. Al grabar, el halo crece con la voz (así el niño ve que lo
/// oyen) y el aro muestra cuánto tiempo queda.
class _MicButton extends StatelessWidget {
  const _MicButton({
    required this.recording,
    required this.again,
    required this.level,
    required this.onTap,
  });

  static const _size = 88.0;
  static const _box = 128.0;

  final bool recording;
  final bool again;
  final VoiceRecorder level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _box,
    child: Stack(
      alignment: Alignment.center,
      children: [
        if (recording) ...[
          _Halo(recorder: level),
          if (!MediaQuery.disableAnimationsOf(context))
            SizedBox.square(
              dimension: _size + 14,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 1, end: 0),
                duration: kMaxRecording,
                builder: (_, left, _) => CircularProgressIndicator(
                  value: left,
                  strokeWidth: 6,
                  color: Tokens.accent,
                ),
              ),
            ),
        ],
        AppCircleButton(
          key: const Key('repeat-mic'),
          icon: recording
              ? Icons.stop_rounded
              : (again ? Icons.replay_rounded : Icons.mic_rounded),
          label: recording
              ? 'Terminar de grabar'
              : (again ? 'Grabar otra vez' : 'Grabar tu voz'),
          color: recording ? Tokens.danger : Tokens.pink,
          size: _size,
          iconSize: 50,
          onTap: onTap,
        ),
      ],
    ),
  );
}

class _Halo extends StatefulWidget {
  const _Halo({required this.recorder});

  final VoiceRecorder recorder;

  @override
  State<_Halo> createState() => _HaloState();
}

class _HaloState extends State<_Halo> {
  /// Un solo flujo por grabación, aunque la vista se redibuje.
  late final Stream<double> _level = widget.recorder.level;

  @override
  Widget build(BuildContext context) => StreamBuilder<double>(
    stream: _level,
    initialData: 0,
    builder: (context, level) => AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 100),
      width: _MicButton._size + 40 * (level.data ?? 0),
      height: _MicButton._size + 40 * (level.data ?? 0),
      decoration: const BoxDecoration(
        color: Tokens.learnWrongBg,
        shape: BoxShape.circle,
      ),
    ),
  );
}

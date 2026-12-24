import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:silabilandia/core/theme/tokens.dart';
import 'package:silabilandia/core/widgets/app_card.dart';
import 'package:silabilandia/features/lesson/option_button.dart';

/// Una multiplicación que un niño que aprende a leer aún no sabe: evita que
/// borre un perfil o cambie los ajustes sin querer.
class AdultGate extends StatefulWidget {
  const AdultGate({required this.onPass, this.random, super.key});

  final VoidCallback onPass;
  final Random? random;

  @override
  State<AdultGate> createState() => _AdultGateState();
}

class _AdultGateState extends State<AdultGate> {
  late final Random _random = widget.random ?? Random();
  final _answer = TextEditingController();
  late int _a = _factor();
  late int _b = _factor();
  bool _wrong = false;

  int _factor() => 6 + _random.nextInt(4);

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _check() {
    if (int.tryParse(_answer.text) == _a * _b) {
      widget.onPass();
      return;
    }
    setState(() {
      _wrong = true;
      _a = _factor();
      _b = _factor();
      _answer.clear();
    });
  }

  @override
  Widget build(BuildContext context) => AppCard(
    width: double.infinity,
    padding: const EdgeInsets.all(Tokens.s24),
    child: Column(
      children: [
        const Text(
          'Esta parte es para adultos',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: Tokens.fontTitle,
            fontWeight: FontWeight.bold,
            color: Tokens.ink,
          ),
        ),
        const SizedBox(height: Tokens.s8),
        Text(
          '¿Cuánto es $_a × $_b?',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: Tokens.fontTitle, color: Tokens.ink),
        ),
        const SizedBox(height: Tokens.s16),
        TextField(
          controller: _answer,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: Tokens.fontHeading),
          decoration: InputDecoration(
            labelText: 'Respuesta',
            errorText: _wrong ? 'No es correcto. Prueba con esta.' : null,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _check(),
        ),
        const SizedBox(height: Tokens.s16),
        OptionButton(
          label: 'Entrar',
          fontSize: Tokens.fontTitle,
          color: Tokens.blueAction,
          onTap: _check,
        ),
      ],
    ),
  );
}

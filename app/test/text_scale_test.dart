import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/app_shell.dart';
import 'package:silabilandia/core/theme/app_theme.dart';

Future<TextScaler> _scalerEfectivo(WidgetTester t, double sistema) async {
  late TextScaler efectivo;
  t.platformDispatcher.textScaleFactorTestValue = sistema;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    MaterialApp(
      builder: appBuilder,
      home: Builder(
        builder: (context) {
          efectivo = MediaQuery.textScalerOf(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return efectivo;
}

void main() {
  testWidgets('con escala de sistema 2.0 el texto efectivo queda en 1.4', (t) async {
    final s = await _scalerEfectivo(t, 2);
    expect(s.scale(10), closeTo(14, 0.001));
  });

  testWidgets('con escala de sistema 1.2 se respeta', (t) async {
    final s = await _scalerEfectivo(t, 1.2);
    expect(s.scale(10), closeTo(12, 0.001));
  });

  testWidgets('con escala de sistema 0.8 sube a 1.0', (t) async {
    final s = await _scalerEfectivo(t, 0.8);
    expect(s.scale(10), closeTo(10, 0.001));
  });

  testWidgets('un solo tema: claro aunque el teléfono esté en modo oscuro', (t) async {
    expect(kAppThemeMode, ThemeMode.light);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    late Brightness b;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        themeMode: kAppThemeMode,
        home: Builder(
          builder: (context) {
            b = Theme.of(context).brightness;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(b, Brightness.light);
  });
}

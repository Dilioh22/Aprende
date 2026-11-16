import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silabilandia/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el tema usa Nunito', () {
    final t = buildTheme();
    expect(t.textTheme.bodyMedium?.fontFamily, 'Nunito');
    expect(t.textTheme.titleLarge?.fontFamily, 'Nunito');
    expect(t.textTheme.labelLarge?.fontFamily, 'Nunito');
    expect(t.primaryTextTheme.bodyMedium?.fontFamily, 'Nunito');
  });

  testWidgets('el texto respeta el tamaño del sistema', (tester) async {
    Future<Size> sizeAt(double scale) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const Center(child: Text('Silabilandia')),
        ),
      ));
      return tester.getSize(find.text('Silabilandia'));
    }

    final normal = await sizeAt(1);
    final grande = await sizeAt(1.5);
    expect(grande.height, greaterThan(normal.height));
    expect(grande.width, greaterThan(normal.width));
    await tester.pumpWidget(const SizedBox());
  });

  test('las fuentes Nunito están incluidas y son TrueType', () async {
    for (final path in [
      'assets/fonts/Nunito-Regular.ttf',
      'assets/fonts/Nunito-Bold.ttf',
    ]) {
      final data = await rootBundle.load(path);
      expect(data.lengthInBytes, greaterThan(50 * 1024), reason: path);
      expect(data.getUint32(0), 0x00010000, reason: path);
    }
  });

  test('pubspec registra la familia Nunito con ambos pesos', () async {
    final raw = await rootBundle.loadString('FontManifest.json');
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    final nunito = list.firstWhere((f) => f['family'] == 'Nunito');
    final fonts = (nunito['fonts'] as List).cast<Map<String, dynamic>>();
    final byAsset = {for (final f in fonts) f['asset']: f['weight']};
    expect(byAsset['assets/fonts/Nunito-Regular.ttf'], 400);
    expect(byAsset['assets/fonts/Nunito-Bold.ttf'], 700);
  });
}

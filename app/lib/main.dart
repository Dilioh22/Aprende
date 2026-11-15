import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:silabilandia/core/router.dart';
import 'package:silabilandia/core/theme/app_theme.dart';

void main() => runApp(const ProviderScope(child: SilabilandiaApp()));

class SilabilandiaApp extends StatelessWidget {
  const SilabilandiaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Silabilandia',
        theme: buildTheme(),
        routerConfig: router,
        debugShowCheckedModeBanner: false,
      );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(const ProviderScope(child: UniversalAssistantApp()));
}

class UniversalAssistantApp extends ConsumerWidget {
  const UniversalAssistantApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final router = buildRouter(ref);

    if (!auth.isReady) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp.router(
      title: 'Universal Assistant',
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF050A12),
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: const Color(0xFF00E5FF), // neon cyan
              brightness: Brightness.dark,
            ).copyWith(
              primary: const Color(0xFF00E5FF),
              secondary: const Color(0xFF7C4DFF),
              surface: const Color(0xFF0B1220),
            ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
          titleLarge: TextStyle(fontWeight: FontWeight.w800),
          labelLarge: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:material_ui/material_ui.dart';

import 'data/alg_library.dart';
import 'ui/alg_check_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(CubeTrainerApp(library: loadAlgs(rootBundle)));
}

/// Reads the algorithms built into the app and runs every one of them on the
/// simulator (see [AlgLibrary]).
Future<AlgLibrary> loadAlgs(AssetBundle bundle) async =>
    AlgLibrary.parse(await bundle.loadString('assets/algs.json'));

class CubeTrainerApp extends StatelessWidget {
  const CubeTrainerApp({super.key, required this.library});

  final Future<AlgLibrary> library;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cube Trainer',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: FutureBuilder(
        future: library,
        builder: (context, snapshot) {
          if (snapshot.hasData) return AlgCheckScreen(library: snapshot.data!);
          return Scaffold(
            body: Center(
              child: snapshot.hasError
                  ? _LoadError(snapshot.error!)
                  : const CircularProgressIndicator(),
            ),
          );
        },
      ),
    );
  }
}

/// Indigo on slate. The full design system comes with the app shell.
ThemeData _theme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF6366F1),
      brightness: brightness,
      surface: dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      surfaceContainerLow: dark ? const Color(0xFF1E293B) : Colors.white,
    ),
    cardTheme: const CardThemeData(margin: EdgeInsets.symmetric(vertical: 4)),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError(this.error);

  final Object error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Icon(Icons.error_outline, size: 40, color: colors.error),
          Text(
            "The algorithms can't be loaded. Reinstalling the app should fix "
            'this.\n\n$error',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

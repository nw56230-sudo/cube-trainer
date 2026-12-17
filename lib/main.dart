import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:material_ui/material_ui.dart';

import 'data/alg_library.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/Inter-LICENSE.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], text);
  });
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
      theme: darkTheme(),
      home: FutureBuilder(
        future: library,
        builder: (context, snapshot) {
          if (snapshot.hasData) return AppShell(library: snapshot.data!);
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

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'data/alg_library.dart';
import 'data/progress.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/Inter-LICENSE.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], text);
  });
  runApp(
    CubeTrainerApp(library: loadAlgs(rootBundle), progress: loadProgress()),
  );
}

/// Reads the algorithms built into the app and runs every one of them on the
/// simulator (see [AlgLibrary]).
Future<AlgLibrary> loadAlgs(AssetBundle bundle) async =>
    AlgLibrary.parse(await bundle.loadString('assets/algs.json'));

/// Opens the file with your progress. It is in the app's own folder for now;
/// stage 8 moves it to the drive that Windows and Linux share.
Future<Progress> loadProgress() async {
  // The web build is only for taking screenshots. It has no files.
  if (kIsWeb) return Progress();
  try {
    final folder = await getApplicationSupportDirectory();
    return await Progress.open(File('${folder.path}/progress.json'));
  } on MissingPlatformDirectoryException {
    return Progress(
      'There is no folder for your progress, so changes are not saved.',
    );
  }
}

class CubeTrainerApp extends StatefulWidget {
  const CubeTrainerApp({
    super.key,
    required this.library,
    required this.progress,
  });

  final Future<AlgLibrary> library;
  final Future<Progress> progress;

  @override
  State<CubeTrainerApp> createState() => _CubeTrainerAppState();
}

class _CubeTrainerAppState extends State<CubeTrainerApp> {
  late final Future<(AlgLibrary, Progress)> _ready = () async {
    return (await widget.library, await widget.progress);
  }();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cube Trainer',
      debugShowCheckedModeBanner: false,
      theme: darkTheme(),
      home: FutureBuilder(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.data case (final library, final progress)) {
            return AppShell(library: library, progress: progress);
          }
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

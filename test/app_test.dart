import 'dart:convert';

import 'package:cube_trainer/data/alg_library.dart';
import 'package:cube_trainer/data/progress.dart';
import 'package:cube_trainer/main.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A library with one case, T, and one alg for it.
AlgLibrary onlyTPerm(String alg) => AlgLibrary.parse(
  jsonEncode({
    'sources': {
      'page': {'site': 'J Perm', 'title': 'PLL', 'url': 'https://x.y'},
    },
    'cases': [
      {
        'id': 'pll-t',
        'set': 'pll',
        'name': 'T',
        'group': 'Adjacent',
        'pattern': 'UFR<>UBR UL<>UR',
        'algs': [
          {'text': alg, 'source': 'page'},
        ],
      },
    ],
  }),
);

/// Opens the result of the startup check.
Future<void> openCheck(WidgetTester tester) async {
  await tester.tap(find.text('Settings'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Algorithm check'));
  await tester.pumpAndSettle();
}

void main() {
  /// Starts the app with the data file that is built into it, on that result.
  Future<void> startApp(WidgetTester tester) async {
    final library = await tester.runAsync(() => loadAlgs(rootBundle));
    await tester.pumpWidget(
      CubeTrainerApp(
        library: Future.value(library),
        progress: Future.value(Progress()),
      ),
    );
    await tester.pumpAndSettle();
    await openCheck(tester);
  }

  testWidgets('starting the app checks every alg and lists the broken ones', (
    tester,
  ) async {
    await startApp(tester);
    expect(find.text('124 of 124 cases ready'), findsOneWidget);
    expect(find.text('274 algs passed the simulator check'), findsOneWidget);
    expect(find.text('Broken algs (2)'), findsOneWidget);
    expect(find.text("y' (L' U L) U (L' U' L U2' L' U L)"), findsOneWidget);
    expect(find.text("y' (L' U L) U' (L' U2' L U' L' U L)"), findsOneWidget);
    expect(find.textContaining('solves the back-left slot'), findsNWidgets(2));
  });

  testWidgets('a case shows its algs, main one first, with their source', (
    tester,
  ) async {
    await startApp(tester);
    await tester.scrollUntilVisible(
      find.text('PLL'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLL'));
    await tester.pumpAndSettle();
    final main = find.text("M2 U M U2 M' U M2");
    final alternate = find.text("(R U' R U) R U (R U' R' U') R2");
    expect(
      tester.getTopLeft(main).dy,
      lessThan(tester.getTopLeft(alternate).dy),
    );
    expect(find.text('J Perm, PLL Algorithms'), findsWidgets);
    expect(find.text('CubeSkills, PLL Algorithms (PDF)'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text("R U R' U' R' F R2 U' R' U' (R U R') F'"),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No different alg on the trusted sites'), findsWidgets);
  });

  testWidgets('an alg that fails at startup is listed, not offered', (
    tester,
  ) async {
    final library = onlyTPerm("R U R' U'");
    await tester.pumpWidget(
      CubeTrainerApp(
        library: Future.value(library),
        progress: Future.value(Progress()),
      ),
    );
    await tester.pumpAndSettle();
    await openCheck(tester);
    expect(find.text('0 of 1 cases ready'), findsOneWidget);
    expect(find.text('Broken algs (1)'), findsOneWidget);
    expect(find.text("R U R' U'"), findsOneWidget);
    expect(find.textContaining('Breaks F2L.'), findsOneWidget);
  });

  testWidgets('an opened list lines up with its heading', (tester) async {
    const alg = "R U R' U' R' F R2 U' R' U' R U R' F'";
    final library = Future.value(onlyTPerm(alg));
    await tester.pumpWidget(
      CubeTrainerApp(library: library, progress: Future.value(Progress())),
    );
    await tester.pumpAndSettle();
    await openCheck(tester);
    await tester.tap(find.text('PLL'));
    await tester.pumpAndSettle();
    final left = tester.getTopLeft(find.text('PLL')).dx;
    expect(tester.getTopLeft(find.text(alg)).dx, left);
    expect(tester.getTopLeft(find.text('No broken algs')).dx, left);
  });

  testWidgets('a damaged data file shows what is wrong', (tester) async {
    final broken = Future<AlgLibrary>.error(const FormatException('pll-t: x'))
      ..ignore(); // the app listens to it a moment later
    await tester.pumpWidget(
      CubeTrainerApp(library: broken, progress: Future.value(Progress())),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("algorithms can't be loaded"), findsOneWidget);
    expect(find.textContaining('pll-t: x'), findsOneWidget);
  });

  testWidgets('everything fits on a phone, also with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await startApp(tester);
    for (final set in ['PLL', 'OLL', 'F2L']) {
      await tester.scrollUntilVisible(
        find.text(set),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(set)); // open
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$set does not fit');
      await tester.tap(find.text(set)); // close
      await tester.pumpAndSettle();
    }
  });
}

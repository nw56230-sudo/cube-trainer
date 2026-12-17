import 'dart:io';

import 'package:cube_trainer/data/alg_library.dart';
import 'package:cube_trainer/data/progress.dart';
import 'package:cube_trainer/ui/shell.dart';
import 'package:cube_trainer/ui/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const tabs = ['Learn', 'Practice', 'Stats', 'Settings'];

final library = AlgLibrary.parse(File('assets/algs.json').readAsStringSync());

/// Opens the app in a window of [size], with nothing learned yet unless
/// [progress] says so.
Future<Progress> openShell(
  WidgetTester tester,
  Size size, {
  Progress? progress,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final current = progress ?? Progress();
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme(),
      home: AppShell(library: library, progress: current),
    ),
  );
  await tester.pumpAndSettle();
  return current;
}

/// The big title of the page that is open.
String openPage(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('page title'))).data!;

/// The first text inside whatever has the keyboard focus, if it is a control.
String focusedText() {
  final node = FocusManager.instance.primaryFocus!;
  if (node is FocusScopeNode || node.skipTraversal) return '';
  String? text;
  void visit(Element e) {
    if (e.widget case Text(:final data?)) text ??= data;
    e.visitChildren(visit);
  }

  node.context!.visitChildElements(visit);
  return text ?? '';
}

/// Taps the control with [text], scrolling to it first if needed.
Future<void> tapText(WidgetTester tester, String text) async {
  await scrollTo(tester, find.text(text));
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester tester, Finder target) async {
  if (target.hitTestable().evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(target.first);
    await tester.pumpAndSettle();
  }
}

Future<void> pressKey(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

import 'dart:io';

import 'package:cube_trainer/data/alg_library.dart';
import 'package:cube_trainer/ui/shell.dart';
import 'package:cube_trainer/ui/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const tabs = ['Learn', 'Practice', 'Stats', 'Settings'];

final library = AlgLibrary.parse(File('assets/algs.json').readAsStringSync());

Future<void> openShell(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme(),
      home: AppShell(library: library),
    ),
  );
  await tester.pumpAndSettle();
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

void main() {
  for (final (name, size, bar) in [
    ('a desktop window has its tabs on the left', const Size(1280, 720), false),
    ('a phone has its tabs at the bottom', const Size(360, 640), true),
  ]) {
    testWidgets(name, (tester) async {
      await openShell(tester, size);
      expect(find.byType(NavigationBar), bar ? findsOneWidget : findsNothing);
      expect(find.byType(NavigationRail), bar ? findsNothing : findsOneWidget);
      final nav = find.byType(bar ? NavigationBar : NavigationRail);
      expect(openPage(tester), 'Learn');
      for (final tab in tabs.reversed) {
        await tester.tap(find.descendant(of: nav, matching: find.text(tab)));
        await tester.pumpAndSettle();
        expect(openPage(tester), tab);
      }
    });
  }

  testWidgets('resizing the window keeps the open tab', (tester) async {
    await openShell(tester, const Size(1280, 720));
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(openPage(tester), 'Stats');
  });

  testWidgets('Ctrl+1 to Ctrl+4 switch tabs', (tester) async {
    await openShell(tester, const Size(1280, 720));
    const keys = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
    ];
    for (final (i, key) in keys.indexed.toList().reversed) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(openPage(tester), tabs[i]);
    }
    // Plain numbers stay free for answering in Recognition mode.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();
    expect(openPage(tester), 'Learn');
  });

  testWidgets('the broken algs list opens from Settings, and closes', (
    tester,
  ) async {
    await openShell(tester, const Size(1280, 720));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('119 of 119 cases ready, 2 broken algs'), findsOneWidget);
    await tester.tap(find.text('Algorithm check'));
    await tester.pumpAndSettle();
    expect(find.text('Broken algs (2)'), findsOneWidget);
    expect(openPage(tester), 'Algorithm check');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(openPage(tester), 'Settings');
  });

  testWidgets('the tabs stay in place and keep working on an inner page', (
    tester,
  ) async {
    await openShell(tester, const Size(1280, 720));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final left = tester.getTopLeft(find.byType(Card).first).dx;
    await tester.tap(find.text('Algorithm check'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.getTopLeft(find.byType(Card).first).dx, left);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(openPage(tester), 'Learn');
  });

  for (final size in const [Size(1280, 720), Size(360, 640)]) {
    testWidgets('the Tab key visits the tabs in order at $size', (
      tester,
    ) async {
      await openShell(tester, size);
      for (final start in tabs) {
        await tester.tap(find.text(start).last);
        await tester.pumpAndSettle();
        final visited = <String>[];
        for (var i = 0; i < 10; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          visited.add(focusedText());
        }
        expect(
          visited.join(' '),
          contains(tabs.join(' ')),
          reason: 'starting from $start',
        );
      }
    });
  }

  testWidgets('everything can be opened with the keyboard alone', (
    tester,
  ) async {
    await openShell(tester, const Size(1280, 720));
    Future<void> goTo(String text) async {
      for (var i = 0; i < 10 && focusedText() != text; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(focusedText(), text);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    await goTo('Settings');
    expect(openPage(tester), 'Settings');
    await goTo('Algorithm check');
    expect(openPage(tester), 'Algorithm check');
    // Shortcuts still work after the page that had the focus is gone.
    for (final (key, tab) in [
      (LogicalKeyboardKey.digit2, 'Practice'),
      (LogicalKeyboardKey.digit4, 'Settings'),
      (LogicalKeyboardKey.digit1, 'Learn'),
    ]) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(openPage(tester), tab);
    }
  });

  for (final size in const [Size(1280, 720), Size(360, 640)]) {
    testWidgets('a screen reader finds the tabs at $size', (tester) async {
      final semantics = tester.ensureSemantics();
      await openShell(tester, size);
      for (final tab in tabs.skip(1)) {
        expect(find.bySemanticsLabel(RegExp('^$tab')), findsOneWidget);
      }
      semantics.dispose();
    });
  }

  testWidgets('a screen reader finds the title of an inner page', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShell(tester, const Size(1280, 720));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Algorithm check'));
    await tester.pumpAndSettle();
    final title = tester.getSemantics(find.byKey(const ValueKey('page title')));
    expect(title, isSemantics(label: 'Algorithm check', isHeader: true));
    // On its own, not as a block that also holds the back button.
    expect(title.childrenCount, 0);
    semantics.dispose();
  });

  testWidgets('reading text stays narrow on a wide window', (tester) async {
    await openShell(tester, const Size(1600, 900));
    final text = find.textContaining('Every PLL, OLL and F2L case');
    expect(tester.getSize(text).width, lessThanOrEqualTo(480));
  });

  testWidgets('every tab fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openShell(tester, const Size(320, 568));
    for (final tab in tabs) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
      expect(openPage(tester), tab);
    }
  });
}

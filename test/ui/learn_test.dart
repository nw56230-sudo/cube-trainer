import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/data/alg_library.dart';
import 'package:cube_trainer/data/progress.dart';
import 'package:cube_trainer/ui/case_picture.dart';
import 'package:cube_trainer/ui/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const desktop = Size(1280, 800), phone = Size(390, 844);

AlgCase byId(String id) => library.cases.singleWhere((c) => c.id == id);

/// The tile of the case called [name] on a step page.
Finder tile(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(CaseTile));

Future<Progress> openStep(
  WidgetTester tester,
  String step, {
  Size size = desktop,
  Progress? progress,
  double textScale = 1,
}) async {
  final current = await openShell(
    tester,
    size,
    progress: progress,
    textScale: textScale,
  );
  await tapText(tester, step);
  expect(openPage(tester), step);
  return current;
}

Future<Progress> openCase(
  WidgetTester tester,
  String step,
  String name, {
  Size size = desktop,
  double textScale = 1,
}) async {
  final progress = await openStep(
    tester,
    step,
    size: size,
    textScale: textScale,
  );
  await tapText(tester, name);
  return progress;
}

void main() {
  group('the Learn page', () {
    testWidgets('offers the next case and shows the four steps', (
      tester,
    ) async {
      final progress = await openShell(tester, desktop);
      expect(find.text('Next: Dot Shape'), findsOneWidget);
      for (final (step, total) in [
        ('2-look OLL and PLL', 16),
        ('Full PLL', 21),
        ('F2L', 41),
        ('Full OLL', 57),
      ]) {
        await scrollTo(tester, find.text(step));
        expect(find.text('0 of $total'), findsOneWidget);
      }
      progress.setStatus(['oll-edges-dot'], CaseStatus.learned);
      await tester.pumpAndSettle();
      expect(find.text('1 of 16'), findsOneWidget);
    });

    testWidgets('one click skips 2-look if you know it, and can be undone', (
      tester,
    ) async {
      final progress = await openShell(tester, desktop);
      await tapText(tester, 'I already know 2-look');
      // Ua and Ub are part of 2-look, so full PLL goes on with Aa.
      expect(find.text('Next: Aa perm'), findsOneWidget);
      expect(find.text('16 of 16'), findsOneWidget);
      expect(progress.statusOf('oll-27'), CaseStatus.learned);
      expect(find.text('I already know 2-look'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Next: Dot Shape'), findsOneWidget);
    });

    testWidgets('a screen reader hears each step as one button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openShell(tester, desktop);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Full PLL, 0 of 21 learned')),
        isSemantics(isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('the main button opens the next case', (tester) async {
      await openShell(tester, desktop);
      await tapText(tester, 'Learn this case');
      expect(openPage(tester), 'Dot Shape');
    });

    testWidgets('it says so when everything is learned', (tester) async {
      final progress = Progress()
        ..setStatus([for (final c in library.cases) c.id], CaseStatus.learned);
      await openShell(tester, phone, progress: progress);
      expect(find.text('You know every case'), findsOneWidget);
      expect(find.text('Learn this case'), findsNothing);
    });
  });

  group('a step', () {
    testWidgets('shows every case, in groups', (tester) async {
      await openStep(tester, 'Full PLL');
      for (final name in ['Easy wins', 'Ua', 'Jb', 'Diagonal corners', 'Nb']) {
        await scrollTo(tester, find.text(name));
        expect(find.text(name), findsOneWidget);
      }
    });

    testWidgets('one click on the status moves it on', (tester) async {
      final progress = await openStep(tester, 'Full PLL');
      final status = find.descendant(
        of: tile('Ua'),
        matching: find.byType(StatusMark),
      );
      for (final (now, learned) in [
        (CaseStatus.learning, 0),
        (CaseStatus.learned, 1),
        (CaseStatus.fresh, 0),
      ]) {
        await tester.tap(status);
        await tester.pumpAndSettle();
        expect(progress.statusOf('pll-ua'), now);
        expect(
          find.descendant(of: tile('Ua'), matching: find.text(now.label)),
          findsOneWidget,
        );
        expect(find.text('$learned of 21 learned'), findsOneWidget);
      }
      expect(openPage(tester), 'Full PLL');
    });

    testWidgets('learning a case is worth a small message', (tester) async {
      final progress = Progress()..setStatus(['pll-ua'], CaseStatus.learning);
      await openStep(tester, 'Full PLL', progress: progress);
      await tester.tap(
        find.descendant(of: tile('Ua'), matching: find.byType(StatusMark)),
      );
      await tester.pumpAndSettle();
      expect(find.text('+1 learned: Ua perm'), findsOneWidget);
    });

    testWidgets('a whole group can be selected and changed, and undone', (
      tester,
    ) async {
      final progress = await openStep(tester, 'Full PLL');
      await tester.tap(find.text('Select all').first);
      await tester.pumpAndSettle();
      expect(find.text('9 selected'), findsOneWidget);
      expect(find.text('Deselect all'), findsOneWidget);
      // Tapping a tile now selects instead of opening it.
      await tester.tap(find.text('Ua'));
      await tester.pumpAndSettle();
      expect(openPage(tester), 'Full PLL');
      expect(find.text('8 selected'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Learned'));
      await tester.pumpAndSettle();
      expect(progress.statusOf('pll-ua'), CaseStatus.fresh);
      expect(progress.statusOf('pll-jb'), CaseStatus.learned);
      expect(find.text('8 of 21 learned'), findsOneWidget);
      expect(find.textContaining('selected'), findsNothing);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('0 of 21 learned'), findsOneWidget);
    });

    testWidgets('deselect all gives up the selection', (tester) async {
      await openStep(tester, 'Full PLL');
      await tester.tap(find.text('Select all').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deselect all'));
      await tester.pumpAndSettle();
      expect(find.textContaining('selected'), findsNothing);
      await tester.tap(find.text('Ua'));
      await tester.pumpAndSettle();
      expect(openPage(tester), 'Ua perm');
    });

    testWidgets('a long press selects a single case', (tester) async {
      await openStep(tester, 'Full PLL');
      await tester.longPress(find.text('Aa'));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('2-look uses the nicknames, full OLL the numbers', (
      tester,
    ) async {
      await openStep(tester, '2-look OLL and PLL');
      expect(find.text('Sune'), findsOneWidget);
      expect(find.text('OLL 27'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapText(tester, 'Full OLL');
      expect(find.text('OLL 27'), findsOneWidget);
    });

    testWidgets('F2L has a short list of good habits', (tester) async {
      await openStep(tester, 'F2L');
      await tester.tap(find.text('Good F2L habits'));
      await tester.pumpAndSettle();
      expect(find.textContaining('look for the next one'), findsOneWidget);
    });
  });

  group('a case', () {
    testWidgets('shows its picture, tip, algs and where they come from', (
      tester,
    ) async {
      await openCase(tester, 'Full PLL', 'Ja');
      final c = byId('pll-ja');
      expect(openPage(tester), 'Ja perm');
      expect(
        find.text(caseTip(c.set, CubeState.solvedBy(c.algs.first.moves))),
        findsOneWidget,
      );
      for (final a in c.algs) {
        await scrollTo(tester, find.text(a.text));
        expect(find.text(a.text), findsOneWidget);
      }
      expect(find.text('J Perm'), findsWidgets);
    });

    testWidgets('one-handed algs are labelled', (tester) async {
      await openCase(tester, 'Full PLL', 'Jb');
      expect(find.textContaining('One-handed'), findsOneWidget);
    });

    testWidgets('its status changes with one click', (tester) async {
      final progress = await openCase(tester, 'Full PLL', 'Ua');
      await tester.tap(find.text('Learned'));
      await tester.pumpAndSettle();
      expect(progress.statusOf('pll-ua'), CaseStatus.learned);
      expect(find.text('+1 learned: Ua perm'), findsOneWidget);
    });

    testWidgets('picking another alg shows the case from its angle', (
      tester,
    ) async {
      final progress = await openCase(tester, 'Full PLL', 'Aa');
      final c = byId('pll-aa');
      CubeState shown() =>
          tester.widget<CasePicture>(find.byType(CasePicture)).cube;
      expect(shown(), CubeState.solvedBy(c.algs.first.moves));
      await tapText(tester, c.algs[1].text);
      expect(progress.algOf(c), c.algs[1]);
      final other = CubeState.solvedBy(c.algs[1].moves);
      expect(shown(), other);
      expect(shown(), isNot(CubeState.solvedBy(c.algs.first.moves)));
      expect(find.text(caseTip(c.set, other)), findsOneWidget);
    });

    testWidgets('Next and Previous walk through the step', (tester) async {
      await openCase(tester, 'Full PLL', 'Ua');
      expect(find.text('1 of 21'), findsOneWidget);
      await tester.tap(find.text('Next: Ub perm'));
      await tester.pumpAndSettle();
      expect(openPage(tester), 'Ub perm');
      expect(find.text('2 of 21'), findsOneWidget);
      await tester.tap(find.text('Previous'));
      await tester.pumpAndSettle();
      expect(openPage(tester), 'Ua perm');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(openPage(tester), 'Full PLL');
    });

    testWidgets('your own alg is checked before it can be saved', (
      tester,
    ) async {
      const mine = "U R U R' U' R' F R2 U' R' U' R U R' F'";
      final progress = await openCase(tester, 'Full PLL', 'T');
      await tapText(tester, 'Add your own alg');
      FilledButton save() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Save alg'),
      );
      expect(save().onPressed, isNull);
      await tester.enterText(find.byType(TextField), "R U R' U'");
      await tester.pumpAndSettle();
      expect(
        find.text("This alg doesn't solve T perm: it breaks F2L."),
        findsOneWidget,
      );
      expect(save().onPressed, isNull);
      await tester.enterText(find.byType(TextField), mine);
      await tester.pumpAndSettle();
      expect(find.text('Solves T perm.'), findsOneWidget);
      await tapText(tester, 'Save alg');
      expect(progress.algOf(byId('pll-t'))!.text, mine);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Your own alg'), findsOneWidget);
    });

    for (final size in [desktop, phone]) {
      testWidgets('the whole editor is in view at $size', (tester) async {
        await openCase(tester, 'Full PLL', 'Aa', size: size);
        await tapText(tester, 'Add your own alg');
        await tester.enterText(find.byType(TextField), "R U R' U'");
        await tester.pumpAndSettle();
        expect(find.byType(TextField).hitTestable(), findsOneWidget);
        expect(find.text('Save alg').hitTestable(), findsOneWidget);
      });

      testWidgets('messages never cover the buttons at $size', (tester) async {
        await openCase(tester, 'Full PLL', 'Aa', size: size);
        await tester.tap(find.text('Learned'));
        await tester.pumpAndSettle();
        expect(find.text('+1 learned: Aa perm'), findsOneWidget);
        expect(find.text('Next: Ab perm').hitTestable(), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        final status = find.descendant(
          of: tile('Ua'),
          matching: find.byType(StatusMark),
        );
        await tester.tap(status);
        await tester.pumpAndSettle();
        await tester.tap(status);
        await tester.pumpAndSettle();
        expect(find.text('+1 learned: Ua perm'), findsOneWidget);
        await tester.tap(find.text('Select all').first);
        await tester.pumpAndSettle();
        for (final s in CaseStatus.values) {
          expect(
            find.widgetWithText(OutlinedButton, s.label).hitTestable(),
            findsOneWidget,
          );
        }
      });
    }

    testWidgets('you can type right after opening the editor', (tester) async {
      await openCase(tester, 'Full PLL', 'Aa');
      await tester.tap(find.text('Learned')); // This takes the focus.
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit a copy').first);
      await tester.pumpAndSettle();
      final field = tester.state<EditableTextState>(find.byType(EditableText));
      expect(field.widget.focusNode.hasFocus, isTrue);
      // And nothing is in front of it.
      expect(find.text('+1 learned: Aa perm'), findsNothing);
    });

    testWidgets('its status fits on one line on a phone', (tester) async {
      await openCase(tester, 'Full PLL', 'Aa', size: phone);
      expect(tester.getSize(find.text('Learning')).height, lessThan(30));
    });

    testWidgets('a button that does nothing looks like it', (tester) async {
      await openCase(tester, 'Full PLL', 'Ua');
      Color? color(String text) =>
          DefaultTextStyle.of(tester.element(find.text(text))).style.color;
      expect(color('Previous'), isNot(color('Add your own alg')));
    });

    testWidgets('a built-in alg is edited as a copy', (tester) async {
      final progress = await openCase(tester, 'Full PLL', 'T');
      final c = byId('pll-t');
      await tester.tap(find.byTooltip('Edit a copy'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        c.algs.first.text,
      );
      expect(find.text('You already have this alg.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'U2 ${c.algs.first.text}');
      await tester.pumpAndSettle();
      await tapText(tester, 'Save alg');
      expect(progress.algsOf(c), hasLength(2));
      expect(progress.algsOf(c).first, c.algs.first);
    });

    testWidgets('your own alg can be deleted, and that can be undone', (
      tester,
    ) async {
      const mine = "U R U R' U' R' F R2 U' R' U' R U R' F'";
      final c = byId('pll-t');
      final progress = Progress()..addAlg(c, mine);
      await openStep(tester, 'Full PLL', progress: progress);
      await tapText(tester, 'T');
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text(mine), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text(mine), findsOneWidget);
    });
  });

  testWidgets('a case can be opened and learned with the keyboard alone', (
    tester,
  ) async {
    final progress = await openStep(tester, 'Full PLL');
    for (var i = 0; i < 12 && focusedText() != 'Ua'; i++) {
      await pressKey(tester, LogicalKeyboardKey.tab);
    }
    expect(focusedText(), 'Ua');
    await pressKey(tester, LogicalKeyboardKey.tab);
    await pressKey(tester, LogicalKeyboardKey.enter);
    expect(progress.statusOf('pll-ua'), CaseStatus.learning);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await pressKey(tester, LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await pressKey(tester, LogicalKeyboardKey.enter);
    expect(openPage(tester), 'Ua perm');
    for (var i = 0; i < 30 && focusedText() != 'Next: Ub perm'; i++) {
      await pressKey(tester, LogicalKeyboardKey.tab);
    }
    // The focus stays on the button, so Enter keeps going.
    await pressKey(tester, LogicalKeyboardKey.enter);
    await pressKey(tester, LogicalKeyboardKey.enter);
    expect(openPage(tester), 'Aa perm');
  });

  testWidgets('a screen reader hears the case, its status and what it does', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openStep(tester, 'F2L');
    expect(find.bySemanticsLabel('White up 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Status of White up 1: New'), findsOneWidget);
    semantics.dispose();
  });

  group('everything fits a small phone with large text', () {
    const small = Size(320, 568);

    testWidgets('the Learn page', (tester) async {
      await openShell(tester, small, textScale: 1.6);
      await scrollTo(tester, find.text('Full OLL'));
    });

    for (final step in ['2-look OLL and PLL', 'Full PLL', 'F2L', 'Full OLL']) {
      testWidgets(step, (tester) async {
        await openStep(tester, step, size: small, textScale: 1.6);
        await scrollTo(tester, find.text('Select all'));
        await tester.tap(find.text('Select all').first);
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
      });
    }

    testWidgets('a case, with the alg editor open', (tester) async {
      await openCase(tester, 'Full PLL', 'Gd', size: small, textScale: 1.6);
      await tapText(tester, 'Add your own alg');
      await scrollTo(tester, find.text('Save alg'));
    });
  });
}

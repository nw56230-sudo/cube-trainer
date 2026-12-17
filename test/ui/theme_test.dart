import 'dart:math';

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/ui/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// How colourful a colour is: 0 is grey, 1 is a pure bright colour.
double colourfulness(Color c) =>
    max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
  return max(x, y) / min(x, y);
}

void main() {
  final theme = darkTheme();
  final colors = theme.colorScheme;

  test('cube stickers are the only bright colours', () {
    final interface = {
      'primary': colors.primary,
      'onPrimary': colors.onPrimary,
      'primaryContainer': colors.primaryContainer,
      'onPrimaryContainer': colors.onPrimaryContainer,
      'secondary': colors.secondary,
      'secondaryContainer': colors.secondaryContainer,
      'onSecondaryContainer': colors.onSecondaryContainer,
      'tertiary': colors.tertiary,
      'tertiaryContainer': colors.tertiaryContainer,
      'error': colors.error,
      'errorContainer': colors.errorContainer,
      'surface': colors.surface,
      'surfaceTint': colors.surfaceTint,
      'surfaceContainerLowest': colors.surfaceContainerLowest,
      'surfaceContainerLow': colors.surfaceContainerLow,
      'surfaceContainer': colors.surfaceContainer,
      'surfaceContainerHigh': colors.surfaceContainerHigh,
      'surfaceContainerHighest': colors.surfaceContainerHighest,
      'onSurface': colors.onSurface,
      'onSurfaceVariant': colors.onSurfaceVariant,
      'outline': colors.outline,
      'outlineVariant': colors.outlineVariant,
      'inversePrimary': colors.inversePrimary,
    };
    for (final MapEntry(key: name, value: color) in interface.entries) {
      expect(colourfulness(color), lessThan(.3), reason: name);
    }
    for (final face in Face.values.where((f) => f != Face.d)) {
      expect(
        colourfulness(stickerColor(face)),
        greaterThan(.6),
        reason: '$face',
      );
    }
    expect(stickerColor(Face.d).computeLuminance(), greaterThan(.9));
    expect(colourfulness(hiddenSticker), lessThan(.3));
  });

  test('text is easy to read on everything it sits on', () {
    for (final background in [
      colors.surface,
      colors.surfaceContainerLowest,
      colors.surfaceContainerLow,
      colors.secondaryContainer,
    ]) {
      expect(contrast(colors.onSurface, background), greaterThan(7));
      expect(contrast(colors.onSurfaceVariant, background), greaterThan(4.5));
      expect(contrast(colors.error, background), greaterThan(4.5));
    }
    expect(contrast(colors.onPrimary, colors.primary), greaterThan(7));
  });

  test('Inter in two weights, and nothing smaller than 13', () {
    final t = theme.textTheme;
    for (final style in [
      t.displayLarge, t.displayMedium, t.displaySmall, //
      t.headlineLarge, t.headlineMedium, t.headlineSmall,
      t.titleLarge, t.titleMedium, t.titleSmall,
      t.bodyLarge, t.bodyMedium, t.bodySmall,
      t.labelLarge, t.labelMedium, t.labelSmall,
    ]) {
      expect(style!.fontFamily, 'Inter');
      expect(style.fontSize, greaterThanOrEqualTo(13));
      expect([FontWeight.w400, FontWeight.w600], contains(style.fontWeight));
    }
  });

  testWidgets('buttons are big enough to hit, on desktop too', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme(),
        home: Center(
          child: FilledButton(onPressed: () {}, child: const Text('Go')),
        ),
      ),
    );
    expect(tester.getSize(find.byType(FilledButton)).height, 52);
  }, variant: TargetPlatformVariant.all());
}

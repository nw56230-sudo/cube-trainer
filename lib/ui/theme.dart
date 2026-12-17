/// The look of the app: a dark, quiet mat with the cube as the only coloured
/// thing on it. Interface colours stay greyed out on purpose (a test checks
/// this); if something needs attention, use size, weight or shape instead.
library;

import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';

const _mat = Color(0xFF0F172A);
const _matDeep = Color(0xFF0B1120); // tabs and other edges
const _raised = Color(0xFF1B2539); // cards, tiles
const _selected = Color(0xFF2A3650);
const _line = Color(0xFF334155);
const _border = Color(0xFF64748B); // borders you need to see to use something
const _text = Color(0xFFE2E8F0);
const _textQuiet = Color(0xFFA3B0C4);
const _accent = Color(0xFFA9B3D6); // indigo, greyed
const _error = Color(0xFFE8A9A4);

/// Spacing steps. Small inside a group, large between groups.
abstract final class Gap {
  static const double xs = 4, s = 8, m = 16, l = 24, xl = 40;
}

/// The widest the content gets; the window may be wider.
const double contentWidth = 720;

/// Sticker colours with yellow on top and green in front.
Color stickerColor(Face face) => switch (face) {
  Face.u => const Color(0xFFFFD60A),
  Face.d => const Color(0xFFF4F6FA),
  Face.f => const Color(0xFF17B26A),
  Face.b => const Color(0xFF2F7BFF),
  Face.r => const Color(0xFFFF8A1F),
  Face.l => const Color(0xFFE5383B),
};

/// A sticker whose colour does not matter for the case.
const Color hiddenSticker = Color(0xFF46536A);

/// The black plastic between the stickers.
const Color cubeBody = Color(0xFF04070D);

/// For algorithms: large, with clear gaps between the moves.
TextStyle algStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium!
        .copyWith(fontWeight: FontWeight.w400, wordSpacing: 4, height: 1.5);

ThemeData darkTheme() {
  const colors = ColorScheme(
    brightness: Brightness.dark,
    primary: _accent,
    onPrimary: _mat,
    secondary: _accent,
    onSecondary: _mat,
    secondaryContainer: _selected,
    onSecondaryContainer: _text,
    error: _error,
    onError: _mat,
    surface: _mat,
    onSurface: _text,
    onSurfaceVariant: _textQuiet,
    surfaceContainerLowest: _matDeep,
    surfaceContainerLow: _raised,
    surfaceContainer: _raised,
    surfaceContainerHigh: _raised,
    surfaceContainerHighest: _selected,
    outline: _border,
    outlineVariant: _line,
    surfaceTint: _mat,
  );

  TextStyle text(double size, {bool bold = false, double height = 1.5}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        height: height,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        letterSpacing: size > 24 ? -size / 60 : 0,
        color: _text,
      );
  // Five sizes, each about 1.2 times the one before, plus one for the timer.
  final small = text(13, height: 1.4);
  final body = text(16);
  final timer = text(
    72,
    bold: true,
    height: 1.1,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  final textTheme = TextTheme(
    displayLarge: timer,
    displayMedium: timer,
    displaySmall: timer,
    headlineLarge: text(28, bold: true, height: 1.25),
    headlineMedium: text(28, bold: true, height: 1.25),
    headlineSmall: text(23, bold: true, height: 1.3),
    titleLarge: text(23, bold: true, height: 1.3),
    titleMedium: text(19, bold: true, height: 1.4),
    titleSmall: text(16, bold: true),
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: small,
    labelLarge: text(16, bold: true),
    labelMedium: small,
    labelSmall: small,
  );

  // Big targets, and a focus ring you can see when using the keyboard.
  final button = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: Gap.l),
    ),
    shape: WidgetStateProperty.resolveWith(
      (states) => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: states.contains(WidgetState.focused)
            ? const BorderSide(
                color: _text,
                width: 2,
                strokeAlign: BorderSide.strokeAlignOutside,
              )
            : BorderSide.none,
      ),
    ),
  );

  return ThemeData(
    colorScheme: colors,
    fontFamily: 'Inter',
    textTheme: textTheme,
    // Flutter makes controls smaller on desktop; keep the large targets.
    visualDensity: VisualDensity.standard,
    // iPhones keep their own transition, with swiping back.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.linux: _QuickFade(),
        TargetPlatform.windows: _QuickFade(),
      },
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: textTheme.titleMedium,
      subtitleTextStyle: body.copyWith(color: _textQuiet),
    ),
    focusColor: _accent.withValues(alpha: .28),
    hoverColor: _accent.withValues(alpha: .08),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const BorderSide(color: _text, width: 2)
              : BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? _line
                      : _border,
                ),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? _border : _text,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: Gap.s),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      margin: const EdgeInsets.symmetric(vertical: Gap.xs),
      elevation: 0,
      color: _raised,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: _mat,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleMedium,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: _matDeep,
      indicatorColor: _selected,
      selectedIconTheme: const IconThemeData(color: _text),
      unselectedIconTheme: const IconThemeData(color: _textQuiet),
      selectedLabelTextStyle: small.copyWith(fontWeight: FontWeight.w600),
      unselectedLabelTextStyle: small.copyWith(color: _textQuiet),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: _matDeep,
      indicatorColor: _selected,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? _text : _textQuiet,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? small.copyWith(fontWeight: FontWeight.w600)
            : small.copyWith(color: _textQuiet),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: _selected,
      contentTextStyle: body,
      actionTextColor: _accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: _border),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _text, width: 2),
      ),
      labelStyle: body.copyWith(color: _textQuiet),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: _accent,
      linearTrackColor: _selected,
    ),
  );
}

/// A new page fades in. With "reduce motion" on, it is just there.
class _QuickFade extends PageTransitionsBuilder {
  const _QuickFade();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(opacity: animation, child: child);
}

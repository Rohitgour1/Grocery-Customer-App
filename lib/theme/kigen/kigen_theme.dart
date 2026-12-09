import 'package:flutter/material.dart';

import 'kigen_colors.dart';
import 'kigen_primitives.dart';
import 'kigen_semantic.dart';

/// Builds a [ThemeData] for [brightness] from the Kigen palette.
///
/// Does two things at once, and both matter:
///
/// 1. Attaches [KigenColors] as a theme extension, which is what makes
///    `context.colors` work.
/// 2. Fills Material's own [ColorScheme] from the same semantic layer, so
///    Flutter's built-in widgets (dialogs, pickers, ripples) and `context.colors`
///    never disagree about what the brand colour is.
///
/// Pure and portable — Flutter plus the Kigen layers, nothing else. The caller
/// decides [brightness] and supplies [primitives] from `/api/theme`.
///
/// Typography is deliberately not a parameter: `main.dart` merges the scale in
/// after this call, and that merge order is what keeps `height` null so line
/// boxes follow the font's own metrics.
final Map<String, ThemeData> _themeCache = {};

ThemeData buildKigenTheme(
  Brightness brightness, {
  KigenPrimitives primitives = KigenPrimitives.fallback,
}) {
  final String key = '${brightness.name}_${primitives.hashCode}';
  if (_themeCache.containsKey(key)) {
    return _themeCache[key]!;
  }

  final KigenColors colors = KigenColors.of(brightness, primitives);
  final KigenSemanticColors s = colors.semantic;

  final ThemeData theme = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    primaryColor: s.brandBackgroundDefault,
    scaffoldBackgroundColor: s.backgroundDefault,
    // Without this, `cardColor` defaults to `colorScheme.surface` — the page
    // background — and every Card goes invisible.
    cardColor: s.surfaceDefault,
    iconTheme: IconThemeData(color: s.foregroundPrimary),
    appBarTheme: AppBarTheme(
      backgroundColor: s.backgroundDefault,
      // Load-bearing: AppBar *action* icons otherwise default to
      // `colorScheme.onSurfaceVariant`, which nothing below pins, so they would
      // take a tint invented from the brand seed.
      foregroundColor: s.foregroundPrimary,
      iconTheme: IconThemeData(color: s.foregroundPrimary),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: s.brandBackgroundDefault,
      selectionHandleColor: s.brandBackgroundDefault,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return colors.component.toggleOnThumb;
        }
        return colors.component.toggleOffThumb;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return colors.component.toggleOnTrack;
        }
        return colors.component.toggleOffTrack;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    // fromSeed fills the long tail of Material roles the app never names; the
    // copyWith pins the handful it does, so those come from Figma rather than
    // from Material's tonal maths. Anything left unpinned is a colour Material
    // invented — fine for roles no screen reads, wrong for ones they do.
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: s.brandBackgroundDefault,
          brightness: brightness,
        ).copyWith(
          primary: s.brandBackgroundDefault,
          onPrimary: s.foregroundOnBrand,
          secondary: s.brandBackgroundDefault,
          onSecondary: s.foregroundOnBrand,
          error: s.statusErrorDefault,
          onError: s.statusErrorOnStatus,
          // `surface` stays on the page background, not `surfaceDefault`: it is
          // what M3 paints behind a Scaffold, and it has to agree with
          // `scaffoldBackgroundColor` above. Cards read `cardColor`.
          surface: s.backgroundDefault,
          onSurface: s.foregroundPrimary,
          surfaceBright: s.surfaceRaised,
          primaryContainer: s.brandBackgroundSubtle,
          outline: s.borderDefault,
        ),
    extensions: <ThemeExtension<dynamic>>[colors],
  );

  _themeCache[key] = theme;
  return theme;
}

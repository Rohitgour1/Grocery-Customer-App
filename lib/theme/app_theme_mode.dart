import 'dart:ui';

import 'package:project/helper/utils/labelKeys.dart';

/// The user's theme-mode choice: light or dark.
///
/// Single source of truth for mode handling — the persisted string, the
/// translated label and the dark-or-not decision all live on the enum.
enum AppThemeMode {
  light("Light", themeDisplayNamesLightLabel),
  dark("Dark", themeDisplayNamesDarkLabel);

  /// Value written to SharedPreferences (`SessionManager.appThemeName`).
  /// Matches the strings the app has always stored, so an update keeps the
  /// user's existing selection.
  final String storageValue;

  /// Translation key for the settings label.
  final String labelKey;

  const AppThemeMode(this.storageValue, this.labelKey);

  /// Parse a persisted value. Unknown, empty, or legacy ("System default")
  /// falls back to [light].
  static AppThemeMode fromStorage(String raw) => values.firstWhere(
    (mode) => mode.storageValue == raw,
    orElse: () => light,
  );

  /// Whether this mode renders dark right now.
  bool get isDark => this == AppThemeMode.dark;

  /// [isDark] as a [Brightness], for theme building.
  Brightness get brightness => isDark ? Brightness.dark : Brightness.light;
}

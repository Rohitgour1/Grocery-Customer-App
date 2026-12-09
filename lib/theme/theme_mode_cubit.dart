import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/helper/utils/generalImports.dart';

/// Owns the light/dark choice and its persistence.
///
/// The state *is* [AppThemeMode] — no wrapper class, because there is nothing
/// else to hold: the enum already carries the storage string, the label key and
/// the brightness, and a one-field state object would only add a hop. Compare
/// [ThemePaletteCubit], which does wrap, because it has a lifecycle (cache
/// warm-start, background refresh, timestamp) that the mode does not.
///
/// Storage is written *before* the emit so anything that reads
/// `Constant.session` during the resulting rebuild sees the new value rather
/// than the old one. Widgets should not read it at all, though: this is the
/// *chosen* mode, which changes on the frame the switch is tapped, while the
/// screen crossfades to it over [MaterialApp.themeAnimationDuration]. To draw
/// something that depends on light-vs-dark, read `context.isDarkMode` instead —
/// that follows the animation. This cubit is for the controls that set the
/// choice, and for `MaterialApp.themeMode` itself.
class ThemeModeCubit extends Cubit<AppThemeMode> {
  ThemeModeCubit() : super(_persisted);

  /// The choice as it is on disk. Also the initial state — constructed lazily
  /// by `BlocProvider`, which is what keeps this off the path before
  /// `Constant.session` is assigned in `MyApp.build`.
  static AppThemeMode get _persisted => AppThemeMode.fromStorage(
    Constant.session.getData(SessionManager.appThemeName),
  );

  /// Whether the *chosen* mode is dark — the switch's value. Not what is on
  /// screen mid-crossfade; see the note above.
  bool get isDark => state.isDark;

  /// Sets the mode and persists it. No-op when already on [mode].
  void setThemeMode(AppThemeMode mode) {
    if (state == mode) return;
    Constant.session.setData(
      SessionManager.appThemeName,
      mode.storageValue,
      false,
    );
    emit(mode);
  }

  /// Flips between light and dark.
  void toggleTheme() =>
      setThemeMode(state.isDark ? AppThemeMode.light : AppThemeMode.dark);

  /// Re-reads the persisted choice, for when something outside this cubit wrote
  /// it. Emitting an unchanged mode is already a no-op in `Cubit`, so a call
  /// that finds nothing new costs nothing.
  void reload() => emit(_persisted);
}

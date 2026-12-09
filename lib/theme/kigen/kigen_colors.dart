import 'package:flutter/material.dart';

import 'kigen_primitives.dart';
import 'kigen_semantic.dart';
import 'kigen_component.dart';
import 'kigen_svg.dart';

/// The Kigen colour system as a [ThemeExtension], so every widget can read it
/// off the ambient theme: `Theme.of(context).extension<KigenColors>()`, or the
/// shorthand `context.colors`.
///
/// It bundles the three Figma layers — [primitives] (raw palette), [semantic]
/// (roles per mode) and [component] (per-widget tokens). New UI should reach for
/// [semantic] first (e.g. `context.colors.brandBackgroundDefault`) and
/// drop to [component] when building a control Figma models explicitly (button,
/// form field, toast, checkbox, radio, toggle).
///
/// Backend note: [primitives] currently comes from [KigenPrimitives.fallback]
/// (Figma default, brand #FF9900). When the `/api/theme` endpoint lands, build a
/// [KigenPrimitives] from the admin palette and pass it to [of] — the semantic
/// and component layers reflow with zero changes at call sites.
@immutable
class KigenColors extends ThemeExtension<KigenColors> {
  final KigenPrimitives primitives;
  final KigenSemanticColors semantic;
  final KigenComponentColors component;

  const KigenColors({
    required this.primitives,
    required this.semantic,
    required this.component,
  });

  /// Light-mode Kigen colours for the given [primitives] (defaults to the
  /// hardcoded fallback palette until the backend supplies one).
  factory KigenColors.light([
    KigenPrimitives primitives = KigenPrimitives.fallback,
  ]) {
    final semantic = KigenSemanticColors.light(primitives);
    return KigenColors(
      primitives: primitives,
      semantic: semantic,
      component: KigenComponentColors.from(semantic),
    );
  }

  /// Dark-mode Kigen colours for the given [primitives].
  factory KigenColors.dark([
    KigenPrimitives primitives = KigenPrimitives.fallback,
  ]) {
    final semantic = KigenSemanticColors.dark(primitives);
    return KigenColors(
      primitives: primitives,
      semantic: semantic,
      component: KigenComponentColors.from(semantic),
    );
  }

  /// Kigen colours for [brightness]. Single entry point for wiring into a theme.
  factory KigenColors.of(
    Brightness brightness, [
    KigenPrimitives primitives = KigenPrimitives.fallback,
  ]) => brightness == Brightness.dark
      ? KigenColors.dark(primitives)
      : KigenColors.light(primitives);

  @override
  KigenColors copyWith({
    KigenPrimitives? primitives,
    KigenSemanticColors? semantic,
    KigenComponentColors? component,
  }) => KigenColors(
    primitives: primitives ?? this.primitives,
    semantic: semantic ?? this.semantic,
    component: component ?? this.component,
  );


  /// Repaints the brand ramp baked into multi-colour SVG assets — logos, filled
  /// nav glyphs, onboarding illustrations. Pass it to any `SvgPicture`; single
  /// colour glyphs tinted through `defaultImg(iconColor:)` do not need it, but
  /// passing it anyway costs nothing and keeps one cache entry per asset.
  ///
  /// A getter, not a stored field, because [KigenColors] has a const
  /// constructor. The instance is cheap and compares by [primitives], which is
  /// what the flutter_svg picture cache keys on.
  KigenSvgColorMapper get svgMapper => KigenSvgColorMapper(primitives);

  // ── Semantic shorthands ─────────────────────────────────────────────────
  //
  // `context.colors.foregroundPrimary` rather than
  // `context.colors.semantic.foregroundPrimary`. The semantic layer is what
  // screen code reads almost without exception, so naming it at every call
  // site costs eight characters and says nothing — whereas [component] and
  // [primitives] keep their hop precisely because reaching for them is the
  // unusual move, and the reader should see that.
  //
  // Forwarders, not a flattened copy: [semantic] stays the single definition,
  // and both spellings resolve to the same field.

  // brand
  Color get brandBackgroundDefault => semantic.brandBackgroundDefault;
  Color get brandBackgroundHover => semantic.brandBackgroundHover;
  Color get brandBackgroundPressed => semantic.brandBackgroundPressed;
  Color get brandBackgroundSubtle => semantic.brandBackgroundSubtle;
  Color get brandBackgroundMuted => semantic.brandBackgroundMuted;
  Color get brandForegroundDefault => semantic.brandForegroundDefault;
  Color get brandForegroundHover => semantic.brandForegroundHover;
  Color get brandForegroundPressed => semantic.brandForegroundPressed;
  Color get brandForegroundOnBrand => semantic.brandForegroundOnBrand;
  Color get brandForegroundInverse => semantic.brandForegroundInverse;
  Color get brandBorderDefault => semantic.brandBorderDefault;
  Color get brandBorderHover => semantic.brandBorderHover;
  Color get brandBorderPressed => semantic.brandBorderPressed;

  // background
  Color get backgroundDefault => semantic.backgroundDefault;
  Color get backgroundSubtle => semantic.backgroundSubtle;
  Color get backgroundMuted => semantic.backgroundMuted;
  Color get backgroundInverse => semantic.backgroundInverse;

  // surface
  Color get surfaceDefault => semantic.surfaceDefault;
  Color get surfaceSubtle => semantic.surfaceSubtle;
  Color get surfaceRaised => semantic.surfaceRaised;
  Color get surfaceSunken => semantic.surfaceSunken;
  Color get surfaceHover => semantic.surfaceHover;
  Color get surfacePressed => semantic.surfacePressed;
  Color get surfaceSelected => semantic.surfaceSelected;
  Color get surfaceDisabled => semantic.surfaceDisabled;
  Color get surfaceInverse => semantic.surfaceInverse;

  // foreground
  Color get foregroundPrimary => semantic.foregroundPrimary;
  Color get foregroundSecondary => semantic.foregroundSecondary;
  Color get foregroundTertiary => semantic.foregroundTertiary;
  Color get foregroundPlaceholder => semantic.foregroundPlaceholder;
  Color get foregroundDisabled => semantic.foregroundDisabled;
  Color get foregroundInverse => semantic.foregroundInverse;
  Color get foregroundOnBrand => semantic.foregroundOnBrand;

  // border
  Color get borderDefault => semantic.borderDefault;
  Color get borderSubtle => semantic.borderSubtle;
  Color get borderStrong => semantic.borderStrong;
  Color get borderHover => semantic.borderHover;
  Color get borderSelected => semantic.borderSelected;
  Color get borderDisabled => semantic.borderDisabled;
  Color get borderInverse => semantic.borderInverse;

  // status
  Color get statusSuccessDefault => semantic.statusSuccessDefault;
  Color get statusSuccessForeground => semantic.statusSuccessForeground;
  Color get statusSuccessBackground => semantic.statusSuccessBackground;
  Color get statusSuccessBorder => semantic.statusSuccessBorder;
  Color get statusSuccessOnStatus => semantic.statusSuccessOnStatus;
  Color get statusErrorDefault => semantic.statusErrorDefault;
  Color get statusErrorForeground => semantic.statusErrorForeground;
  Color get statusErrorBackground => semantic.statusErrorBackground;
  Color get statusErrorBorder => semantic.statusErrorBorder;
  Color get statusErrorOnStatus => semantic.statusErrorOnStatus;
  Color get statusWarningDefault => semantic.statusWarningDefault;
  Color get statusWarningForeground => semantic.statusWarningForeground;
  Color get statusWarningBackground => semantic.statusWarningBackground;
  Color get statusWarningBorder => semantic.statusWarningBorder;
  Color get statusWarningOnStatus => semantic.statusWarningOnStatus;
  Color get statusInformationDefault => semantic.statusInformationDefault;
  Color get statusInformationForeground => semantic.statusInformationForeground;
  Color get statusInformationBackground => semantic.statusInformationBackground;
  Color get statusInformationBorder => semantic.statusInformationBorder;
  Color get statusInformationOnStatus => semantic.statusInformationOnStatus;

  /// Smoothly interpolate semantic and component colors during theme transitions.
  @override
  KigenColors lerp(ThemeExtension<KigenColors>? other, double t) {
    if (other is! KigenColors) return this;
    final lerpedSemantic = KigenSemanticColors.lerp(
      semantic,
      other.semantic,
      t,
    );
    return KigenColors(
      primitives: t < 0.5 ? primitives : other.primitives,
      semantic: lerpedSemantic,
      component: KigenComponentColors.from(lerpedSemantic),
    );
  }
}

/// `context.colors` — the ambient Kigen colours. Throws if the extension was not
/// installed on the theme (it is wired in `main.dart`); that is intentional, a
/// missing extension is a setup bug, not something to silently fall back from.
extension KigenColorsX on BuildContext {
  KigenColors get colors => Theme.of(this).extension<KigenColors>()!;

  /// Whether the theme *currently on screen* is dark.
  ///
  /// Not the same thing as the persisted choice (`Constant.session.isDark`),
  /// and the difference is visible: a mode switch crossfades the theme over
  /// [MaterialApp.themeAnimationDuration], while the stored flag changes on the
  /// frame the switch is tapped. Anything that picks between two discrete
  /// values — an asset path, a hex from the API, a system-bar style — must read
  /// this, or it lands early and pops out of the fade on its own.
  ///
  /// `ThemeData.lerp` flips `brightness` at t = 0.5, the same midpoint
  /// [KigenColors.lerp] swaps [primitives] on, so every discrete swap in the
  /// app happens on one frame together.
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

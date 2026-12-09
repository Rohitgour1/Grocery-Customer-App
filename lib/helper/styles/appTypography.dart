import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Type scale from Figma "eMarket App UI" > Typography - App (node 6:262),
/// "Baseline" set. Sizes and weights are copied verbatim and match all 15 of
/// the design's styles.
///
/// Line heights are Material 3's, not Figma's — Figma specifies Auto, the app
/// renders M3 by choice. They are written out rather than left null because
/// call sites read these slots directly as `AppTypography.<slot>`: a null
/// `height` falls through to the ambient DefaultTextStyle, so every slot from
/// displayLarge down would share bodyMedium's 1.43. Expressed as
/// lineHeight/fontSize so both numbers stay readable; matches
/// [Typography.englishLike] slot for slot.
///
/// Letter-spacing is never named here or at call sites — it is whatever the
/// ambient default supplies. Note that for `AppTypography.<slot>` that default
/// is bodyMedium's 0.25 rather than the slot's own, since the null resolves
/// against DefaultTextStyle; `Theme.of(context).textTheme.<slot>` gets M3's
/// per-slot value instead. The two accessors therefore agree on height but not
/// on tracking.
///
/// For Figma's zero tracking and Auto line height, drop `height` here AND pass
/// this scale as the theme's `typography` geometry in main.dart — without the
/// second half, [ThemeData.localize] merges M3's values back underneath.
///
/// Slots carry no color — color comes from the theme's ColorScheme.
class AppTypography {
  const AppTypography._();

  /// Single source of truth for the brand family. Must match a family name in
  /// the Google Fonts catalog — it is resolved by string at runtime, so a typo
  /// throws instead of failing to compile.
  static const String fontFamily = 'Outfit';

  /// Brand-family [TextStyle] for one-off text that has no matching scale slot.
  /// Prefer a scale slot wherever one fits.
  static TextStyle font({
    TextStyle? textStyle,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? wordSpacing,
    double? height,
    List<Shadow>? shadows,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
  }) {
    return GoogleFonts.getFont(
      fontFamily,
      textStyle: textStyle,
      color: color,
      backgroundColor: backgroundColor,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      height: height,
      shadows: shadows,
      decoration: decoration,
      decorationColor: decorationColor,
      decorationStyle: decorationStyle,
      decorationThickness: decorationThickness,
    );
  }

  static final TextTheme _scale = TextTheme(
    displayLarge: font(
      fontSize: 57,
      height: 64 / 57,
      fontWeight: FontWeight.w800,
    ),
    displayMedium: font(
      fontSize: 45,
      height: 52 / 45,
      fontWeight: FontWeight.w800,
    ),
    displaySmall: font(
      fontSize: 36,
      height: 44 / 36,
      fontWeight: FontWeight.w800,
    ),
    headlineLarge: font(
      fontSize: 32,
      height: 40 / 32,
      fontWeight: FontWeight.w800,
    ),
    headlineMedium: font(
      fontSize: 28,
      height: 36 / 28,
      fontWeight: FontWeight.w800,
    ),
    headlineSmall: font(
      fontSize: 24,
      height: 32 / 24,
      fontWeight: FontWeight.w800,
    ),
    titleLarge: font(
      fontSize: 22,
      height: 28 / 22,
      fontWeight: FontWeight.w800,
    ),
    titleMedium: font(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: font(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w700,
    ),
    bodyLarge: font(fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w500),
    bodyMedium: font(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w400,
    ),
    bodySmall: font(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500),
    labelLarge: font(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w500,
    ),
    labelMedium: font(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w500,
    ),
    labelSmall: font(
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w600,
    ),
  );

  static TextTheme get textTheme => _scale;

  // Figma carries 17 text styles; M3's TextTheme has 15 fields. These two
  // "prominent" labels are the leftovers — same size as the label they shadow,
  // heavier. They have no TextTheme slot, so they live here and must be named
  // explicitly at the call site.
  static final TextStyle labelLargeProminent = font(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w800,
  );
  static final TextStyle labelMediumProminent = font(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
  );

  // Context-free slot accessors, for the many call sites that build styles
  // outside a build method. Inside one, `Theme.of(context).textTheme.<slot>`
  // is equivalent and preferred.
  static TextStyle get displayLarge => _scale.displayLarge!;
  static TextStyle get displayMedium => _scale.displayMedium!;
  static TextStyle get displaySmall => _scale.displaySmall!;
  static TextStyle get headlineLarge => _scale.headlineLarge!;
  static TextStyle get headlineMedium => _scale.headlineMedium!;
  static TextStyle get headlineSmall => _scale.headlineSmall!;
  static TextStyle get titleLarge => _scale.titleLarge!;
  static TextStyle get titleMedium => _scale.titleMedium!;
  static TextStyle get titleSmall => _scale.titleSmall!;
  static TextStyle get bodyLarge => _scale.bodyLarge!;
  static TextStyle get bodyMedium => _scale.bodyMedium!;
  static TextStyle get bodySmall => _scale.bodySmall!;
  static TextStyle get labelLarge => _scale.labelLarge!;
  static TextStyle get labelMedium => _scale.labelMedium!;
  static TextStyle get labelSmall => _scale.labelSmall!;
}

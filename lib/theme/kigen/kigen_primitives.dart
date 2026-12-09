// GENERATED — do not edit by hand.
// Source: design/tokens/kigen/design-tokens-2026-07-20.json (Figma export 2026-07-20).
// Regenerate: python3 tool/gen_kigen.py. Values are verbatim from Figma.

import 'package:flutter/material.dart';

/// Layer 1 — primitive palette: 6 hue scales x 11 stops (50-950), the raw hex an
/// admin picks. Nothing here is mode-aware; light/dark selection happens in the
/// semantic layer. [fallback] is the Figma default (brand #FF9900), used until
/// `/api/theme` answers; [fromApiMaps] builds an instance from the admin palette
/// and everything downstream follows.
@immutable
class KigenPrimitives {
  final Color primary50;
  final Color primary100;
  final Color primary200;
  final Color primary300;
  final Color primary400;
  final Color primary500;
  final Color primary600;
  final Color primary700;
  final Color primary800;
  final Color primary900;
  final Color primary950;
  final Color neutral50;
  final Color neutral100;
  final Color neutral200;
  final Color neutral300;
  final Color neutral400;
  final Color neutral500;
  final Color neutral600;
  final Color neutral700;
  final Color neutral800;
  final Color neutral900;
  final Color neutral950;
  final Color success50;
  final Color success100;
  final Color success200;
  final Color success300;
  final Color success400;
  final Color success500;
  final Color success600;
  final Color success700;
  final Color success800;
  final Color success900;
  final Color success950;
  final Color error50;
  final Color error100;
  final Color error200;
  final Color error300;
  final Color error400;
  final Color error500;
  final Color error600;
  final Color error700;
  final Color error800;
  final Color error900;
  final Color error950;
  final Color warning50;
  final Color warning100;
  final Color warning200;
  final Color warning300;
  final Color warning400;
  final Color warning500;
  final Color warning600;
  final Color warning700;
  final Color warning800;
  final Color warning900;
  final Color warning950;
  final Color information50;
  final Color information100;
  final Color information200;
  final Color information300;
  final Color information400;
  final Color information500;
  final Color information600;
  final Color information700;
  final Color information800;
  final Color information900;
  final Color information950;

  const KigenPrimitives({
    required this.primary50,
    required this.primary100,
    required this.primary200,
    required this.primary300,
    required this.primary400,
    required this.primary500,
    required this.primary600,
    required this.primary700,
    required this.primary800,
    required this.primary900,
    required this.primary950,
    required this.neutral50,
    required this.neutral100,
    required this.neutral200,
    required this.neutral300,
    required this.neutral400,
    required this.neutral500,
    required this.neutral600,
    required this.neutral700,
    required this.neutral800,
    required this.neutral900,
    required this.neutral950,
    required this.success50,
    required this.success100,
    required this.success200,
    required this.success300,
    required this.success400,
    required this.success500,
    required this.success600,
    required this.success700,
    required this.success800,
    required this.success900,
    required this.success950,
    required this.error50,
    required this.error100,
    required this.error200,
    required this.error300,
    required this.error400,
    required this.error500,
    required this.error600,
    required this.error700,
    required this.error800,
    required this.error900,
    required this.error950,
    required this.warning50,
    required this.warning100,
    required this.warning200,
    required this.warning300,
    required this.warning400,
    required this.warning500,
    required this.warning600,
    required this.warning700,
    required this.warning800,
    required this.warning900,
    required this.warning950,
    required this.information50,
    required this.information100,
    required this.information200,
    required this.information300,
    required this.information400,
    required this.information500,
    required this.information600,
    required this.information700,
    required this.information800,
    required this.information900,
    required this.information950,
  });

  /// `#RRGGBB` (or `RRGGBB`) → opaque [Color]. Trims a leading `#`/whitespace.
  static Color _hex(String h) =>
      Color(int.parse('FF${h.replaceAll('#', '').trim()}', radix: 16));

  /// Build one module's primitive ramp from the `/api/theme` colour maps. Each
  /// map is `{"50": "#..", .. "950": "#.."}`; all 11 stops must be present.
  /// The API names the status ramps `warn`/`info`; they land on
  /// warning/information.
  ///
  /// `primary` and `neutral` are per module and required — a module block
  /// missing a stop throws, so the caller can skip that module rather than
  /// paint it half wrong. The four status ramps are global: the API carries
  /// them in a single module block, so they are optional here and any stop the
  /// caller cannot supply falls back to the Figma default.
  factory KigenPrimitives.fromApiMaps({
    required Map<String, dynamic> primary,
    required Map<String, dynamic> neutral,
    Map<String, dynamic>? success,
    Map<String, dynamic>? error,
    Map<String, dynamic>? warn,
    Map<String, dynamic>? info,
  }) {
    Color req(Map<String, dynamic> m, String s) => _hex(m[s] as String);
    Color opt(Map<String, dynamic>? m, String s, Color fb) {
      final Object? v = m?[s];
      return v is String ? _hex(v) : fb;
    }

    return KigenPrimitives(
      primary50: req(primary, '50'),
      primary100: req(primary, '100'),
      primary200: req(primary, '200'),
      primary300: req(primary, '300'),
      primary400: req(primary, '400'),
      primary500: req(primary, '500'),
      primary600: req(primary, '600'),
      primary700: req(primary, '700'),
      primary800: req(primary, '800'),
      primary900: req(primary, '900'),
      primary950: req(primary, '950'),
      neutral50: req(neutral, '50'),
      neutral100: req(neutral, '100'),
      neutral200: req(neutral, '200'),
      neutral300: req(neutral, '300'),
      neutral400: req(neutral, '400'),
      neutral500: req(neutral, '500'),
      neutral600: req(neutral, '600'),
      neutral700: req(neutral, '700'),
      neutral800: req(neutral, '800'),
      neutral900: req(neutral, '900'),
      neutral950: req(neutral, '950'),
      success50: opt(success, '50', fallback.success50),
      success100: opt(success, '100', fallback.success100),
      success200: opt(success, '200', fallback.success200),
      success300: opt(success, '300', fallback.success300),
      success400: opt(success, '400', fallback.success400),
      success500: opt(success, '500', fallback.success500),
      success600: opt(success, '600', fallback.success600),
      success700: opt(success, '700', fallback.success700),
      success800: opt(success, '800', fallback.success800),
      success900: opt(success, '900', fallback.success900),
      success950: opt(success, '950', fallback.success950),
      error50: opt(error, '50', fallback.error50),
      error100: opt(error, '100', fallback.error100),
      error200: opt(error, '200', fallback.error200),
      error300: opt(error, '300', fallback.error300),
      error400: opt(error, '400', fallback.error400),
      error500: opt(error, '500', fallback.error500),
      error600: opt(error, '600', fallback.error600),
      error700: opt(error, '700', fallback.error700),
      error800: opt(error, '800', fallback.error800),
      error900: opt(error, '900', fallback.error900),
      error950: opt(error, '950', fallback.error950),
      warning50: opt(warn, '50', fallback.warning50),
      warning100: opt(warn, '100', fallback.warning100),
      warning200: opt(warn, '200', fallback.warning200),
      warning300: opt(warn, '300', fallback.warning300),
      warning400: opt(warn, '400', fallback.warning400),
      warning500: opt(warn, '500', fallback.warning500),
      warning600: opt(warn, '600', fallback.warning600),
      warning700: opt(warn, '700', fallback.warning700),
      warning800: opt(warn, '800', fallback.warning800),
      warning900: opt(warn, '900', fallback.warning900),
      warning950: opt(warn, '950', fallback.warning950),
      information50: opt(info, '50', fallback.information50),
      information100: opt(info, '100', fallback.information100),
      information200: opt(info, '200', fallback.information200),
      information300: opt(info, '300', fallback.information300),
      information400: opt(info, '400', fallback.information400),
      information500: opt(info, '500', fallback.information500),
      information600: opt(info, '600', fallback.information600),
      information700: opt(info, '700', fallback.information700),
      information800: opt(info, '800', fallback.information800),
      information900: opt(info, '900', fallback.information900),
      information950: opt(info, '950', fallback.information950),
    );
  }

  /// This ramp with its 11 neutral stops replaced by [other]'s.
  ///
  /// The escape hatch for a seed that expands to a flat neutral — `#FFFFFF`
  /// comes back with stops 50-500 all white, so borders, dividers and chip
  /// fills paint white on white. Swapping in a usable neutral keeps the
  /// module's own brand primary and its status ramps.
  KigenPrimitives withNeutralOf(KigenPrimitives other) => KigenPrimitives(
    primary50: primary50,
    primary100: primary100,
    primary200: primary200,
    primary300: primary300,
    primary400: primary400,
    primary500: primary500,
    primary600: primary600,
    primary700: primary700,
    primary800: primary800,
    primary900: primary900,
    primary950: primary950,
    neutral50: other.neutral50,
    neutral100: other.neutral100,
    neutral200: other.neutral200,
    neutral300: other.neutral300,
    neutral400: other.neutral400,
    neutral500: other.neutral500,
    neutral600: other.neutral600,
    neutral700: other.neutral700,
    neutral800: other.neutral800,
    neutral900: other.neutral900,
    neutral950: other.neutral950,
    success50: success50,
    success100: success100,
    success200: success200,
    success300: success300,
    success400: success400,
    success500: success500,
    success600: success600,
    success700: success700,
    success800: success800,
    success900: success900,
    success950: success950,
    error50: error50,
    error100: error100,
    error200: error200,
    error300: error300,
    error400: error400,
    error500: error500,
    error600: error600,
    error700: error700,
    error800: error800,
    error900: error900,
    error950: error950,
    warning50: warning50,
    warning100: warning100,
    warning200: warning200,
    warning300: warning300,
    warning400: warning400,
    warning500: warning500,
    warning600: warning600,
    warning700: warning700,
    warning800: warning800,
    warning900: warning900,
    warning950: warning950,
    information50: information50,
    information100: information100,
    information200: information200,
    information300: information300,
    information400: information400,
    information500: information500,
    information600: information600,
    information700: information700,
    information800: information800,
    information900: information900,
    information950: information950,
  );

  /// Figma default palette. Brand = #FF9900.
  static const KigenPrimitives fallback = KigenPrimitives(
    // Primary
    primary50: Color(0xFFFFF5E5),
    primary100: Color(0xFFFFEBCC),
    primary200: Color(0xFFFFD699),
    primary300: Color(0xFFFFC266),
    primary400: Color(0xFFFFAD33),
    primary500: Color(0xFFFF9900),
    primary600: Color(0xFFCC7A00),
    primary700: Color(0xFF995C00),
    primary800: Color(0xFF663D00),
    primary900: Color(0xFF331F00),
    primary950: Color(0xFF190F00),
    // Neutral
    neutral50: Color(0xFFFFFFFF),
    neutral100: Color(0xFFF7F7F7),
    neutral200: Color(0xFFEBEBEB),
    neutral300: Color(0xFFD7D7D7),
    neutral400: Color(0xFFBBBBBB),
    neutral500: Color(0xFF9E9E9E),
    neutral600: Color(0xFF6F6F6F),
    neutral700: Color(0xFF414141),
    neutral800: Color(0xFF212121),
    neutral900: Color(0xFF0D0D0D),
    neutral950: Color(0xFF000000),
    // Success
    success50: Color(0xFFE9FBF2),
    success100: Color(0xFFD4F7E4),
    success200: Color(0xFFA8F0C9),
    success300: Color(0xFF7DE8AF),
    success400: Color(0xFF52E094),
    success500: Color(0xFF20B364),
    success600: Color(0xFF1FAD61),
    success700: Color(0xFF178249),
    success800: Color(0xFF0F5730),
    success900: Color(0xFF082B18),
    success950: Color(0xFF04160C),
    // Error
    error50: Color(0xFFFBEAEA),
    error100: Color(0xFFF7D4D5),
    error200: Color(0xFFEEAAAA),
    error300: Color(0xFFE67F80),
    error400: Color(0xFFDD5556),
    error500: Color(0xFFD63031),
    error600: Color(0xFFAA2223),
    error700: Color(0xFF80191A),
    error800: Color(0xFF551111),
    error900: Color(0xFF2B0809),
    error950: Color(0xFF150404),
    // Warning
    warning50: Color(0xFFFEF5E6),
    warning100: Color(0xFFFDECD3),
    warning200: Color(0xFFFCD7A1),
    warning300: Color(0xFFFAC475),
    warning400: Color(0xFFF9B149),
    warning500: Color(0xFFF79E1B),
    warning600: Color(0xFFD48107),
    warning700: Color(0xFF9E6006),
    warning800: Color(0xFF673F04),
    warning900: Color(0xFF362102),
    warning950: Color(0xFF190F01),
    // Information
    information50: Color(0xFFE7F4FE),
    information100: Color(0xFFCFE8FC),
    information200: Color(0xFF9ED1FA),
    information300: Color(0xFF6EBAF7),
    information400: Color(0xFF3DA3F5),
    information500: Color(0xFF2196F3),
    information600: Color(0xFF0A70C2),
    information700: Color(0xFF085491),
    information800: Color(0xFF053861),
    information900: Color(0xFF031C30),
    information950: Color(0xFF010E18),
  );

  /// All 66 stops in declaration order — the basis of [operator ==] and
  /// [hashCode].
  List<Object?> get _props => <Object?>[
    primary50,
    primary100,
    primary200,
    primary300,
    primary400,
    primary500,
    primary600,
    primary700,
    primary800,
    primary900,
    primary950,
    neutral50,
    neutral100,
    neutral200,
    neutral300,
    neutral400,
    neutral500,
    neutral600,
    neutral700,
    neutral800,
    neutral900,
    neutral950,
    success50,
    success100,
    success200,
    success300,
    success400,
    success500,
    success600,
    success700,
    success800,
    success900,
    success950,
    error50,
    error100,
    error200,
    error300,
    error400,
    error500,
    error600,
    error700,
    error800,
    error900,
    error950,
    warning50,
    warning100,
    warning200,
    warning300,
    warning400,
    warning500,
    warning600,
    warning700,
    warning800,
    warning900,
    warning950,
    information50,
    information100,
    information200,
    information300,
    information400,
    information500,
    information600,
    information700,
    information800,
    information900,
    information950,
  ];

  /// Value equality, and it is load-bearing rather than tidiness:
  /// `buildKigenTheme` keys its ThemeData cache on [hashCode], and
  /// `KigenSvgColorMapper` puts the ramp in flutter_svg's picture cache key.
  /// Identity would miss both caches every time a ramp is re-parsed.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! KigenPrimitives) return false;
    final List<Object?> a = _props;
    final List<Object?> b = other._props;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_props);
}

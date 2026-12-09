// GENERATED — do not edit by hand.
// Source: design/tokens/kigen/design-tokens-2026-07-20.json (Figma export 2026-07-20).
// Regenerate: python3 tool/gen_kigen.py. Values are verbatim from Figma.

import 'package:flutter/material.dart';

import 'kigen_primitives.dart';

/// Layer 2 — semantic roles. Each role reads one primitive stop, and which stop
/// differs by mode (that is the ONLY place mode lives). Built via [light]/[dark]
/// from a [KigenPrimitives], so swapping the palette reflows every role.
@immutable
class KigenSemanticColors {
  /// Primary actions, active controls, strong brand backgrounds
  final Color brandBackgroundDefault;

  /// Hover state for brand-colored interactive elements
  final Color brandBackgroundHover;

  /// Pressed, active, or tapped state
  final Color brandBackgroundPressed;

  /// Selected rows, selected menu items, subtle highlights
  final Color brandBackgroundSubtle;

  /// Low-emphasis brand backgrounds
  final Color brandBackgroundMuted;

  /// Brand-colored text, icons, links
  final Color brandForegroundDefault;

  /// Hover state for brand text and links
  final Color brandForegroundHover;

  /// Pressed state for brand text and links
  final Color brandForegroundPressed;

  /// Text, icons, and loaders on solid Primary backgrounds
  final Color brandForegroundOnBrand;

  /// Text, icons, and loaders on solid Primary backgrounds
  final Color brandForegroundInverse;

  /// Brand borders and active outlines
  final Color brandBorderDefault;

  /// Hover state for brand text and links
  final Color brandBorderHover;

  /// Pressed brand borders
  final Color brandBorderPressed;

  /// Main app screen and webpage background
  final Color backgroundDefault;

  /// Secondary sections and grouped page areas
  final Color backgroundSubtle;

  /// Stronger section separation
  final Color backgroundMuted;

  /// Intentionally inverted layout sections
  final Color backgroundInverse;

  /// Default cards, containers, panels
  final Color surfaceDefault;

  /// Low-emphasis containers
  final Color surfaceSubtle;

  /// Dialogs, dropdowns, menus, popovers
  final Color surfaceRaised;

  /// Recessed or inset areas
  final Color surfaceSunken;

  /// Hovered neutral elements
  final Color surfaceHover;

  /// Pressed or active neutral elements
  final Color surfacePressed;

  /// Selected rows, items, cards
  final Color surfaceSelected;

  /// Disabled containers and controls
  final Color surfaceDisabled;

  /// Inverse cards, menus, tooltips
  final Color surfaceInverse;

  /// Headings, primary text, high-emphasis icons
  final Color foregroundPrimary;

  /// Body text, secondary labels and icons
  final Color foregroundSecondary;

  /// Metadata, captions, supporting content
  final Color foregroundTertiary;

  /// Input placeholders and empty values
  final Color foregroundPlaceholder;

  /// Disabled text and icons
  final Color foregroundDisabled;

  /// Content placed on inverse surfaces
  final Color foregroundInverse;

  /// Content displayed on solid brand backgrounds
  final Color foregroundOnBrand;

  /// Inputs, cards, standard component borders
  final Color borderDefault;

  /// Light dividers and low-emphasis borders
  final Color borderSubtle;

  /// High-emphasis boundaries
  final Color borderStrong;

  /// Hovered neutral borders
  final Color borderHover;

  /// Selected and active component borders
  final Color borderSelected;

  /// Disabled component borders
  final Color borderDisabled;

  /// Disabled component borders
  final Color borderInverse;

  /// Main success color, icons, indicators
  final Color statusSuccessDefault;

  /// Success text
  final Color statusSuccessForeground;

  /// Success alerts, badges, banners
  final Color statusSuccessBackground;

  /// Success component border
  final Color statusSuccessBorder;

  /// Content on a solid success background
  final Color statusSuccessOnStatus;

  /// Main error color, icons, indicators
  final Color statusErrorDefault;

  /// Error and destructive text
  final Color statusErrorForeground;

  /// Error alerts, banners, badges
  final Color statusErrorBackground;

  /// Error component border
  final Color statusErrorBorder;

  /// Content on solid error backgrounds
  final Color statusErrorOnStatus;

  /// Main warning color and icons
  final Color statusWarningDefault;

  /// Warning text
  final Color statusWarningForeground;

  /// Warning alerts, banners, badges
  final Color statusWarningBackground;

  /// Warning component border
  final Color statusWarningBorder;

  /// Content on solid warning backgrounds
  final Color statusWarningOnStatus;

  /// Main information color and icons
  final Color statusInformationDefault;

  /// Informational text
  final Color statusInformationForeground;

  /// Information alerts, banners, badges
  final Color statusInformationBackground;

  /// Information component border
  final Color statusInformationBorder;

  /// Content on solid information backgrounds
  final Color statusInformationOnStatus;

  const KigenSemanticColors({
    required this.brandBackgroundDefault,
    required this.brandBackgroundHover,
    required this.brandBackgroundPressed,
    required this.brandBackgroundSubtle,
    required this.brandBackgroundMuted,
    required this.brandForegroundDefault,
    required this.brandForegroundHover,
    required this.brandForegroundPressed,
    required this.brandForegroundOnBrand,
    required this.brandForegroundInverse,
    required this.brandBorderDefault,
    required this.brandBorderHover,
    required this.brandBorderPressed,
    required this.backgroundDefault,
    required this.backgroundSubtle,
    required this.backgroundMuted,
    required this.backgroundInverse,
    required this.surfaceDefault,
    required this.surfaceSubtle,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.surfaceHover,
    required this.surfacePressed,
    required this.surfaceSelected,
    required this.surfaceDisabled,
    required this.surfaceInverse,
    required this.foregroundPrimary,
    required this.foregroundSecondary,
    required this.foregroundTertiary,
    required this.foregroundPlaceholder,
    required this.foregroundDisabled,
    required this.foregroundInverse,
    required this.foregroundOnBrand,
    required this.borderDefault,
    required this.borderSubtle,
    required this.borderStrong,
    required this.borderHover,
    required this.borderSelected,
    required this.borderDisabled,
    required this.borderInverse,
    required this.statusSuccessDefault,
    required this.statusSuccessForeground,
    required this.statusSuccessBackground,
    required this.statusSuccessBorder,
    required this.statusSuccessOnStatus,
    required this.statusErrorDefault,
    required this.statusErrorForeground,
    required this.statusErrorBackground,
    required this.statusErrorBorder,
    required this.statusErrorOnStatus,
    required this.statusWarningDefault,
    required this.statusWarningForeground,
    required this.statusWarningBackground,
    required this.statusWarningBorder,
    required this.statusWarningOnStatus,
    required this.statusInformationDefault,
    required this.statusInformationForeground,
    required this.statusInformationBackground,
    required this.statusInformationBorder,
    required this.statusInformationOnStatus,
  });

  factory KigenSemanticColors.light(KigenPrimitives p) => KigenSemanticColors(
    brandBackgroundDefault: p.primary500,
    brandBackgroundHover: p.primary600,
    brandBackgroundPressed: p.primary700,
    brandBackgroundSubtle: p.primary50,
    brandBackgroundMuted: p.primary100,
    brandForegroundDefault: p.primary500,
    brandForegroundHover: p.primary600,
    brandForegroundPressed: p.primary700,
    brandForegroundOnBrand: p.primary950,
    brandForegroundInverse: p.neutral50,
    brandBorderDefault: p.primary500,
    brandBorderHover: p.primary600,
    brandBorderPressed: p.primary700,
    backgroundDefault: p.neutral50,
    backgroundSubtle: p.neutral100,
    backgroundMuted: p.neutral200,
    backgroundInverse: p.neutral900,
    surfaceDefault: p.neutral50,
    surfaceSubtle: p.neutral100,
    surfaceRaised: p.neutral50,
    surfaceSunken: p.neutral100,
    surfaceHover: p.neutral100,
    surfacePressed: p.neutral200,
    surfaceSelected: p.neutral50,
    surfaceDisabled: p.neutral100,
    surfaceInverse: p.neutral900,
    foregroundPrimary: p.neutral900,
    foregroundSecondary: p.neutral700,
    foregroundTertiary: p.neutral600,
    foregroundPlaceholder: p.neutral500,
    foregroundDisabled: p.neutral400,
    foregroundInverse: p.neutral50,
    foregroundOnBrand: p.neutral950,
    borderDefault: p.neutral300,
    borderSubtle: p.neutral200,
    borderStrong: p.neutral500,
    borderHover: p.neutral500,
    borderSelected: p.neutral500,
    borderDisabled: p.neutral200,
    borderInverse: p.neutral700,
    statusSuccessDefault: p.success500,
    statusSuccessForeground: p.success600,
    statusSuccessBackground: p.success50,
    statusSuccessBorder: p.success200,
    statusSuccessOnStatus: p.neutral50,
    statusErrorDefault: p.error500,
    statusErrorForeground: p.error600,
    statusErrorBackground: p.error50,
    statusErrorBorder: p.error200,
    statusErrorOnStatus: p.neutral50,
    statusWarningDefault: p.warning500,
    statusWarningForeground: p.warning600,
    statusWarningBackground: p.warning50,
    statusWarningBorder: p.warning200,
    statusWarningOnStatus: p.neutral950,
    statusInformationDefault: p.information500,
    statusInformationForeground: p.information600,
    statusInformationBackground: p.information50,
    statusInformationBorder: p.information200,
    statusInformationOnStatus: p.neutral50,
  );

  factory KigenSemanticColors.dark(KigenPrimitives p) => KigenSemanticColors(
    brandBackgroundDefault: p.primary400,
    brandBackgroundHover: p.primary300,
    brandBackgroundPressed: p.primary200,
    brandBackgroundSubtle: p.primary900,
    brandBackgroundMuted: p.primary800,
    brandForegroundDefault: p.primary400,
    brandForegroundHover: p.primary300,
    brandForegroundPressed: p.primary200,
    brandForegroundOnBrand: p.primary950,
    brandForegroundInverse: p.neutral900,
    brandBorderDefault: p.primary400,
    brandBorderHover: p.primary300,
    brandBorderPressed: p.primary200,
    backgroundDefault: p.neutral950,
    backgroundSubtle: p.neutral950,
    backgroundMuted: p.neutral800,
    backgroundInverse: p.neutral50,
    surfaceDefault: p.neutral900,
    surfaceSubtle: p.neutral800,
    surfaceRaised: p.neutral800,
    surfaceSunken: p.neutral950,
    surfaceHover: p.neutral800,
    surfacePressed: p.neutral700,
    surfaceSelected: p.neutral900,
    surfaceDisabled: p.neutral800,
    surfaceInverse: p.neutral50,
    foregroundPrimary: p.neutral100,
    foregroundSecondary: p.neutral300,
    foregroundTertiary: p.neutral400,
    foregroundPlaceholder: p.neutral500,
    foregroundDisabled: p.neutral300,
    foregroundInverse: p.neutral900,
    foregroundOnBrand: p.neutral950,
    borderDefault: p.neutral700,
    borderSubtle: p.neutral800,
    borderStrong: p.neutral500,
    borderHover: p.neutral400,
    borderSelected: p.neutral400,
    borderDisabled: p.neutral800,
    borderInverse: p.neutral300,
    statusSuccessDefault: p.success400,
    statusSuccessForeground: p.success300,
    statusSuccessBackground: p.success900,
    statusSuccessBorder: p.success700,
    statusSuccessOnStatus: p.neutral950,
    statusErrorDefault: p.error400,
    statusErrorForeground: p.error300,
    statusErrorBackground: p.error900,
    statusErrorBorder: p.error700,
    statusErrorOnStatus: p.neutral950,
    statusWarningDefault: p.warning400,
    statusWarningForeground: p.warning300,
    statusWarningBackground: p.warning900,
    statusWarningBorder: p.warning700,
    statusWarningOnStatus: p.neutral950,
    statusInformationDefault: p.information400,
    statusInformationForeground: p.information300,
    statusInformationBackground: p.information900,
    statusInformationBorder: p.information700,
    statusInformationOnStatus: p.neutral950,
  );

  /// Linearly interpolate between two [KigenSemanticColors] sets.
  static KigenSemanticColors lerp(
    KigenSemanticColors a,
    KigenSemanticColors b,
    double t,
  ) => KigenSemanticColors(
    brandBackgroundDefault:
        Color.lerp(a.brandBackgroundDefault, b.brandBackgroundDefault, t) ??
        a.brandBackgroundDefault,
    brandBackgroundHover:
        Color.lerp(a.brandBackgroundHover, b.brandBackgroundHover, t) ??
        a.brandBackgroundHover,
    brandBackgroundPressed:
        Color.lerp(a.brandBackgroundPressed, b.brandBackgroundPressed, t) ??
        a.brandBackgroundPressed,
    brandBackgroundSubtle:
        Color.lerp(a.brandBackgroundSubtle, b.brandBackgroundSubtle, t) ??
        a.brandBackgroundSubtle,
    brandBackgroundMuted:
        Color.lerp(a.brandBackgroundMuted, b.brandBackgroundMuted, t) ??
        a.brandBackgroundMuted,
    brandForegroundDefault:
        Color.lerp(a.brandForegroundDefault, b.brandForegroundDefault, t) ??
        a.brandForegroundDefault,
    brandForegroundHover:
        Color.lerp(a.brandForegroundHover, b.brandForegroundHover, t) ??
        a.brandForegroundHover,
    brandForegroundPressed:
        Color.lerp(a.brandForegroundPressed, b.brandForegroundPressed, t) ??
        a.brandForegroundPressed,
    brandForegroundOnBrand:
        Color.lerp(a.brandForegroundOnBrand, b.brandForegroundOnBrand, t) ??
        a.brandForegroundOnBrand,
    brandForegroundInverse:
        Color.lerp(a.brandForegroundInverse, b.brandForegroundInverse, t) ??
        a.brandForegroundInverse,
    brandBorderDefault:
        Color.lerp(a.brandBorderDefault, b.brandBorderDefault, t) ??
        a.brandBorderDefault,
    brandBorderHover:
        Color.lerp(a.brandBorderHover, b.brandBorderHover, t) ??
        a.brandBorderHover,
    brandBorderPressed:
        Color.lerp(a.brandBorderPressed, b.brandBorderPressed, t) ??
        a.brandBorderPressed,
    backgroundDefault:
        Color.lerp(a.backgroundDefault, b.backgroundDefault, t) ??
        a.backgroundDefault,
    backgroundSubtle:
        Color.lerp(a.backgroundSubtle, b.backgroundSubtle, t) ??
        a.backgroundSubtle,
    backgroundMuted:
        Color.lerp(a.backgroundMuted, b.backgroundMuted, t) ??
        a.backgroundMuted,
    backgroundInverse:
        Color.lerp(a.backgroundInverse, b.backgroundInverse, t) ??
        a.backgroundInverse,
    surfaceDefault:
        Color.lerp(a.surfaceDefault, b.surfaceDefault, t) ??
        a.surfaceDefault,
    surfaceSubtle:
        Color.lerp(a.surfaceSubtle, b.surfaceSubtle, t) ??
        a.surfaceSubtle,
    surfaceRaised:
        Color.lerp(a.surfaceRaised, b.surfaceRaised, t) ??
        a.surfaceRaised,
    surfaceSunken:
        Color.lerp(a.surfaceSunken, b.surfaceSunken, t) ??
        a.surfaceSunken,
    surfaceHover:
        Color.lerp(a.surfaceHover, b.surfaceHover, t) ??
        a.surfaceHover,
    surfacePressed:
        Color.lerp(a.surfacePressed, b.surfacePressed, t) ??
        a.surfacePressed,
    surfaceSelected:
        Color.lerp(a.surfaceSelected, b.surfaceSelected, t) ??
        a.surfaceSelected,
    surfaceDisabled:
        Color.lerp(a.surfaceDisabled, b.surfaceDisabled, t) ??
        a.surfaceDisabled,
    surfaceInverse:
        Color.lerp(a.surfaceInverse, b.surfaceInverse, t) ??
        a.surfaceInverse,
    foregroundPrimary:
        Color.lerp(a.foregroundPrimary, b.foregroundPrimary, t) ??
        a.foregroundPrimary,
    foregroundSecondary:
        Color.lerp(a.foregroundSecondary, b.foregroundSecondary, t) ??
        a.foregroundSecondary,
    foregroundTertiary:
        Color.lerp(a.foregroundTertiary, b.foregroundTertiary, t) ??
        a.foregroundTertiary,
    foregroundPlaceholder:
        Color.lerp(a.foregroundPlaceholder, b.foregroundPlaceholder, t) ??
        a.foregroundPlaceholder,
    foregroundDisabled:
        Color.lerp(a.foregroundDisabled, b.foregroundDisabled, t) ??
        a.foregroundDisabled,
    foregroundInverse:
        Color.lerp(a.foregroundInverse, b.foregroundInverse, t) ??
        a.foregroundInverse,
    foregroundOnBrand:
        Color.lerp(a.foregroundOnBrand, b.foregroundOnBrand, t) ??
        a.foregroundOnBrand,
    borderDefault:
        Color.lerp(a.borderDefault, b.borderDefault, t) ??
        a.borderDefault,
    borderSubtle:
        Color.lerp(a.borderSubtle, b.borderSubtle, t) ??
        a.borderSubtle,
    borderStrong:
        Color.lerp(a.borderStrong, b.borderStrong, t) ??
        a.borderStrong,
    borderHover:
        Color.lerp(a.borderHover, b.borderHover, t) ??
        a.borderHover,
    borderSelected:
        Color.lerp(a.borderSelected, b.borderSelected, t) ??
        a.borderSelected,
    borderDisabled:
        Color.lerp(a.borderDisabled, b.borderDisabled, t) ??
        a.borderDisabled,
    borderInverse:
        Color.lerp(a.borderInverse, b.borderInverse, t) ??
        a.borderInverse,
    statusSuccessDefault:
        Color.lerp(a.statusSuccessDefault, b.statusSuccessDefault, t) ??
        a.statusSuccessDefault,
    statusSuccessForeground:
        Color.lerp(a.statusSuccessForeground, b.statusSuccessForeground, t) ??
        a.statusSuccessForeground,
    statusSuccessBackground:
        Color.lerp(a.statusSuccessBackground, b.statusSuccessBackground, t) ??
        a.statusSuccessBackground,
    statusSuccessBorder:
        Color.lerp(a.statusSuccessBorder, b.statusSuccessBorder, t) ??
        a.statusSuccessBorder,
    statusSuccessOnStatus:
        Color.lerp(a.statusSuccessOnStatus, b.statusSuccessOnStatus, t) ??
        a.statusSuccessOnStatus,
    statusErrorDefault:
        Color.lerp(a.statusErrorDefault, b.statusErrorDefault, t) ??
        a.statusErrorDefault,
    statusErrorForeground:
        Color.lerp(a.statusErrorForeground, b.statusErrorForeground, t) ??
        a.statusErrorForeground,
    statusErrorBackground:
        Color.lerp(a.statusErrorBackground, b.statusErrorBackground, t) ??
        a.statusErrorBackground,
    statusErrorBorder:
        Color.lerp(a.statusErrorBorder, b.statusErrorBorder, t) ??
        a.statusErrorBorder,
    statusErrorOnStatus:
        Color.lerp(a.statusErrorOnStatus, b.statusErrorOnStatus, t) ??
        a.statusErrorOnStatus,
    statusWarningDefault:
        Color.lerp(a.statusWarningDefault, b.statusWarningDefault, t) ??
        a.statusWarningDefault,
    statusWarningForeground:
        Color.lerp(a.statusWarningForeground, b.statusWarningForeground, t) ??
        a.statusWarningForeground,
    statusWarningBackground:
        Color.lerp(a.statusWarningBackground, b.statusWarningBackground, t) ??
        a.statusWarningBackground,
    statusWarningBorder:
        Color.lerp(a.statusWarningBorder, b.statusWarningBorder, t) ??
        a.statusWarningBorder,
    statusWarningOnStatus:
        Color.lerp(a.statusWarningOnStatus, b.statusWarningOnStatus, t) ??
        a.statusWarningOnStatus,
    statusInformationDefault:
        Color.lerp(a.statusInformationDefault, b.statusInformationDefault, t) ??
        a.statusInformationDefault,
    statusInformationForeground:
        Color.lerp(a.statusInformationForeground, b.statusInformationForeground, t) ??
        a.statusInformationForeground,
    statusInformationBackground:
        Color.lerp(a.statusInformationBackground, b.statusInformationBackground, t) ??
        a.statusInformationBackground,
    statusInformationBorder:
        Color.lerp(a.statusInformationBorder, b.statusInformationBorder, t) ??
        a.statusInformationBorder,
    statusInformationOnStatus:
        Color.lerp(a.statusInformationOnStatus, b.statusInformationOnStatus, t) ??
        a.statusInformationOnStatus,
  );
}

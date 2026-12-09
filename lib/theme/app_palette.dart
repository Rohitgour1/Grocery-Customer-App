import 'package:flutter/material.dart';

import 'package:project/theme/kigen/kigen.dart';

/// Colours that have no home in the Kigen token system yet — legacy accents,
/// decorative fills and multi-state arrays the Figma palette doesn't model.
///
/// This is a deliberate holding pen, not a parallel design system. Each getter
/// is a single point of indirection: when a real Kigen token appears (or the
/// rebrand assigns one), flip the getter body from a literal to
/// `_context.colors…` and every call site follows with no further edits.
///
/// Read via `context.appPalette`. Brightness-dependent values resolve off the
/// ambient theme, so they track light/dark automatically. Kept OUTSIDE
/// `lib/theme/kigen/` on purpose: kigen stays a portable, project-agnostic
/// drop-in, while this file is the app-specific glue that leans on it.
class AppPalette {
  final BuildContext _context;
  const AppPalette(this._context);

  bool get _isDark => Theme.of(_context).brightness == Brightness.dark;

  /// Rating-star fill. The eMarket Figma paints every star `Brand/Foreground/
  /// Default` (#FF9900), not the old standalone amber — so this is now a real
  /// token and follows the admin palette instead of a fixed hex. Kept as a
  /// getter so the three star call sites need no edit and the intent stays
  /// named at the point of use.
  Color get activeRatingColor => _context.colors.brandForegroundDefault;

  /// Subscription accent (saffron) — brand-adjacent but not the primary token.
  Color get saffron => const Color(0xffFF5A00);

  // Brand tints sourced from the Kigen brand ramp (orange). Primitives, not
  // semantic, so they stay a stable orange in both themes.
  Color get brandSplashTint =>
      _context.colors.primitives.primary500.withValues(alpha: 0.15);
  Color get brandDark => _context.colors.primitives.primary600;

  /// Product weight/unit chip text (mid-grey, reads on both themes).
  Color get productChipText => const Color(0xff979797);

  // Blank-state decorative rings behind empty-page art.
  Color get defaultPageInnerCircle => const Color(0x1A999999);
  Color get defaultPageOuterCircle => const Color(0x0d999999);

  // Shimmer placeholder colours, brightness-aware.
  Color get shimmerBase => _isDark
      ? Colors.grey.shade800
      : Colors.black.withValues(alpha: 0.05);
  Color get shimmerHighlight => _isDark
      ? Colors.grey.shade700
      : Colors.black.withValues(alpha: 0.005);
  Color get shimmerContent => Colors.white;
}

/// `context.appPalette` — the non-token accent colours. Companion to
/// `context.colors`; anything here is a candidate for promotion into Kigen.
extension AppPaletteX on BuildContext {
  AppPalette get appPalette => AppPalette(this);
}

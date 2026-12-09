/// Kigen colour system — admin-driven, Figma-exact.
///
/// Import this one file to get the whole layer. Read colours through
/// `context.colors` (see [KigenColors]). Runs on [KigenPrimitives.fallback] until
/// the backend `/api/theme` endpoint exists.
library kigen;

export 'kigen_primitives.dart';
export 'kigen_semantic.dart';
export 'kigen_component.dart';
export 'kigen_colors.dart';
export 'kigen_svg.dart';
export 'kigen_theme.dart';

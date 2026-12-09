import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart' show ColorMapper;

import 'kigen_primitives.dart';

/// Repaints the brand ramp inside an SVG asset, at parse time.
///
/// The problem it solves: an icon's colour normally comes from the call site —
/// `defaultImg(iconColor: ...)` lays a `BlendMode.srcIn` filter over the whole
/// picture, so a single-colour glyph follows the theme for free. That filter is
/// all-or-nothing, though. A logo, a filled nav glyph or an onboarding
/// illustration uses several brand stops *plus* colours that must not move
/// (skin tones, greys, the near-black wordmark), and flattening those to one
/// colour destroys the artwork. Those files therefore carried literal hex, and
/// literal hex does not follow `/api/theme`.
///
/// [ColorMapper] is the per-colour hook: the SVG parser calls [substitute] once
/// for every colour it reads, and whatever comes back is what gets rasterised.
/// So the asset keeps the Figma default ramp as its source of truth, and this
/// class swaps each stop for the live one on the way in. Anything that is not a
/// ramp stop is returned untouched — that is what keeps the non-brand parts of
/// an illustration intact.
///
/// Keyed on the Figma default ramp (brand #FF9900) because that is what the
/// exported assets contain; see `tool/gen_kigen.py` and
/// [KigenPrimitives.fallback]. Assets are normalised to exact stops — an
/// off-ramp near-miss like the old `#FFEACA` would silently stay unmapped and
/// go stale the moment an admin changed the palette. `test/kigen_svg_test.dart`
/// is the guard against one creeping back in on a re-export.
///
/// Only the primary ramp is mapped. Neutrals are deliberately left alone: the
/// one asset that leans on them is `logo_light.svg`, and the light/dark logo
/// pair is what a client physically swaps when they reskin, not something the
/// token layer should be recolouring underneath them.
@immutable
class KigenSvgColorMapper extends ColorMapper {
  /// The live ramp, straight off `/api/theme` (or [KigenPrimitives.fallback]).
  final KigenPrimitives primitives;

  const KigenSvgColorMapper(this.primitives);

  /// Every SVG render passes a mapper, so this is the one used before a
  /// [BuildContext] exists — the splash, and anything drawn above the
  /// navigator. It resolves to the same hexes already in the file, i.e. a
  /// no-op, which is exactly the right behaviour that early.
  static const KigenSvgColorMapper fallback = KigenSvgColorMapper(
    KigenPrimitives.fallback,
  );

  /// The live stop for a Figma-default primary hex, or null for every other
  /// colour in the file.
  ///
  /// Matched on RGB only. `fill-opacity` and `rgba()` are folded into the
  /// colour's alpha channel before it reaches a mapper, so keying on the full
  /// ARGB would miss any brand fill that is not fully opaque.
  Color? _stopForRgb(int rgb) => switch (rgb) {
    0xFFF5E5 => primitives.primary50,
    0xFFEBCC => primitives.primary100,
    0xFFD699 => primitives.primary200,
    0xFFC266 => primitives.primary300,
    0xFFAD33 => primitives.primary400,
    0xFF9900 => primitives.primary500,
    0xCC7A00 => primitives.primary600,
    0x995C00 => primitives.primary700,
    0x663D00 => primitives.primary800,
    0x331F00 => primitives.primary900,
    0x190F00 => primitives.primary950,
    _ => null,
  };

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    final Color? stop = _stopForRgb(color.toARGB32() & 0x00FFFFFF);
    // Alpha comes from the artwork, not the palette: a stop drawn at 20% in the
    // file has to stay at 20% after the swap.
    return stop?.withValues(alpha: color.a) ?? color;
  }

  /// Load-bearing, not boilerplate. `SvgAssetLoader` puts the mapper in its
  /// cache key and in its own `==`, so a mapper that compared by identity would
  /// miss the picture cache on every rebuild and re-parse the SVG each frame.
  ///
  /// [KigenPrimitives] compares by value, which matters now that the cubit
  /// parses one ramp per module and rebuilds all of them on every refresh: an
  /// identity comparison would treat an unchanged palette as new and re-parse
  /// every SVG in the tree.
  @override
  bool operator ==(Object other) =>
      other is KigenSvgColorMapper && other.primitives == primitives;

  @override
  int get hashCode => primitives.hashCode;
}

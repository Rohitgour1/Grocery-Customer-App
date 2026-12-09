import 'package:project/helper/utils/generalImports.dart';

/// Product detail — one selectable attribute value (Figma node 1421:5689).
///
/// Label-only pill, 38 high. Selecting swaps both the fill and the border to
/// the brand colours; the label keeps its colour so the row does not change
/// weight as the selection moves.
class VariantSelectorChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const VariantSelectorChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? context.colors.brandBackgroundSubtle
              : context.colors.surfaceSubtle,
          border: Border.all(
            color: selected
                ? context.colors.brandBorderDefault
                : context.colors.borderSubtle,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: CustomTextLabel(
          text: label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }
}

/// Product detail — one selectable value of an *image* or *colour* attribute
/// (Figma nodes 814:6712 unselected / 814:6715 selected).
///
/// Here the swatch is the choice and the name only confirms it, so the value
/// gets a card rather than the text pill [VariantSelectorChip] uses: the swatch
/// above, the name under it. Selecting swaps fill and border to brand exactly
/// as the pill does, so a product mixing attribute kinds still reads as one
/// control.
class VariantOptionCard extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Thumbnail or colour disc. Built by the factories rather than passed in, so
  /// both kinds of card are guaranteed the same frame.
  final Widget swatch;

  /// The design's own image box.
  static const double imageSize = 64;

  /// A colour needs less room than a photograph to be recognised, and the
  /// design draws the disc well inside the card's width.
  static const double colorSize = 32;

  /// Ceiling on the name's width. The design lets the card hug a one-word
  /// value, but attribute values are admin-authored and can be long, so a long
  /// one ellipses instead of stretching the row off screen.
  static const double labelMaxWidth = 104;

  const VariantOptionCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.swatch,
  });

  /// Image attribute: the value's own picture, 64pt.
  ///
  /// Contain, not cover: attribute images are catalogue cut-outs on their own
  /// background, so cropping them square would eat the part that distinguishes
  /// one value from the next.
  factory VariantOptionCard.image({
    required String label,
    required String imageUrl,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return VariantOptionCard(
      label: label,
      selected: selected,
      onTap: onTap,
      swatch: setNetworkImg(
        image: imageUrl,
        height: imageSize,
        width: imageSize,
        boxFit: BoxFit.contain,
      ),
    );
  }

  /// Colour attribute: a filled disc of the value's `color_code`.
  ///
  /// The disc carries a hairline border because pale colours (the design's own
  /// "Ocean") would otherwise have no edge against the card, and white would
  /// vanish entirely.
  factory VariantOptionCard.color({
    required String label,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
    required Color borderColor,
  }) {
    return VariantOptionCard(
      label: label,
      selected: selected,
      onTap: onTap,
      swatch: Container(
        height: colorSize,
        width: colorSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: borderColor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        // Bottom is 8 against the top's 12: the label's own line box carries
        // the difference, which is what keeps the text optically centred.
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        decoration: BoxDecoration(
          color: selected
              ? context.colors.brandBackgroundSubtle
              : context.colors.surfaceDefault,
          border: Border.all(
            color: selected
                ? context.colors.brandBorderDefault
                : context.colors.borderSubtle,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            swatch,
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: labelMaxWidth),
              child: CustomTextLabel(
                text: label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

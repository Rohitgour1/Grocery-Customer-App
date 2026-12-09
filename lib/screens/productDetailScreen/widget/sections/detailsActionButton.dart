import 'package:project/helper/utils/generalImports.dart';

/// Product detail — "Button Medium" (Figma nodes 138:2833, 138:2975).
///
/// Subtle-surface button with a 1px border, label and trailing chevron. Shared by
/// "Visit Store" (sized to content) and "View All Reviews" (full width), which
/// are the same component in Figma at different widths.
class DetailsActionButton extends StatelessWidget {
  final String jsonKey;
  final VoidCallback onTap;

  /// Stretch to the container width, as the reviews footer does. Left false the
  /// button hugs its label, as in the store row.
  final bool fullWidth;

  /// Appended after the translated label, e.g. the review count.
  final String? suffix;

  const DetailsActionButton({
    super.key,
    required this.jsonKey,
    required this.onTap,
    this.fullWidth = false,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    final String label = [
      getTranslatedValue(context, jsonKey),
      if (suffix != null && suffix!.isNotEmpty) suffix,
    ].join(" ");

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: fullWidth ? double.infinity : null,
        // Figma pads 8 on both sides and 12 vertically. The label is centred,
        // so the horizontal value only matters once the text is long enough to
        // reach the edge.
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: context.colors.surfaceSubtle,
          border: Border.all(color: context.colors.borderSubtle),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: [
            Flexible(
              child: CustomTextLabel(
                text: label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            // Figma's chevron sits in an 18pt box, but vuesax draws a thinner
            // glyph inside it than Material does. Sizing the Material icon to
            // 18 would read heavier than the design, so it is set to the size
            // at which the two chevrons match optically.
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: context.colors.foregroundPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

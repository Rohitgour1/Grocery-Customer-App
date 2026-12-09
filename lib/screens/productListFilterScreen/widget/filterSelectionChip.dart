import 'package:project/helper/utils/generalImports.dart';

/// Heading of the filter category pane (Figma node 1283:7511): the current
/// category's name, preceded by a circular back button once the user has
/// drilled past the category picked in the rail.
Widget filterDrillHeader(
  BuildContext context,
  String title,
  VoidCallback? onBack,
) {
  return Row(
    children: [
      if (onBack != null) ...[
        GestureDetector(
          onTap: onBack,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.surfaceSubtle,
            ),
            child: defaultImg(
              image: AppAssets.arrowLeftIcon,
              height: 18,
              width: 18,
              iconColor: context.colors.foregroundPrimary,
            ),
          ),
        ),
        getSizedBox(width: 16),
      ],
      Expanded(
        child: CustomTextLabel(
          text: title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelLarge.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
      ),
    ],
  );
}

/// Figma "Selection Chip" (node 127:2533 / 127:2537) used across the
/// redesigned filter and the Sort By sheet: a bordered row on the sheet's own
/// surface with a label and a trailing radio. Selecting swaps the border to
/// brand and fills the radio — the fill itself never changes, so a list of
/// them reads as one column of outlines rather than a stack of grey slabs.
class FilterSelectionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Sort By pads its chips 16 all round (node 1283:7077); the filter panes
  /// use the tighter default, whose end side is 12 because the radio's own
  /// 18pt box already carries air the label does not.
  final EdgeInsetsGeometry padding;

  static const EdgeInsetsGeometry defaultPadding =
      EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12);

  const FilterSelectionChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.padding = defaultPadding,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: padding,
        decoration: BoxDecoration(
          color: context.colors.surfaceDefault,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? context.colors.brandForegroundDefault
                : context.colors.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: CustomTextLabel(
                text: label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            getSizedBox(width: 12),
            _radio(context),
          ],
        ),
      ),
    );
  }

  /// Figma node 127:2545 / 127:2547, read off the exported geometry rather
  /// than eyeballed: selected is an 18pt brand disc with a 5.4pt hole through
  /// the middle; unselected is an unfilled 18pt ring stroked 1.29.
  Widget _radio(BuildContext context) {
    final KigenComponentColors component = context.colors.component;
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Unselected carries no fill in the design — it sits on whatever the
        // chip is, which is why there is no white disc under the ring.
        color: selected ? component.radioSelectedBackground : null,
        border: selected
            ? null
            : Border.all(color: component.radioUnselectedBorder, width: 1.29),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 5.4,
                height: 5.4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: component.radioSelectedIcon,
                ),
              ),
            )
          : null,
    );
  }
}

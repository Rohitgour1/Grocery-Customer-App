import 'package:project/helper/utils/generalImports.dart';

/// Cart redesign — the white card every section sits in (Figma 429:6531).
///
/// One shell for the items list, offers, bill details and the prescription
/// manager: surface fill, 16pt radius, 16pt padding and a 12pt gap between
/// children. The optional heading is the design's "Heading" component
/// (16/600 title + an optional trailing slot such as "View All" or "4/4").
class CartSectionCard extends StatelessWidget {
  /// Translation key for the heading. Omit both this and [titleText] for a
  /// card with no heading (the items list).
  final String? titleJsonKey;

  /// Literal heading, for text that arrives already translated.
  final String? titleText;

  /// Right-hand side of the heading row — "View All", a counter, anything.
  final Widget? trailing;

  final List<Widget> children;

  /// Vertical gap between [children]. The design uses 12 everywhere except the
  /// items list, whose rows sit 14 apart.
  final double spacing;

  const CartSectionCard({
    super.key,
    this.titleJsonKey,
    this.titleText,
    this.trailing,
    this.spacing = 12,
    required this.children,
  });

  /// The hairline the design draws between rows and around totals.
  static Widget divider(BuildContext context) {
    return Container(height: 1, color: context.colors.borderSubtle);
  }

  /// The bill summary's rule, dashed per Figma `347:3597`.
  ///
  /// Separate from [divider] rather than a flag on it: that one also runs
  /// between the cart's item rows, where the design still draws a solid
  /// hairline, and switching both from one place would restyle the item list
  /// as a side effect.
  static Widget dashedDivider(BuildContext context) {
    return DashedDivider(
      color: context.colors.borderSubtle,
      dashWidth: 11,
      dashGap: 11,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasHeading = titleJsonKey != null || titleText != null;

    return Container(
      width: double.maxFinite,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: spacing,
        children: [
          if (hasHeading)
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: CustomTextLabel(
                    text: titleText,
                    jsonKey: titleText == null ? titleJsonKey : null,
                    softWrap: true,
                    style: AppTypography.titleMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ...children,
        ],
      ),
    );
  }
}

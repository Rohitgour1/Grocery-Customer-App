import 'package:project/helper/utils/generalImports.dart';

/// One prescription group: number pill, the products it covers, its images.
class PrescriptionGroupCard extends StatelessWidget {
  final int number;
  final List<String> productNames;
  final List<Widget> images;
  final Widget? trailing;

  const PrescriptionGroupCard({
    super.key,
    required this.number,
    required this.productNames,
    required this.images,
    this.trailing,
  });

  /// Five fit one row on a 390pt phone.
  static const double thumbSize = 52;

  static const double _radius = 12;
  static const double _accentWidth = 4;
  static const double _pillHeight = 22;

  @override
  Widget build(BuildContext context) {
    // One Text, not a Wrap per name: it sizes to its one-line width, so a long
    // list drops below the pill whole. No-break spaces keep each name unsplit.
    final String covers = [
      "${getTranslatedValue(context, coversLabel)} ${productNames.length}:",
      for (final String name in productNames)
        "•\u00A0${name.replaceAll(" ", "\u00A0")}",
    ].join("  ");

    return Container(
      width: double.maxFinite,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        borderRadius: BorderRadius.circular(_radius),
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(_radius),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              _accentWidth + 12,
              12,
              12,
              12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _pill(context),
                          CustomTextLabel(
                            text: covers,
                            style: AppTypography.labelMedium.copyWith(
                              color: context.colors.foregroundSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (trailing != null)
                      SizedBox(
                        height: _pillHeight,
                        child: Center(child: trailing),
                      ),
                  ],
                ),
                Wrap(spacing: 8, runSpacing: 8, children: images),
              ],
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: _accentWidth,
              color: context.colors.brandBackgroundDefault,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: _pillHeight),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: context.colors.brandBackgroundDefault,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Center(
        widthFactor: 1,
        child: CustomTextLabel(
          text: "${getTranslatedValue(context, groupLabel)} $number",
          style: AppTypography.labelMediumProminent.copyWith(
            color: context.colors.component.buttonPrimaryForegroundDefault,
          ),
        ),
      ),
    );
  }
}

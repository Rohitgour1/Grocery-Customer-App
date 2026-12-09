import 'package:project/helper/utils/generalImports.dart';

class ProductListRatingBuilderWidget extends StatelessWidget {
  final double averageRating;
  final int totalRatings;
  final double? size;
  final double? spacing;

  /// Scale slot for the "(n)" count. A raw font size can't sit on the scale,
  /// so callers name a slot; defaults to bodyMedium, which is what the two
  /// product-list callers were already getting by leaving this null.
  final TextStyle? textStyle;

  ProductListRatingBuilderWidget({
    super.key,
    required this.averageRating,
    required this.totalRatings,
    this.size,
    this.spacing,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    if (totalRatings == 0) {
      return Container(height: 19);
    } else {
      return Padding(
        padding: EdgeInsetsDirectional.only(start: 5),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              mainAxisSize: .min,
              children: [
                ...List.generate(5, (index) {
                  return defaultImg(
                    image: AppAssets.rateIcon,
                    iconColor: (averageRating.toInt() > index)
                        ? context.appPalette.activeRatingColor
                        : context.colors.foregroundDisabled,
                    height: size,
                    width: size,
                    padding: EdgeInsetsDirectional.only(end: spacing ?? 0),
                  );
                }),
                getSizedBox(width: 5),
                CustomTextLabel(
                  text: "(${totalRatings})", //"(${averageRating})",
                  style: (textStyle ?? AppTypography.bodyMedium).copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
                getSizedBox(width: 5),
              ],
            ),
          ],
        ),
      );
    }
  }
}

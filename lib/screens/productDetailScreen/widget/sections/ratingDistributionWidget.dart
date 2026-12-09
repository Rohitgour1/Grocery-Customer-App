import 'package:project/helper/utils/generalImports.dart';

/// Product detail — rating summary and star distribution (Figma node 138:2942).
///
/// Average-rating pill and review count on the left, a five-row breakdown on the
/// right. Each row's bar is filled by that star's share of the total, so the
/// bars are relative to all ratings rather than to the largest bucket.
class RatingDistributionWidget extends StatelessWidget {
  final ProductRatingData ratingData;
  final int totalRatings;

  const RatingDistributionWidget({
    super.key,
    required this.ratingData,
    required this.totalRatings,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        _buildSummary(context),
        Expanded(child: _buildBreakdown(context)),
      ],
    );
  }

  Widget _buildSummary(BuildContext context) {
    final double average = ratingData.averageRating.toString().toDouble;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          // Figma node 1489:6970 — a full pill, and the same brand fill the
          // per-review badge uses, so the summary and the cards below it read
          // as one family. Start padding is wider: the digit needs the gutter.
          Container(
            padding: const EdgeInsetsDirectional.only(
              start: 12,
              end: 8,
              top: 6,
              bottom: 6,
            ),
            decoration: BoxDecoration(
              color: context.colors.brandBackgroundDefault,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                CustomTextLabel(
                  text: average.toStringAsFixed(1),
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.brandForegroundInverse,
                  ),
                ),
                defaultImg(
                  image: AppAssets.rateIcon,
                  height: 18,
                  width: 18,
                  iconColor: context.colors.brandForegroundInverse,
                ),
              ],
            ),
          ),
          // Figma node 138:2947 — dotted rule under the count, marking it as
          // the way into the full review list rather than a plain caption.
          CustomTextLabel(
            text: "$totalRatings ${getTranslatedValue(context, reviewsLabel)}",
            maxLines: 1,
            style: AppTypography.labelLarge.copyWith(
              color: context.colors.foregroundPrimary,
              decoration: TextDecoration.underline,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: context.colors.foregroundPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdown(BuildContext context) {
    // Highest star first, matching the design's Excellent -> Poor order.
    final List<({String jsonKey, int count})> rows = [
      (jsonKey: excellentLabel, count: _count(ratingData.fiveStarRating)),
      (jsonKey: veryGoodLabel, count: _count(ratingData.fourStarRating)),
      (jsonKey: goodLabel, count: _count(ratingData.threeStarRating)),
      (jsonKey: averageLabel, count: _count(ratingData.twoStarRating)),
      (jsonKey: poorLabel, count: _count(ratingData.oneStarRating)),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: rows
          .map((row) => _buildRow(context, row.jsonKey, row.count))
          .toList(),
    );
  }

  Widget _buildRow(BuildContext context, String jsonKey, int count) {
    // Guard the divide: a product can have a rating row before any totals land.
    final double fraction = totalRatings > 0 ? count / totalRatings : 0;
    final int percent = (fraction * 100).round();

    return Row(
      children: [
        SizedBox(
          width: 52,
          child: CustomTextLabel(
            jsonKey: jsonKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
        ),
        getSizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 4,
              backgroundColor: context.colors.brandBackgroundSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(
                context.colors.brandForegroundDefault,
              ),
            ),
          ),
        ),
        getSizedBox(width: 12),
        CustomTextLabel(
          text: "$percent%",
          style: AppTypography.labelSmall.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
      ],
    );
  }

  int _count(String? raw) => raw.toString().toDouble.toInt();
}

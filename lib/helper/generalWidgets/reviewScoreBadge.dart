import 'package:project/helper/utils/generalImports.dart';

/// Score pill shown wherever a review's rating is surfaced (Figma node
/// 138:3427) — the digit first, the star after, padded 12 at the start and 8 at
/// the end because the digit needs the wider gutter.
///
/// A brand *tint* carries every score: the pale brand surface behind
/// brand-coloured content. An earlier pass tinted 4-and-up green and the rest
/// amber, which is not what the design does — the reference frame paints a 2 in
/// the same orange as a 5. The score itself already says whether the review was
/// good, and colour-coding it made the badge compete with the status palette
/// the order screens own.
///
/// Shared by the review card ([getRatingReviewItem]) and the photo tiles in
/// [RatingImagesWidget] so the two never drift apart.
class ReviewScoreBadge extends StatelessWidget {
  /// The score as the API returns it, e.g. "2".
  final String rate;

  const ReviewScoreBadge({super.key, required this.rate});

  @override
  Widget build(BuildContext context) {
    final Color foreground = context.colors.brandForegroundDefault;

    return Container(
      padding: const EdgeInsetsDirectional.only(
        start: 12,
        end: 8,
        top: 4,
        bottom: 4,
      ),
      decoration: BoxDecoration(
        color: context.colors.brandBackgroundSubtle,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          CustomTextLabel(
            text: rate,
            style: AppTypography.labelMediumProminent.copyWith(
              color: foreground,
            ),
          ),
          defaultImg(
            image: AppAssets.rateIcon,
            height: 16,
            width: 16,
            iconColor: foreground,
          ),
        ],
      ),
    );
  }
}

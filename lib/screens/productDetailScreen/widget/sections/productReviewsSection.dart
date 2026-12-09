import 'package:project/helper/generalWidgets/ratingImagesWidget.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Product detail — "Ratings and Reviews" (Figma node 138:2939).
///
/// Rating distribution, a Reviews/Photos pill switch, then the selected tab's
/// content and a link to the full review list. Hidden entirely when the product
/// has ratings disabled or none have been left yet.
class ProductReviewsSection extends StatefulWidget {
  final ProductData product;

  const ProductReviewsSection({super.key, required this.product});

  @override
  State<ProductReviewsSection> createState() => _ProductReviewsSectionState();
}

class _ProductReviewsSectionState extends State<ProductReviewsSection> {
  bool _showPhotos = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.product.productRating) return const SizedBox.shrink();

    return Consumer<RatingListProvider>(
      builder: (context, ratingListProvider, child) {
        if (ratingListProvider.ratingState != RatingState.loaded ||
            ratingListProvider.ratings.isEmpty) {
          return const SizedBox.shrink();
        }

        final bool hasPhotos = ratingListProvider.totalImages > 0;
        // The switch only earns its space when there is a second tab to reach.
        final bool showTabs = hasPhotos;
        final bool showingPhotos = _showPhotos && hasPhotos;

        return Container(
          color: context.colors.surfaceDefault,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              const DetailsSectionHeading(jsonKey: ratingsAndReviewsLabel),
              RatingDistributionWidget(
                ratingData: ratingListProvider.productRatingData,
                totalRatings: ratingListProvider.totalData,
              ),
              if (showTabs) _buildTabs(context),
              if (showingPhotos)
                RatingImagesWidget(
                  images: ratingListProvider.images,
                  from: "productDetails",
                  productId: widget.product.id,
                  totalImages: ratingListProvider.totalImages,
                  ratesByImageUrl: _ratesByImageUrl(ratingListProvider),
                )
              else
                _buildReviewCarousel(context, ratingListProvider),
              if (ratingListProvider.totalData > 5)
                DetailsActionButton(
                  jsonKey: viewAllReviewsTitleLabel,
                  fullWidth: true,
                  onTap: () => Navigator.pushNamed(
                    context,
                    ratingAndReviewScreen,
                    arguments: widget.product.id.toString(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Photo URL → the score of the review it came from.
  ///
  /// The photos endpoint (`apiRatingImages`) answers with a plain array of URL
  /// strings, so a photo carries no score of its own and the badge Figma puts
  /// on each tile has nothing to read. The reviews already loaded for the other
  /// tab do carry both, so their photos get badged and the rest go without.
  /// Drop this once the endpoint returns the rate alongside the URL.
  Map<String, String> _ratesByImageUrl(RatingListProvider ratingListProvider) {
    return {
      for (final ProductRatingList rating in ratingListProvider.ratings)
        for (final ProductRatingImages image
            in rating.images ?? const <ProductRatingImages>[])
          if ((image.imageUrl ?? "").isNotEmpty)
            image.imageUrl!: rating.rate.toString(),
    };
  }

  /// Pill switch on the subtle surface; the active tab is a raised white pill.
  ///
  /// Labels only. An earlier pass appended the photo count to the second tab,
  /// which the design does not do — the tab is sized to the word alone, and a
  /// four-digit count on a busy product pushed the pill wider than the switch.
  Widget _buildTabs(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          _buildTab(context, jsonKey: reviewsLabel, selected: !_showPhotos),
          _buildTab(
            context,
            jsonKey: customerPhotosLabel,
            selected: _showPhotos,
          ),
        ],
      ),
    );
  }

  Widget _buildTab(
    BuildContext context, {
    required String jsonKey,
    required bool selected,
  }) {
    final String label = getTranslatedValue(context, jsonKey);

    return GestureDetector(
      onTap: () => setState(() => _showPhotos = jsonKey == customerPhotosLabel),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? context.colors.surfaceDefault : null,
          borderRadius: BorderRadius.circular(100),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: CustomTextLabel(
          text: label,
          style: AppTypography.labelMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }

  /// Reviews scroll sideways so the section keeps a fixed height regardless of
  /// how many reviews came back.
  Widget _buildReviewCarousel(
    BuildContext context,
    RatingListProvider ratingListProvider,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: List.generate(ratingListProvider.ratings.length, (index) {
          final ProductRatingList rating = ratingListProvider.ratings[index];
          return SizedBox(
            // Figma card width; slightly narrower than the 358pt content column
            // so the next card peeks in and the row reads as scrollable.
            width: 290,
            child: getRatingReviewItem(
              context: context,
              rating: rating,
              // Photos have their own tab in this section, so the cards match
              // Figma and stay one height.
              showImages: false,
            ),
          );
        }),
      ),
    );
  }
}

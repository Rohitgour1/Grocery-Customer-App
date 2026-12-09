import 'package:project/helper/utils/generalImports.dart';

/// Product detail — "Review Images Container" (Figma node 560:6048).
///
/// A fixed six-tile mosaic rather than a uniform grid: one tall image, a 94pt
/// column of two beside it, then a 60pt column of three. The last small tile
/// doubles as the "see the rest" affordance when more photos exist than fit.
///
/// The composition is fixed at 196pt tall because the right-hand column defines
/// it (three 60pt tiles plus two 8pt gaps). Only the leading tile flexes, so the
/// mosaic holds its proportions on any screen width.
class RatingImagesWidget extends StatelessWidget {
  final List<String> images;
  final String from;
  final String productId;
  final int totalImages;

  /// Score to badge each photo with, keyed by image URL.
  ///
  /// The photos endpoint returns bare URL strings with no score attached, so a
  /// caller can only supply scores for photos whose review it already holds.
  /// Tiles with no entry render without a badge rather than with a wrong one.
  final Map<String, String> ratesByImageUrl;

  const RatingImagesWidget({
    super.key,
    required this.images,
    required this.from,
    required this.productId,
    required this.totalImages,
    this.ratesByImageUrl = const <String, String>{},
  });

  /// Figma composes exactly six tiles; anything past that lives behind the
  /// "+N" overlay on the last one.
  static const int _tileCount = 6;
  static const double _gap = 8;
  static const double _height = 196;
  static const double _midWidth = 94;
  static const double _smallWidth = 60;
  static const double _radius = 12;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();

    final List<String> tiles = images
        .take(_tileCount)
        .toList(growable: false);
    // Only the product-detail summary truncates; the dedicated photo screen
    // pages through the full set itself.
    final bool showMore = from == "productDetails" && totalImages > tiles.length;

    return SizedBox(
      height: _height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _gap,
        children: [
          Expanded(child: _buildTile(context, tiles, 0)),
          if (tiles.length > 1)
            SizedBox(
              width: _midWidth,
              child: Column(
                spacing: _gap,
                children: [
                  Expanded(child: _buildTile(context, tiles, 1)),
                  if (tiles.length > 2)
                    Expanded(child: _buildTile(context, tiles, 2)),
                ],
              ),
            ),
          if (tiles.length > 3)
            SizedBox(
              width: _smallWidth,
              child: Column(
                spacing: _gap,
                children: [
                  for (int index = 3; index < tiles.length; index++)
                    SizedBox(
                      height: _smallWidth,
                      child: _buildTile(
                        context,
                        tiles,
                        index,
                        isMoreTile: showMore && index == tiles.length - 1,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTile(
    BuildContext context,
    List<String> tiles,
    int index, {
    bool isMoreTile = false,
  }) {
    final String url = tiles[index];
    // Only the three large tiles carry a score. The 60pt column is barely wider
    // than the badge itself, and the design leaves those plain.
    final String? rate = index < 3 ? ratesByImageUrl[url] : null;

    return GestureDetector(
      onTap: () {
        if (isMoreTile) {
          Navigator.pushNamed(
            context,
            ratingImageViewScreen,
            arguments: productId,
          );
        } else {
          Navigator.pushNamed(
            context,
            fullScreenProductImageScreen,
            arguments: [index, images],
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            setNetworkImg(
              image: url,
              width: double.infinity,
              height: double.infinity,
              boxFit: BoxFit.cover,
            ),
            if (isMoreTile)
              Container(
                color: Colors.black.withValues(alpha: 0.48),
                alignment: Alignment.center,
                child: CustomTextLabel(
                  // The tile itself is one of the photos, so the count is what
                  // stays hidden: everything bar the tiles fully on show.
                  text: "+${totalImages - (tiles.length - 1)}",
                  style: AppTypography.labelLarge.copyWith(
                    // Literal white, not the inverse token: the scrim is a fixed
                    // black wash over a photo, so the label has to stay light in
                    // dark mode too, where that token flips to near-black.
                    color: Colors.white,
                  ),
                ),
              )
            else if (rate != null && rate.isNotEmpty)
              PositionedDirectional(
                top: 6,
                start: 6,
                child: ReviewScoreBadge(rate: rate),
              ),
          ],
        ),
      ),
    );
  }
}

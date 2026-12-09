import 'package:project/helper/utils/generalImports.dart';

/// Product detail — image gallery (Figma node 138:2184).
///
/// A 72px thumbnail rail beside a square swipeable slider, both sitting on the
/// page's shaded backdrop. The veg/non-veg indicator is pinned to the slider's
/// top-start corner and the average rating to its bottom-end. Tapping the
/// slider opens the full-screen viewer.
///
/// Rail and slider share one index: [ProductDetailProvider.currentImage] is set
/// by the page controller, and tapping a thumbnail animates the controller
/// rather than setting the index directly, so the two can never disagree.
class ProductImagesSection extends StatefulWidget {
  /// Thumbnail rail width, and the size of each square thumbnail in it.
  static const double _railWidth = 72;

  /// Gap between the rail and the slider.
  static const double _railGap = 12;

  final ProductData product;
  final String? heroTag;

  const ProductImagesSection({super.key, required this.product, this.heroTag});

  @override
  State<ProductImagesSection> createState() => _ProductImagesSectionState();
}

class _ProductImagesSectionState extends State<ProductImagesSection> {
  late final PageController _pageController;

  /// Last album rendered, so a variant switch can be told apart from an ordinary
  /// rebuild. Null until the first build.
  List<String>? _lastImages;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: context.read<ProductDetailProvider>().currentImage,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Figma insets the gallery by 16 on every side. The bottom is 4 because
      // the sections around it are spaced by a shared 12, and 4 + 12 is the 16
      // the design puts between the gallery and the description band.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Consumer<ProductDetailProvider>(
        builder: (context, provider, _) {
          final List<String> images = provider.images;
          if (images.isEmpty) return _buildEmpty(context);

          _handleAlbumChange(images);

          return _buildGallery(context, provider, images);
        },
      ),
    );
  }

  /// Square placeholder for a product with no photos at all.
  ///
  /// The section used to collapse to nothing, so the page opened on a sliver of
  /// background between the app bar and the title and simply looked broken.
  /// Products carrying no artwork on the product *or* any variant are common in
  /// this catalogue, so an empty frame is the honest state rather than an edge
  /// case. Borrows the slider's own square, border and radius so the page keeps
  /// its shape whether or not photos exist; no tap target, since there is
  /// nothing to open full screen.
  Widget _buildEmpty(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Container(
          height: constraints.maxWidth,
          width: constraints.maxWidth,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.colors.surfaceDefault,
            border: Border.all(color: context.colors.borderSubtle),
            borderRadius: BorderRadius.circular(16),
          ),
          child: defaultImg(
            image: AppAssets.placeholderIcon,
            height: constraints.maxWidth * 0.35,
            width: constraints.maxWidth * 0.35,
          ),
        );
      },
    );
  }

  /// Rewinds the slider when the album is swapped under it.
  ///
  /// Selecting a variant replaces the whole list, and the provider resets its
  /// index to 0, but the [PageController] is still parked on whatever page the
  /// user had swiped to — a page the new, possibly shorter, album may not have.
  /// Jumping after the frame keeps the controller in step without mutating
  /// anything mid-build.
  void _handleAlbumChange(List<String> images) {
    if (_lastImages == null) {
      _lastImages = List<String>.of(images);
      return;
    }
    if (listEquals(_lastImages, images)) return;

    _lastImages = List<String>.of(images);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) _pageController.jumpToPage(0);
    });
  }

  Widget _buildGallery(
    BuildContext context,
    ProductDetailProvider provider,
    List<String> images,
  ) {
    // A single image has nothing to pick from, so it gets the full width.
    final bool showRail = images.length > 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        // The slider is square and takes whatever the rail leaves, so the
        // gallery height follows from the available width.
        final double sliderSize = showRail
            ? constraints.maxWidth -
                  ProductImagesSection._railWidth -
                  ProductImagesSection._railGap
            : constraints.maxWidth;

        return SizedBox(
          height: sliderSize,
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: showRail ? ProductImagesSection._railGap : 0,
                children: [
                  if (showRail)
                    SizedBox(
                      width: ProductImagesSection._railWidth,
                      child: _buildRail(context, provider, images),
                    ),
                  Expanded(child: _buildSlider(context, provider, images)),
                ],
              ),
              _buildRatingChip(context),
            ],
          ),
        );
      },
    );
  }

  /// Scrollable thumbnail rail (Figma node 1421:5860). The active thumbnail is
  /// marked by a brand-coloured border; the fill stays white on all of them.
  Widget _buildRail(
    BuildContext context,
    ProductDetailProvider provider,
    List<String> images,
  ) {
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: images.length,
      separatorBuilder: (context, index) => getSizedBox(height: 8),
      itemBuilder: (context, index) {
        final bool active = index == provider.currentImage;

        return GestureDetector(
          onTap: () => _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          ),
          child: Container(
            height: ProductImagesSection._railWidth,
            decoration: BoxDecoration(
              // Product photos are transparent PNGs, so they need a fill of
              // their own or the shaded page backdrop shows through them.
              color: context.colors.surfaceDefault,
              borderRadius: BorderRadius.circular(8),
            ),
            // Foreground, for the same reason as the slider: a border inside
            // `decoration` is painted under the clipped child and gets eaten at
            // the corners.
            foregroundDecoration: BoxDecoration(
              border: Border.all(
                color: active
                    ? context.colors.brandBorderDefault
                    : context.colors.borderSubtle,
                width: 0.72,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: setNetworkImg(
              // Same fit as the slider it selects from, so the thumbnail is a
              // scaled-down version of what tapping it shows.
              boxFit: BoxFit.contain,
              image: images[index],
              height: ProductImagesSection._railWidth,
              width: ProductImagesSection._railWidth,
            ),
          ),
        );
      },
    );
  }

  Widget _buildSlider(
    BuildContext context,
    ProductDetailProvider provider,
    List<String> images,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          fullScreenProductImageScreen,
          arguments: [provider.currentImage, provider.images],
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.surfaceDefault,
          borderRadius: BorderRadius.circular(16),
        ),
        // Border on the *foreground*, not in `decoration`. A Container paints
        // decoration (fill and border) first, then the child, then the
        // foreground — and `clipBehavior` clips the child to the outer rounded
        // rect, the one that includes the stroke. A cover-fit photo therefore
        // paints over the border: along the straight edges the clip is
        // pixel-aligned and the stroke survives, but at the corners the clip is
        // antialiased, the image bleeds into the stroke, and the corner reads as
        // cut off. Painting the border last puts it over the photo instead.
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: context.colors.borderSubtle),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: provider.setCurrentImageIndex,
              itemBuilder: (context, index) {
                final Widget image = setNetworkImg(
                  // Contain: a tall product — a phone, a bottle — was cropped
                  // top and bottom by a cover fit. The frame's Surface/Default
                  // shows through whatever the fit leaves.
                  boxFit: BoxFit.contain,
                  image: images[index],
                  height: double.infinity,
                  width: double.infinity,
                );
                // Only the first image participates in the card transition —
                // the hero tag must stay unique on screen.
                if (index != 0) return image;
                return Hero(
                  tag: widget.heroTag ?? 'product-${widget.product.id}',
                  child: image,
                );
              },
            ),
            _buildVegBadge(context),
            // Bottom-start, opposite the veg dot so the two never overlap.
            // animateOnce plays Figma's reveal on arrival at the screen.
            PositionedDirectional(
              bottom: 16,
              start: 16,
              child: PrescriptionBadge(
                requirePrescription: widget.product.requirePrescription,
                animateOnce: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Veg / non-veg dot, 18px inset 16 from the slider's top-start corner. Hidden
  /// when the product has no food indicator ("0" or absent).
  Widget _buildVegBadge(BuildContext context) {
    final String indicator = widget.product.indicator.toString();
    if (indicator == "null" || indicator == "0") return const SizedBox.shrink();

    return PositionedDirectional(
      top: 16,
      start: 16,
      child: defaultImg(
        height: 18,
        width: 18,
        image: indicator == "1"
            ? AppAssets.productVegIndicatorIcon
            : AppAssets.productNonVegIndicatorIcon,
      ),
    );
  }

  /// Average-rating pill (Figma node 1520:6869), bottom-end of the slider.
  ///
  /// Brand fill, not the success green an earlier pass used: the green belongs
  /// to an older revision of this component, and keeping it here left the one
  /// rating on the screen disagreeing with every other rating in the app.
  Widget _buildRatingChip(BuildContext context) {
    if (!widget.product.productRating) return const SizedBox.shrink();

    return Consumer<RatingListProvider>(
      builder: (context, ratingListProvider, _) {
        if (ratingListProvider.ratingState != RatingState.loaded) {
          return const SizedBox.shrink();
        }
        final double rating = ratingListProvider.productRatingData.averageRating
            .toString()
            .toDouble;
        if (rating <= 0) return const SizedBox.shrink();

        return PositionedDirectional(
          bottom: 16,
          end: 16,
          child: Container(
            padding: const EdgeInsetsDirectional.only(
              start: 12,
              end: 8,
              top: 4,
              bottom: 4,
            ),
            decoration: BoxDecoration(
              color: context.colors.brandBackgroundDefault,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                CustomTextLabel(
                  text: rating.toStringAsFixed(1),
                  style: AppTypography.labelLarge.copyWith(
                    color: context.colors.brandForegroundInverse,
                  ),
                ),
                defaultImg(
                  image: AppAssets.rateIcon,
                  height: 16,
                  width: 16,
                  iconColor: context.colors.brandForegroundInverse,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

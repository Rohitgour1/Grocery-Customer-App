import 'package:project/helper/utils/generalImports.dart';

enum ProductListProviderType { productList, recentlyVisited }

/// Home redesign - "Product Card V2".
///
/// Pixel-perfect implementation of the Figma Product Card V2 (node 2109:14917):
/// square bordered image with a compact "+" add button overlay, a
/// rating / unit chip row, bold product name, and the price block
/// (final + crossed price + "% OFF").
///
/// Keeps the original constructor so every existing caller (home section
/// styles, product-detail similar/recently widgets) renders the new design.
class HomeScreenProductListItem extends StatelessWidget {
  final ProductListItem product;
  final int position;
  final double? padding;
  final double? borderRadius;
  final ProductListProviderType? providerType;
  final String? heroTagPrefix;

  /// When true the card fills the parent width (grid cell). When false it
  /// uses a fixed width suitable for horizontal scroll rows.
  final bool isGrid;

  const HomeScreenProductListItem({
    Key? key,
    required this.product,
    required this.position,
    this.padding,
    this.borderRadius,
    this.providerType,
    this.heroTagPrefix,
    this.isGrid = false,
  }) : super(key: key);

  /// Height the info block occupies in a grid cell — the 8pt gap under the
  /// image plus the meta row, two-line name and price block. Fixed so every
  /// image in a row ends at the same Y regardless of name length or whether a
  /// discount line is present; the grid delegate adds it to the cell width to
  /// get a cell whose image comes out square.
  ///
  /// 123 is Figma's own stack (node 2151:7134): an 8pt gap under the square
  /// 124.5 image, then a 115 block — ratings row 18, +4, two-line name 54, +4,
  /// pricing 35. It was 116, which squeezed the block by 7pt and clipped a
  /// two-line name first.
  static const double gridInfoHeight = 123;

  /// Image tile radius — Figma `Units/12` on the Image Section (2109:235).
  static const double _tileRadius = 12;

  /// Inset of the overlays that sit inside the image tile: the cart control and
  /// the prescription badge. Figma `Units/6`; the photo underneath has none.
  static const double _overlayInset = 6;

  @override
  Widget build(BuildContext context) {
    final List<Variants>? variants = product.variants;
    if (variants == null || variants.isEmpty) {
      return const SizedBox.shrink();
    }

    if (providerType == ProductListProviderType.recentlyVisited) {
      return Consumer<RecentlyVisitedProvider>(
        builder: (context, _, __) => _buildProductItem(context),
      );
    }
    // No Consumer<ProductListProvider> here: that provider is route-scoped
    // (home / product-list) and absent on Wishlist / Category. The card's
    // mutable state (cart qty) is handled by ProductCardV2CartButton's own
    // Consumer<CartListProvider>, so this wrapper was redundant.
    return _buildProductItem(context);
  }

  Widget _buildProductItem(BuildContext context) {
    final List<Variants> variants = product.variants!;
    final List<Variants> activeVariants = variants
        .where((v) => v.status != "0")
        .toList();
    final Variants variant = activeVariants.isNotEmpty
        ? activeVariants.first
        : variants.first;
    final bool multiVariant = activeVariants.length > 1;

    final String? heroTag = heroTagPrefix != null
        ? '$heroTagPrefix-${product.id}-$position'
        : null;

    final double? cardWidth = isGrid ? null : context.width * 0.32;

    return Bouncing(
      onTap: () {
        Navigator.pushNamed(
          context,
          productDetailScreen,
          arguments: [
            product.id.toString(),
            product.translations?.name ?? "",
            product,
            null,
            heroTag,
          ],
        );
      },
      child: Hero(
        tag: heroTag ?? 'home-product-${product.id}-$position',
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            width: cardWidth,
            margin: isGrid
                ? EdgeInsets.zero
                : const EdgeInsetsDirectional.only(end: 12),
            child: Column(
              // Grid cells have a fixed height, so the image flexes to absorb
              // any leftover space (prevents overflow when the cell ratio is
              // tight). Horizontal rows are height-free, so keep a square image.
              mainAxisSize: isGrid ? MainAxisSize.max : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                isGrid
                    ? Expanded(
                        child: _buildImage(
                          context,
                          heroTag,
                          variant,
                          variants,
                          multiVariant,
                          activeVariants.length,
                        ),
                      )
                    : Flexible(
                        // Square image, but allow it to shrink when the parent
                        // bounds the height (e.g. the product-detail
                        // similar/recently rows use a fixed-height SizedBox).
                        // In unbounded home rows it keeps its natural 1:1 size.
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: _buildImage(
                            context,
                            heroTag,
                            variant,
                            variants,
                            multiVariant,
                            activeVariants.length,
                          ),
                        ),
                      ),
                // Grid: pin the info block to a fixed height so every image
                // (and its "+"/Add overlay) ends at the same Y, keeping the row
                // aligned regardless of name length or whether a discount line
                // is present. Horizontal rows size to content.
                if (isGrid)
                  SizedBox(
                    height: gridInfoHeight,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _infoChildren(context, variant, multiVariant),
                    ),
                  )
                else
                  ..._infoChildren(context, variant, multiVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Info block under the image: meta row (rating / unit), 2-line name, and
  /// the price block. Shared by the grid (wrapped in a fixed-height box) and
  /// the horizontal row (sized to content).
  List<Widget> _infoChildren(
    BuildContext context,
    Variants variant,
    bool multiVariant,
  ) {
    // Figma 127:1791 spacing: 8 between the image and the block, 4 between the
    // rows inside it.
    return [
      getSizedBox(height: 8),
      _buildMetaRow(context, variant),
      getSizedBox(height: 4),
      CustomTextLabel(
        text: product.translations?.name ?? "",
        maxLines: 2,
        softWrap: true,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.titleSmall.copyWith(
          color: context.colors.foregroundPrimary,
        ),
      ),
      getSizedBox(height: 4),
      // Out-of-stock (single variant, no stock): show the red "Out of stock"
      // label in place of the price — mirrors the add button being hidden
      // (ProductCardV2CartButton) and the product-detail out-of-stock state.
      _isOutOfStock(variant, multiVariant)
          ? _buildOutOfStock(context)
          : _buildPricing(context, variant),
    ];
  }

  /// True when the price should be replaced by the "Out of stock" label.
  /// Mirrors the product-detail rule: the variant is disabled (`status == "0"`,
  /// which drives detail's out-of-stock state) OR it has no stock left (matches
  /// [ProductCardV2CartButton] hiding the add button). Multi-variant cards keep
  /// the option selector, so they never show this.
  ///
  /// `is_unlimited_stock` is a product-level field — no variant payload carries
  /// it — and an unlimited product ships `stock: 0`, so reading it off the
  /// variant labelled every unlimited product "Out of stock".
  bool _isOutOfStock(Variants variant, bool multiVariant) {
    if (multiVariant) return false;
    final bool disabled = variant.status.toString() == "0";
    final bool unlimited = product.isUnlimitedStock.toString() == "1";
    final bool noStock = !unlimited && variant.stock.toString().toDouble <= 0;
    return disabled || noStock;
  }

  Widget _buildOutOfStock(BuildContext context) {
    return CustomTextLabel(
      jsonKey: outOfStockLabel,
      style: AppTypography.bodySmall.copyWith(
        color: context.colors.statusErrorDefault,
      ),
    );
  }

  Widget _buildImage(
    BuildContext context,
    String? heroTag,
    Variants variant,
    List<Variants> variants,
    bool multiVariant,
    int optionCount,
  ) {
    // The caller wraps this in either an AspectRatio (horizontal row) or an
    // Expanded (grid cell), so it just fills whatever box it is given.
    // Clip.none: the "+"/variant overlay sits at the image edge — the default
    // hardEdge clip would shave its rounded corners.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Figma "Image Section" (2109:235): tinted tile, hairline border,
        // radius 12, and the photo filling it edge to edge — the Image is
        // 100x100 at the frame's own origin, so there is no inset. The photo
        // covers rather than contains: fitting it letterboxed the odd-shaped
        // shots, so one grid row showed square-filled tiles beside barred ones.
        // Covering is only safe because the tile is square — see
        // [productGridDelegate]. In a portrait cell it crops savagely and a
        // white-background shot floods the tile, which is very loud in dark
        // mode.
        //
        // Clipping is what makes the radius visible at all. Catalogue photos
        // are opaque squares with their own background baked in, so an
        // unclipped one lays square corners over the rounded tile — the radius
        // is still there, just covered up.
        Container(
          width: double.infinity,
          height: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(_tileRadius),
          ),
          // The hairline goes in front, not behind: a full-bleed photo would
          // otherwise paint straight over it, which is the one thing the tile's
          // own edge is for. Matches Figma, where the frame's stroke sits above
          // its children.
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: context.colors.borderSubtle),
            borderRadius: BorderRadius.circular(_tileRadius),
          ),
          // Contain, not cover: the tile is square but catalogue photos are
          // not, and a tall one — a phone, a bottle — lost its top and bottom
          // to the crop. Fitting shows the whole product; the strips it leaves
          // are the tile's own Surface/Subtle, so they read as padding rather
          // than as a second card shape in the row.
          child: setNetworkImg(
            boxFit: BoxFit.contain,
            image: _cardImage(variant),
            height: double.infinity,
            width: double.infinity,
          ),
        ),
        PositionedDirectional(
          bottom: _overlayInset,
          start: _overlayInset,
          end: _overlayInset,
          child: ProductCardV2CartButton(
            product: product,
            variant: variant,
            multiVariant: multiVariant,
            optionCount: optionCount,
            heroTag: heroTag,
          ),
        ),
        // Top-start, clear of the cart control along the bottom edge.
        PositionedDirectional(
          top: 8,
          start: 8,
          child: PrescriptionBadge(
            requirePrescription: product.requirePrescription,
          ),
        ),
      ],
    );
  }

  /// Product cover, falling back to the variant's own photo.
  ///
  /// Products migrated to multi-variant carry no product-level `image_url` and
  /// hang every photo off a variant instead, so reading only the product image
  /// left those cards blank while the detail screen — which does read variant
  /// photos — showed them fine.
  String _cardImage(Variants variant) {
    final String cover = (product.imageUrl ?? "").trim();
    if (cover.isNotEmpty && cover != "null") return cover;
    return variant.firstImage;
  }

  Widget _buildMetaRow(BuildContext context, Variants variant) {
    final String unitText = _unitText(variant);
    // Show the rating chip only when the product actually has ratings, matching
    // the old ProductListRatingBuilderWidget (hidden when ratingCount == 0).
    // Gated on ratingCount so it works on every API (incl. favorite, which
    // omits the product_rating flag).
    final bool showRating = product.ratingCount.toString().toDouble > 0;

    return Row(
      children: [
        if (showRating) ...[
          // eMarket card "Ratings" group: 16pt star, 4pt gap, 12pt rating.
          defaultImg(
            image: AppAssets.rateIcon,
            height: 16,
            width: 16,
            iconColor: context.appPalette.activeRatingColor,
          ),
          getSizedBox(width: 4),
          CustomTextLabel(
            text: product.averageRating.toString().toDouble.toStringAsFixed(1),
            style: AppTypography.labelMedium.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
          if (unitText.isNotEmpty)
            Container(
              width: 1,
              // Figma runs this rule the full height of the row (18pt), with a
              // 6pt gap either side.
              height: 18,
              margin: const EdgeInsetsDirectional.symmetric(horizontal: 6),
              // Theme-aware divider so it reads on dark cards too.
              color: context.colors.foregroundTertiary.withValues(alpha: 0.3),
            ),
        ],
        if (unitText.isNotEmpty)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: context.colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(100),
              ),
              child: CustomTextLabel(
                text: unitText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: context.colors.foregroundPlaceholder,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPricing(BuildContext context, Variants variant) {
    final bool hasDiscount = variant.discountedPrice.toString().toDouble != 0.0;
    final String finalPrice =
        (hasDiscount
                ? variant.discountedPrice.toString()
                : variant.price.toString())
            .currency;
    final String crossedPrice = variant.price.toString().currency;

    double discountPercentage = 0.0;
    if (hasDiscount) {
      discountPercentage = variant.price
          .toString()
          .toDouble
          .calculateDiscountPercentage(
            variant.discountedPrice.toString().toDouble,
          );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: CustomTextLabel(
                text: finalPrice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            if (hasDiscount) ...[
              getSizedBox(width: 4),
              Flexible(
                child: CustomTextLabel(
                  text: crossedPrice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colors.foregroundSecondary,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: context.colors.foregroundSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (discountPercentage > 0.0) ...[
          getSizedBox(height: 2),
          CustomTextLabel(
            text:
                "${discountPercentage.toStringAsFixed(0)}% ${getTranslatedValue(context, offLabel)}",
            // Success green, not the brand orange this used to be — Figma reads
            // the saving as a positive status, and orange collided with the
            // "+" control sitting directly above it.
            style: AppTypography.bodySmall.copyWith(
              color: context.colors.statusSuccessDefault,
            ),
          ),
        ],
      ],
    );
  }

  String _unitText(Variants variant) {
    return attributeValuesLabel(
      variant.attributeValues,
      fallbackMeasurement: variant.measurement,
    );
  }
}

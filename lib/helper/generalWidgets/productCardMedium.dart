import 'package:project/helper/utils/generalImports.dart';

/// Home redesign - "Product Card - Medium" (horizontal).
///
/// Pixel-perfect implementation of the Figma node 2218:8591:
/// left text column (rating + unit chip, bold name, price + "% OFF") and a
/// right 111x111 rounded image with a corner discount badge and the shared
/// [ProductCardV2CartButton] overlay.
class ProductCardMedium extends StatelessWidget {
  final ProductListItem product;
  final int position;
  final String? heroTagPrefix;

  const ProductCardMedium({
    super.key,
    required this.product,
    required this.position,
    this.heroTagPrefix,
  });

  static const Color _imageBorderColor = Color(0xffe8e8e8);
  static const double _imageSize = 111;

  @override
  Widget build(BuildContext context) {
    final List<Variants>? variants = product.variants;
    if (variants == null || variants.isEmpty) {
      return const SizedBox.shrink();
    }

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
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: _buildInfo(context, variant, multiVariant)),
            getSizedBox(width: 16),
            _buildImage(
              context,
              heroTag,
              variant,
              multiVariant,
              activeVariants.length,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfo(BuildContext context, Variants variant, bool multiVariant) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMetaRow(context, variant),
        getSizedBox(height: 12),
        CustomTextLabel(
          text: product.translations?.name ?? "",
          maxLines: 2,
          softWrap: true,
          overflow: TextOverflow.ellipsis,
          // Blinkit-style compact name: smaller + medium weight (price stays the
          // prominent line via its heavier weight).
          style: AppTypography.bodySmall.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        getSizedBox(height: 12),
        // Out-of-stock (single variant, no stock): show the red "Out of stock"
        // label in place of the price — mirrors the add button being hidden
        // (ProductCardV2CartButton) and the product-detail out-of-stock state.
        _isOutOfStock(variant, multiVariant)
            ? _buildOutOfStock(context)
            : _buildPricing(context, variant),
      ],
    );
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
              // Figma stretches this rule to the row height; a 10pt hairline
              // keeps it from reading as a hard column break on a 111pt card.
              height: 10,
              margin: const EdgeInsetsDirectional.symmetric(horizontal: 8),
              // Theme-aware divider so it reads on dark cards too.
              color: context.colors.foregroundTertiary.withValues(alpha: 0.3),
            ),
        ],
        if (unitText.isNotEmpty)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                // Figma weight/unit chip: #F7F7F7 bg / #979797 text (light);
                // theme-aware bg for dark. See context.colors.surfaceSubtle.
                color: context.colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(100),
              ),
              child: CustomTextLabel(
                text: unitText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: context.appPalette.productChipText,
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
                style: AppTypography.bodySmall.copyWith(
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
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colors.foregroundTertiary,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: context.colors.foregroundTertiary,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (discountPercentage > 0.0) ...[
          getSizedBox(height: 4),
          CustomTextLabel(
            text:
                "${discountPercentage.toStringAsFixed(0)}% ${getTranslatedValue(context, offLabel)}",
            style: AppTypography.labelSmall.copyWith(
              color: context.colors.brandBackgroundDefault,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildImage(
    BuildContext context,
    String? heroTag,
    Variants variant,
    bool multiVariant,
    int optionCount,
  ) {
    Widget image = Container(
      width: _imageSize,
      height: _imageSize,
      // Fill behind the photo, since it is fitted rather than cropped: the
      // strips a tall product leaves need a ground of their own, and a
      // transparent PNG needs one regardless.
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      // Border on the foreground. The `ClipRRect` below clips the photo to the
      // same 12 radius as the border, so a border painted in `decoration` — i.e.
      // before the child — is overrun by a full-bleed image at the corners and
      // the frame reads as cut off there.
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: _imageBorderColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: setNetworkImg(
          // See [HomeScreenProductListItem]: fit the whole product, do not crop.
          boxFit: BoxFit.contain,
          image: _cardImage(variant),
          height: _imageSize,
          width: _imageSize,
        ),
      ),
    );

    if (heroTag != null) {
      image = Hero(tag: heroTag, child: image);
    }

    return SizedBox(
      width: _imageSize,
      height: _imageSize,
      child: Stack(
        // Clip.none: the "+"/variant overlay sits at the image edge — the
        // default hardEdge clip would shave its rounded corners.
        clipBehavior: Clip.none,
        children: [
          image,
          PositionedDirectional(
            bottom: 8,
            start: 8,
            end: 8,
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
      ),
    );
  }

  String _unitText(Variants variant) {
    return attributeValuesLabel(
      variant.attributeValues,
      fallbackMeasurement: variant.measurement,
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

class ProductGridItemContainer extends StatefulWidget {
  final ProductListItem product;
  final bool isFromCategoryList;
  final String? heroTagPrefix;
  final int? listIndex;

  const ProductGridItemContainer({
    Key? key,
    required this.product,
    this.isFromCategoryList = false,
    this.heroTagPrefix,
    this.listIndex,
  }) : super(key: key);

  @override
  State<ProductGridItemContainer> createState() => _State();
}

class _State extends State<ProductGridItemContainer> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    ProductListItem product = widget.product;
    // Smaller type for the category list screen's tighter grid.
    final TextStyle primaryStyle = widget.isFromCategoryList
        ? AppTypography.labelSmall
        : AppTypography.labelLarge;
    final String? heroTag = widget.heroTagPrefix != null
        ? '${widget.heroTagPrefix}-${product.id}-${widget.listIndex ?? 0}'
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
      child: product.variants!.length > 0
          ? Hero(
              tag: heroTag ?? 'product-grid-${product.id}',
              child: Material(
                type: MaterialType.transparency,
                child: ChangeNotifierProvider<SelectedVariantItemProvider>(
                  create: (context) => SelectedVariantItemProvider(),
                  child: Container(
                    decoration: DesignConfig.boxDecoration(
                      Theme.of(context).cardColor,
                      8,
                      borderwidth: 1,
                      isboarder: true,
                      bordercolor: context.colors.foregroundTertiary.withValues(
                        alpha: 0.3,
                      ),
                    ),
                    padding: EdgeInsetsDirectional.all(5),
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            Expanded(
                              child: Consumer<SelectedVariantItemProvider>(
                                builder:
                                    (
                                      context,
                                      selectedVariantItemProvider,
                                      child,
                                    ) {
                                      return Stack(
                                        children: [
                                          _buildImage(product, heroTag),
                                          PositionedDirectional(
                                            bottom: 5,
                                            end: 5,
                                            child: Column(
                                              children: [
                                                if (product.indicator
                                                        .toString() ==
                                                    "1")
                                                  defaultImg(
                                                    height: 24,
                                                    width: 24,
                                                    image: AppAssets
                                                        .productVegIndicatorIcon,
                                                  ),
                                                if (product.indicator
                                                        .toString() ==
                                                    "2")
                                                  defaultImg(
                                                    height: 24,
                                                    width: 24,
                                                    image: AppAssets
                                                        .productNonVegIndicatorIcon,
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                              ),
                            ),
                            getSizedBox(height: 5),
                            /* Expanded(
                    child:  */
                            Column(
                              mainAxisSize: .max,
                              crossAxisAlignment: .stretch,
                              children: [
                                /* (product.variants!.first.fewQuantityLeft!)?Padding(
                          padding: const EdgeInsetsDirectional.only(start: 5.0),
                          child: CustomTextLabel(
                                      jsonKey: fewLeftLabel,
                                      maxLines: 1,
                                      softWrap: true,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: secondaryFontSize,
                                        fontWeight: FontWeight.w500,
                                        color: context.colors.statusErrorDefault,
                                      ),
                                    ),
                        ):const SizedBox.shrink(), */
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: 5.0,
                                  ),
                                  child: CustomTextLabel(
                                    text: product.translations?.name ?? "",
                                    maxLines: 1,
                                    softWrap: true,
                                    overflow: TextOverflow.ellipsis,
                                    style: primaryStyle.copyWith(
                                      color: context.colors.foregroundPrimary,
                                    ),
                                  ),
                                ),
                                getSizedBox(height: 5),
                                // if (widget.product.productRating!)
                                ProductListRatingBuilderWidget(
                                  averageRating: widget.product.averageRating
                                      .toString()
                                      .toDouble,
                                  totalRatings: widget.product.ratingCount
                                      .toString()
                                      .toInt,
                                  size: widget.isFromCategoryList ? 12 : 15,
                                  spacing: 2,
                                ),
                                // Spacer(),
                                if (product.variants!.isNotEmpty)
                                  ProductVariantDropDownMenuGrid(
                                    from: "",
                                    product: product,
                                    variants: product.variants,
                                    isGrid: true,
                                    isFromCategoryList:
                                        widget.isFromCategoryList,
                                  ),
                              ],
                            ),
                            /*  ) */
                          ],
                        ),
                        PositionedDirectional(
                          end: 5,
                          top: 5,
                          child: ProductWishListIcon(product: product),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : SizedBox.shrink(),
    );
  }

  Widget _buildImage(ProductListItem product, String? heroTag) {
    return Container(
      decoration: BoxDecoration(borderRadius: Constant.borderRadius7),
      child: ClipRRect(
        borderRadius: Constant.borderRadius7,
        clipBehavior: Clip.antiAliasWithSaveLayer,
        child: setNetworkImg(
          boxFit: BoxFit.cover,
          image: product.imageUrl.toString(),
          height: double.maxFinite,
          width: double.maxFinite,
        ),
      ),
    );
  }
}

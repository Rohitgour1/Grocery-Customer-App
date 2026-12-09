import 'package:project/helper/utils/generalImports.dart';

class ProductListItemContainer extends StatefulWidget {
  final ProductListItem product;
  final String? heroTagPrefix;
  final int? listIndex;

  const ProductListItemContainer({
    Key? key,
    required this.product,
    this.heroTagPrefix,
    this.listIndex,
  }) : super(key: key);

  @override
  State<ProductListItemContainer> createState() => _State();
}

class _State extends State<ProductListItemContainer> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    ProductListItem product = widget.product;
    List<Variants> variants = product.variants!;
    final String? heroTag = widget.heroTagPrefix != null
        ? '${widget.heroTagPrefix}-${product.id}-${widget.listIndex ?? 0}'
        : null;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        bottom: 5,
        start: 10,
        end: 10,
        top: 5,
      ),
      child: variants.length > 0
          ? Bouncing(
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
                tag: heroTag ?? 'product-list-${product.id}',
                child: Material(
                  type: MaterialType.transparency,
                  child: ChangeNotifierProvider<SelectedVariantItemProvider>(
                    create: (context) => SelectedVariantItemProvider(),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: DesignConfig.boxDecoration(
                        Theme.of(context).cardColor,
                        8,
                        isboarder: true,
                        bordercolor: context.colors.foregroundTertiary
                            .withValues(alpha: 0.3),
                        borderwidth: 1,
                      ),
                      child: /* SizedBox(
                    height: MediaQuery.of(context).size.height / 5.5,
                    child:  */ Stack(
                        children: [
                          /* SizedBox(
                          height: MediaQuery.of(context).size.height/5.5,
                          child:  */
                          Row(
                            mainAxisSize: .max,
                            crossAxisAlignment: .center,
                            children: [
                              Consumer<SelectedVariantItemProvider>(
                                builder:
                                    (
                                      context,
                                      selectedVariantItemProvider,
                                      child,
                                    ) {
                                      return Stack(
                                        children: [
                                          Padding(
                                            padding: EdgeInsetsDirectional.only(
                                              start: 5,
                                            ),
                                            child: _buildImage(
                                              context,
                                              product,
                                              heroTag,
                                            ),
                                          ),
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
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 5,
                                    horizontal: 5,
                                  ),
                                  child: ProductVariantDropDownMenuList(
                                    variants: variants,
                                    from: "product_list",
                                    product: product,
                                    isGrid: false,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          /* ), */
                          PositionedDirectional(
                            end: 5,
                            top: 5,
                            child: ProductWishListIcon(product: product),
                          ),
                        ],
                      ),
                      /* ), */
                    ),
                  ),
                ),
              ),
            )
          : SizedBox.shrink(),
    );
  }

  Widget _buildImage(
    BuildContext context,
    ProductListItem product,
    String? heroTag,
  ) {
    return ClipRRect(
      borderRadius: Constant.borderRadius7,
      clipBehavior: Clip.antiAliasWithSaveLayer,
      child: setNetworkImg(
        boxFit: BoxFit.cover,
        image: product.imageUrl.toString(),
        height: 115,
        width: 115,
      ),
    );
  }
}

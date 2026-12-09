import 'package:project/helper/utils/generalImports.dart';

class ProductVariantDropDownMenuGrid extends StatefulWidget {
  final List<Variants>? variants;
  final String from;
  final ProductListItem product;
  final bool isGrid;
  final bool isFromCategoryList;

  const ProductVariantDropDownMenuGrid({
    Key? key,
    this.variants,
    required this.from,
    required this.product,
    required this.isGrid,
    this.isFromCategoryList = false,
  }) : super(key: key);

  @override
  State<ProductVariantDropDownMenuGrid> createState() =>
      _ProductVariantDropDownMenuGridState();
}

class _ProductVariantDropDownMenuGridState
    extends State<ProductVariantDropDownMenuGrid> {
  @override
  Widget build(BuildContext context) {
    // Smaller type for the category list screen's tighter grid.
    final TextStyle priceStyle = widget.isFromCategoryList
        ? AppTypography.bodySmall
        : AppTypography.bodyLarge;
    final TextStyle strikeStyle = widget.isFromCategoryList
        ? AppTypography.labelSmall
        : AppTypography.bodySmall;
    final TextStyle variantStyle = strikeStyle;

    return Consumer<SelectedVariantItemProvider>(
      builder: (context, selectedVariantItemProvider, _) {
        if (widget.variants?.length != 0) {
          return Column(
            crossAxisAlignment: .start,
            mainAxisAlignment: .center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(start: 5, end: 5),
                      child: Column(
                        crossAxisAlignment: .start,
                        mainAxisAlignment: .start,
                        children: [
                          CustomTextLabel(
                            text:
                                double.parse(
                                      widget
                                          .variants![selectedVariantItemProvider
                                              .getSelectedIndex()]
                                          .discountedPrice
                                          .toString(),
                                    ) !=
                                    0
                                ? widget
                                      .variants![selectedVariantItemProvider
                                          .getSelectedIndex()]
                                      .discountedPrice
                                      .toString()
                                      .currency
                                : widget
                                      .variants![selectedVariantItemProvider
                                          .getSelectedIndex()]
                                      .price
                                      .toString()
                                      .currency,
                            softWrap: true,
                            overflow: TextOverflow.clip,
                            style: priceStyle.copyWith(
                              color: context.colors.brandBackgroundDefault,
                            ),
                          ),
                          getSizedBox(width: 5),
                          if (double.parse(
                                widget.variants![0].discountedPrice.toString(),
                              ) !=
                              0)
                            RichText(
                              maxLines: 2,
                              softWrap: true,
                              overflow: TextOverflow.clip,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    style: strikeStyle.copyWith(
                                      color: context.colors.foregroundTertiary,
                                      decoration: TextDecoration.lineThrough,
                                      decorationThickness: 2,
                                    ),
                                    text:
                                        (double.parse(
                                              widget
                                                  .variants![0]
                                                  .discountedPrice
                                                  .toString(),
                                            )) !=
                                            0
                                        ? widget.variants![0].price
                                              .toString()
                                              .currency
                                        : "",
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (widget.variants!.length > 1) {
                          {
                            showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              shape: DesignConfig.setRoundedBorderSpecific(
                                20,
                                istop: true,
                              ),
                              backgroundColor: Theme.of(context).cardColor,
                              builder: (BuildContext context) {
                                return Container(
                                  padding: EdgeInsetsDirectional.only(
                                    start: Constant.size15,
                                    end: Constant.size15,
                                    top: Constant.size15,
                                    bottom: Constant.size15,
                                  ),
                                  child: Wrap(
                                    children: [
                                      Padding(
                                        padding: EdgeInsetsDirectional.only(
                                          start: Constant.size15,
                                          end: Constant.size15,
                                        ),
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  Constant.borderRadius10,
                                              clipBehavior:
                                                  Clip.antiAliasWithSaveLayer,
                                              child: setNetworkImg(
                                                // Fit, not crop — see
                                                // [HomeScreenProductListItem].
                                                boxFit: BoxFit.contain,
                                                image: widget.product.imageUrl
                                                    .toString(),
                                                height: 70,
                                                width: 70,
                                              ),
                                            ),
                                            getSizedBox(width: Constant.size10),
                                            Expanded(
                                              child: CustomTextLabel(
                                                text:
                                                    widget
                                                        .product
                                                        .translations
                                                        ?.name ??
                                                    widget.product.name ??
                                                    "",
                                                softWrap: true,
                                                style: AppTypography.bodyLarge
                                                    .copyWith(
                                                      color: context
                                                          .colors
                                                          .foregroundPrimary,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsetsDirectional.only(
                                          start: Constant.size15,
                                          end: Constant.size15,
                                          top: Constant.size15,
                                          bottom: Constant.size15,
                                        ),
                                        child: ListView.separated(
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          shrinkWrap: true,
                                          itemCount: widget.variants!.length,
                                          itemBuilder: (BuildContext context, int index) {
                                            return Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      if (widget
                                                          .variants![index]
                                                          .fewQuantityLeft!)
                                                        Padding(
                                                          padding:
                                                              const EdgeInsetsDirectional.only(
                                                                bottom: 5.0,
                                                              ),
                                                          child: CustomTextLabel(
                                                            jsonKey:
                                                                fewLeftLabel,
                                                            maxLines: 1,
                                                            softWrap: true,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                (widget.isFromCategoryList
                                                                        ? AppTypography
                                                                              .bodySmall
                                                                        : AppTypography
                                                                              .labelLarge)
                                                                    .copyWith(
                                                                      color: context
                                                                          .colors
                                                                          .statusErrorDefault,
                                                                    ),
                                                          ),
                                                        ),
                                                      SizedBox(
                                                        child: RichText(
                                                          maxLines: 2,
                                                          softWrap: true,
                                                          overflow:
                                                              TextOverflow.clip,
                                                          // maxLines: 1,
                                                          text: TextSpan(
                                                            children: [
                                                              TextSpan(
                                                                style: AppTypography
                                                                    .bodyMedium
                                                                    .copyWith(
                                                                      color: context
                                                                          .colors
                                                                          .foregroundPrimary,
                                                                      decorationThickness:
                                                                          2,
                                                                    ),
                                                                text: attributeValuesLabel(
                                                                  widget
                                                                      .variants![index]
                                                                      .attributeValues,
                                                                  fallbackMeasurement: widget
                                                                      .variants![index]
                                                                      .measurement,
                                                                ),
                                                              ),
                                                              WidgetSpan(
                                                                child: CustomTextLabel(
                                                                  text: "",
                                                                  softWrap:
                                                                      true,
                                                                  //superscript is usually smaller in size
                                                                  // textScaleFactor: 0.7,
                                                                  style: AppTypography
                                                                      .bodyMedium
                                                                      .copyWith(
                                                                        color: context
                                                                            .colors
                                                                            .foregroundPrimary,
                                                                      ),
                                                                ),
                                                              ),
                                                              TextSpan(
                                                                text:
                                                                    double.parse(
                                                                          widget
                                                                              .variants![index]
                                                                              .discountedPrice
                                                                              .toString(),
                                                                        ) !=
                                                                        0
                                                                    ? " | "
                                                                    : "",
                                                                style: TextStyle(
                                                                  color: context
                                                                      .colors
                                                                      .foregroundPrimary,
                                                                ),
                                                              ),
                                                              TextSpan(
                                                                style: AppTypography.bodyMedium.copyWith(
                                                                  color: context
                                                                      .colors
                                                                      .foregroundTertiary,
                                                                  decoration:
                                                                      TextDecoration
                                                                          .lineThrough,
                                                                  decorationThickness:
                                                                      2,
                                                                ),
                                                                text:
                                                                    double.parse(
                                                                          widget
                                                                              .variants![index]
                                                                              .discountedPrice
                                                                              .toString(),
                                                                        ) !=
                                                                        0
                                                                    ? widget
                                                                          .variants![index]
                                                                          .price
                                                                          .toString()
                                                                          .currency
                                                                    : "",
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                      CustomTextLabel(
                                                        text:
                                                            double.parse(
                                                                  widget
                                                                      .variants![index]
                                                                      .discountedPrice
                                                                      .toString(),
                                                                ) !=
                                                                0
                                                            ? widget
                                                                  .variants![index]
                                                                  .discountedPrice
                                                                  .toString()
                                                                  .currency
                                                            : widget
                                                                  .variants![index]
                                                                  .price
                                                                  .toString()
                                                                  .currency,
                                                        softWrap: true,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: AppTypography
                                                            .bodyLarge
                                                            .copyWith(
                                                              color: context
                                                                  .colors
                                                                  .brandBackgroundDefault,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                ProductCartButton(
                                                  productId: widget.product.id
                                                      .toString(),
                                                  productVariantId: widget
                                                      .variants![index]
                                                      .id
                                                      .toString(),
                                                  count:
                                                      int.parse(
                                                            widget
                                                                .variants![index]
                                                                .status
                                                                .toString(),
                                                          ) ==
                                                          0
                                                      ? -1
                                                      : int.parse(
                                                          widget
                                                              .variants![index]
                                                              .cartCount
                                                              .toString(),
                                                        ),
                                                  isUnlimitedStock:
                                                      widget
                                                          .product
                                                          .isUnlimitedStock ==
                                                      "1",
                                                  maximumAllowedQuantity:
                                                      double.parse(
                                                        widget
                                                            .product
                                                            .totalAllowedQuantity
                                                            .toString(),
                                                      ),
                                                  availableStock: double.parse(
                                                    widget
                                                        .variants![index]
                                                        .stock
                                                        .toString(),
                                                  ),
                                                  isGrid: false,
                                                  sellerId: widget
                                                      .product
                                                      .sellerId
                                                      .toString(),
                                                  from: widget.from,
                                                ),
                                              ],
                                            );
                                          },
                                          separatorBuilder:
                                              (
                                                BuildContext context,
                                                int index,
                                              ) {
                                                return Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    vertical: Constant.size7,
                                                  ),
                                                  child: getDivider(
                                                    color: context
                                                        .colors
                                                        .foregroundTertiary
                                                        .withValues(alpha: 0.3),
                                                    height: 5,
                                                  ),
                                                );
                                              },
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          }
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: Constant.borderRadius5,
                          color: Theme.of(context).scaffoldBackgroundColor,
                        ),
                        margin: EdgeInsetsDirectional.only(end: 5),
                        child: Container(
                          padding: widget.variants!.length > 1
                              ? EdgeInsets.zero
                              : EdgeInsets.all(5),
                          alignment: AlignmentDirectional.center,
                          height: 35,
                          child: Row(
                            mainAxisSize: .min,
                            crossAxisAlignment: .center,
                            mainAxisAlignment: .center,
                            children: [
                              if (widget.variants!.length > 1) Spacer(),
                              if (widget.variants!.length > 1)
                                Expanded(
                                  flex: widget.isFromCategoryList ? 18 : 22,
                                  child: Padding(
                                    padding: EdgeInsetsDirectional.only(
                                      start: 5,
                                    ),
                                    child: CustomTextLabel(
                                      text: attributeValuesLabel(
                                        widget.variants![0].attributeValues,
                                        fallbackMeasurement:
                                            widget.variants![0].measurement,
                                      ),
                                      style: variantStyle.copyWith(
                                        color: context.colors.foregroundPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              if (widget.variants!.length == 1)
                                Expanded(
                                  child: CustomTextLabel(
                                    text: attributeValuesLabel(
                                      widget.variants![0].attributeValues,
                                      fallbackMeasurement:
                                          widget.variants![0].measurement,
                                    ),
                                    style: variantStyle.copyWith(
                                      color: context.colors.foregroundPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              if (widget.variants!.length > 1)
                                Expanded(
                                  flex: 7,
                                  child: Padding(
                                    padding: EdgeInsetsDirectional.only(
                                      start: widget.isFromCategoryList ? 2 : 5,
                                      end: 5,
                                    ),
                                    child: defaultImg(
                                      image: AppAssets.icDropDownIcon,
                                      height: 10,
                                      width: 10,
                                      boxFit: BoxFit.cover,
                                      iconColor:
                                          context.colors.foregroundPrimary,
                                    ),
                                  ),
                                ),
                              if (widget.variants!.length > 1) Spacer(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              getSizedBox(height: 5),
              getDivider(
                color: context.colors.foregroundTertiary.withValues(alpha: 0.3),
                height: 1,
                thickness: 1,
              ),
              getSizedBox(height: 5),
              Container(
                width: double.maxFinite,
                child: ProductCartButton(
                  productId: widget.product.id.toString(),
                  productVariantId: widget
                      .variants![selectedVariantItemProvider.getSelectedIndex()]
                      .id
                      .toString(),
                  count:
                      int.tryParse(
                            widget
                                .variants![selectedVariantItemProvider
                                    .getSelectedIndex()]
                                .status
                                .toString(),
                          ) ==
                          0
                      ? -1
                      : int.parse(
                          widget
                              .variants![selectedVariantItemProvider
                                  .getSelectedIndex()]
                              .cartCount
                              .toString(),
                        ),
                  isUnlimitedStock: widget.product.isUnlimitedStock == "1",
                  maximumAllowedQuantity: double.parse(
                    widget.product.totalAllowedQuantity.toString(),
                  ),
                  availableStock: double.parse(
                    widget
                        .variants![selectedVariantItemProvider
                            .getSelectedIndex()]
                        .stock
                        .toString(),
                  ),
                  isGrid: widget.isGrid,
                  sellerId: widget.product.sellerId.toString(),
                  from: widget.from,
                  isFromCategoryList: widget.isFromCategoryList,
                ),
              ),
            ],
          );
        } else {
          return const SizedBox.shrink();
        }
      },
    );
  }
}

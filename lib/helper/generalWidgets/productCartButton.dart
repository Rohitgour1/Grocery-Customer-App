import 'package:project/helper/utils/generalImports.dart';

class ProductCartButton extends StatefulWidget {
  final int count;
  final String productId;
  final String sellerId;
  final String productVariantId;
  final bool isUnlimitedStock;
  final double maximumAllowedQuantity;
  final double availableStock;
  final String from;
  final bool isGrid;
  final bool isFromCategoryList;

  const ProductCartButton({
    Key? key,
    required this.count,
    required this.productId,
    required this.productVariantId,
    required this.isUnlimitedStock,
    required this.maximumAllowedQuantity,
    required this.availableStock,
    required this.isGrid,
    required this.from,
    required this.sellerId,
    this.isFromCategoryList = false,
  }) : super(key: key);

  @override
  State<ProductCartButton> createState() => _ProductCartButtonState();
}

class _ProductCartButtonState
    extends State<ProductCartButton> /*with TickerProviderStateMixin*/ {
  late AnimationController animationController;
  late Animation animation;
  int currentState = 0;

  /// One path for all three writes below — first add, decrement, increment.
  ///
  /// A seller clash is the only outcome needing anything from the widget layer;
  /// the provider has already told the shopper about a refusal or a failure.
  Future<void> _setQuantity(
    BuildContext context,
    int quantity, {
    bool enforceCartLimit = false,
  }) async {
    final CartWriteResult result = await context
        .read<CartListProvider>()
        .setQuantity(
          context: context,
          productId: widget.productId,
          productVariantId: widget.productVariantId,
          sellerId: widget.sellerId,
          quantity: quantity,
          isUnlimitedStock: widget.isUnlimitedStock,
          maximumAllowedQuantity: widget.maximumAllowedQuantity,
          availableStock: widget.availableStock,
          from: widget.from,
          enforceCartLimit: enforceCartLimit,
        );

    if (result != CartWriteResult.sellerMismatch || !context.mounted) return;

    await showSellerMismatchDialog(
      context: context,
      productId: widget.productId,
      productVariantId: widget.productVariantId,
      sellerId: widget.sellerId,
      quantity: quantity,
      isUnlimitedStock: widget.isUnlimitedStock,
      maximumAllowedQuantity: widget.maximumAllowedQuantity,
      availableStock: widget.availableStock,
      from: widget.from,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Smaller sizes for category list screen
    final double buttonHeight = widget.isFromCategoryList ? 28 : 35;
    final double buttonWidth = widget.isFromCategoryList
        ? context.width * 0.20
        : context.width * 0.25;
    final double iconSize = widget.isFromCategoryList ? 16 : 20;
    final TextStyle labelStyle = widget.isFromCategoryList
        ? AppTypography.labelSmall
        : AppTypography.labelLarge;

    return Consumer<CartListProvider>(
      builder: (context, cartListProvider, child) {
        return (int.parse(
                      cartListProvider.getItemCartItemQuantity(
                        widget.productId,
                        widget.productVariantId,
                      ),
                    ) ==
                    0 &&
                widget.count != -1)
            ? GestureDetector(
                onTap: () => _setQuantity(context, 1, enforceCartLimit: true),
                child: Container(
                  alignment: AlignmentDirectional.center,
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isFromCategoryList
                        ? Constant.size5
                        : Constant.size10,
                  ),
                  decoration: BoxDecoration(
                    color: context.appPalette.brandSplashTint,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  height: buttonHeight,
                  width: buttonWidth,
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: Row(
                      mainAxisAlignment: .center,
                      crossAxisAlignment: .center,
                      children: [
                        defaultImg(
                          image: AppAssets.productCartIcon,
                          iconColor: context.colors.brandBackgroundDefault,
                          height: iconSize,
                          width: iconSize,
                        ),
                        getSizedBox(width: widget.isFromCategoryList ? 3 : 5),
                        CustomTextLabel(
                          jsonKey: addToCartLabel,
                          style: labelStyle.copyWith(
                            color: context.colors.foregroundPrimary.withValues(
                              alpha: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : (int.parse(
                        cartListProvider.getItemCartItemQuantity(
                          widget.productId,
                          widget.productVariantId,
                        ),
                      ) !=
                      0 &&
                  widget.count != -1)
            ? Align(
                // Callers box this in a full-width parent; the counter is
                // content-sized, so without this it stretches.
                alignment: AlignmentDirectional.centerEnd,
                child: CartQuantityStepper(
                  productId: widget.productId,
                  productVariantId: widget.productVariantId,
                  sellerId: widget.sellerId,
                  isUnlimitedStock: widget.isUnlimitedStock,
                  maximumAllowedQuantity: widget.maximumAllowedQuantity,
                  availableStock: widget.availableStock,
                  from: widget.from,
                ),
              )
            : Container(
                alignment: Alignment.center,
                padding: EdgeInsets.only(
                  top: widget.isFromCategoryList ? 5 : 7,
                  bottom: widget.isFromCategoryList ? 5 : 7,
                ),
                child: CustomTextLabel(
                  jsonKey: outOfStockLabel,
                  style:
                      (widget.isFromCategoryList
                              ? AppTypography.labelSmall
                              : AppTypography.titleSmall)
                          .copyWith(color: context.colors.statusErrorDefault),
                ),
              );
      },
    );
  }
}

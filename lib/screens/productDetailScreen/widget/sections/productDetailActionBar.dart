import 'package:project/helper/utils/generalImports.dart';

/// Product detail — persistent bottom action bar.
///
/// Two states, per the design:
///
/// * not in the cart (Figma node 510:6188) — a full-width "Add to Cart". No
///   price here: nothing has been chosen yet, so the bar is all call-to-action.
///   The design pairs this with "Buy Now", which is held back for a later
///   release, so the one button takes the whole width rather than leaving a
///   gap where the second used to sit.
/// * in the cart (Figma node 1985:9205) — the selected variant's pricing, then
///   the quantity stepper. The cart shortcut and its item-count badge used to
///   sit at the start of this row; the design moved that job to the floating
///   [CartOverlay] pill above the bar, which shows what is in the cart rather
///   than just how much of it there is.
///
/// Always visible, so the price for the variant you picked is never scrolled
/// off screen.
///
/// The stepper is the shared [ProductCartButton]: it owns stock limits, the
/// allowed-quantity cap and the single-seller cart rule, so this bar stays
/// presentational and cannot drift from cart behaviour elsewhere. The empty
/// state's button goes through [CartListProvider.setQuantity] for the same
/// reason.
class ProductDetailActionBar extends StatefulWidget {
  /// Height of the bar above the bottom safe area, so a screen can float the
  /// [CartOverlay] pill directly over it without measuring: 16 + the 48pt
  /// stepper + 16.
  ///
  /// The empty state's button is 52 rather than 48, so a page whose product is
  /// not in the cart while other products are sits the pill 4pt lower than the
  /// design's 16pt gap. Not worth threading the variant's cart state out to the
  /// screen to correct.
  static const double cartedHeight = 80;

  final ProductData product;

  const ProductDetailActionBar({super.key, required this.product});

  @override
  State<ProductDetailActionBar> createState() => _ProductDetailActionBarState();
}

class _ProductDetailActionBarState extends State<ProductDetailActionBar> {
  /// Both buttons hit the network before anything on screen changes, so
  /// without this a second tap queues a second add.
  bool _isWriting = false;

  ProductData get product => widget.product;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        // Figma lifts the bar with a shadow alone. The hairline stays because
        // a 4% black shadow is invisible against a dark surface, and without
        // it the bar would merge into the content behind it in dark mode.
        border: BorderDirectional(
          top: BorderSide(color: context.colors.borderSubtle),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, -12),
            blurRadius: 16,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Consumer3<
                SelectedVariantItemProvider,
                CartListProvider,
                CartProvider
              >(
                builder:
                    (
                      context,
                      selectedVariantItemProvider,
                      cartList,
                      cartProvider,
                      _,
                    ) {
                      final int index = selectedVariantItemProvider
                          .getSelectedIndex();
                      final ProductDetailVariants variant =
                          product.variants[index];

                      // A disabled variant keeps the carted layout:
                      // ProductCartButton renders "Out of Stock" where the
                      // stepper would go, and offering "Buy Now" for something
                      // unbuyable would be worse.
                      final bool isDisabled = int.parse(variant.status) == 0;

                      // An add-on product sits in the cart once per set of
                      // picks, so the bar follows the row matching what is
                      // selected right now rather than the whole variant.
                      final List<String>? addonIds = product.hasAddons
                          ? context.watch<AddonSelectionCubit>().state.selectedIds
                          : null;

                      final CartItem? line = addonIds == null
                          ? null
                          : cartProvider.lineFor(
                              productId: product.id.toString(),
                              productVariantId: variant.id.toString(),
                              addonIds: addonIds,
                            );

                      final int inCart = product.hasAddons
                          ? int.tryParse(line?.qty ?? "0") ?? 0
                          : int.tryParse(
                                  cartList.getItemCartItemQuantity(
                                    product.id.toString(),
                                    variant.id.toString(),
                                  ),
                                ) ??
                                0;

                      if (!isDisabled && inCart == 0) {
                        return _buildEmptyState(context, variant);
                      }
                      return _buildCartedState(
                        context,
                        variant,
                        isDisabled,
                        inCart,
                        line?.cartId,
                      );
                    },
              ),
        ),
      ),
    );
  }

  /// Figma node 510:6188, minus the "Buy Now" half.
  Widget _buildEmptyState(BuildContext context, ProductDetailVariants variant) {
    return SizedBox(
      width: double.infinity,
      child: _buildButton(
        context,
        jsonKey: addToCartLabel,
        onTap: () => _addFirstUnit(context, variant),
      ),
    );
  }

  /// Add-ons are picked on the page, so this reads [AddonSelectionCubit].
  Future<void> _addFirstUnit(
    BuildContext context,
    ProductDetailVariants variant,
  ) async {
    if (!product.hasAddons) {
      return _setQuantity(context, variant, 1, enforceCartLimit: true);
    }

    final AddonSelectionCubit addons = context.read<AddonSelectionCubit>();

    await _setQuantity(
      context,
      variant,
      1,
      enforceCartLimit: true,
      selectedAddons: addons.selectedOptions,
    );
  }

  /// Figma node 1985:9205.
  Widget _buildCartedState(
    BuildContext context,
    ProductDetailVariants variant,
    bool isDisabled,
    int inCart,
    String? cartId,
  ) {
    return Row(
      spacing: 16,
      children: [
        Expanded(child: _buildPricing(context, variant)),
        if (isDisabled)
          CustomTextLabel(
            jsonKey: outOfStockLabel,
            style: AppTypography.titleSmall.copyWith(
              color: context.colors.statusErrorDefault,
            ),
          )
        else
          _buildStepper(context, variant, inCart, cartId),
      ],
    );
  }

  /// Figma node 510:6152 — detail-only stepper.
  ///
  /// Deliberately not the shared [ProductCartButton]: that one is sized by
  /// `isGrid` / `isFromCategoryList` for listings and cards, and this design has
  /// no equivalent of either, so restyling it would drag every product tile in
  /// the app along. Cart *rules* still cannot drift — the writes below go
  /// through [CartListProvider.setQuantity], which owns the stock, unlimited-
  /// stock and allowed-quantity guards. Only the visuals are local.
  Widget _buildStepper(
    BuildContext context,
    ProductDetailVariants variant,
    int quantity,
    String? cartId,
  ) {
    return Container(
      height: 48,
      // 5, not the design's 6: Flutter draws a border inside the box and then
      // pads inside that, so 1 + 6 + 36 + 6 + 1 overflows the 48pt track by 2.
      // Figma centres its stroke instead, which is why its own numbers add up
      // there and not here. Shaving the track's padding keeps both the outer
      // height and the 36pt tiles, which are the parts you can see.
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepButton(
            context,
            icon: AppAssets.cartRemoveIcon,
            // 0 removes the line, which flips the bar back to its empty state.
            onTap: () =>
                _setQuantity(context, variant, quantity - 1, cartId: cartId),
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 40),
            alignment: Alignment.center,
            child: CustomTextLabel(
              text: quantity.toString(),
              maxLines: 1,
              style: AppTypography.titleMedium.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
          ),
          _stepButton(
            context,
            icon: AppAssets.cartAddIcon,
            onTap: () =>
                _setQuantity(context, variant, quantity + 1, cartId: cartId),
          ),
        ],
      ),
    );
  }

  /// White tile on the grey track. Surface over surfaceSubtle rather than a
  /// literal white, so the pair inverts together in dark mode.
  Widget _stepButton(
    BuildContext context, {
    required String icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _isWriting ? null : onTap,
      child: Container(
        height: 36,
        width: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.surfaceDefault,
          borderRadius: BorderRadius.circular(12),
        ),
        child: defaultImg(
          image: icon,
          height: 24,
          width: 24,
          iconColor: context.colors.foregroundPrimary,
        ),
      ),
    );
  }

  /// 52pt button on the design's 16pt radius. The component layer carries these
  /// tokens directly because Figma models the button itself, not a surface.
  Widget _buildButton(
    BuildContext context, {
    required String jsonKey,
    required VoidCallback onTap,
  }) {
    final KigenComponentColors component = context.colors.component;

    return GestureDetector(
      onTap: _isWriting ? null : onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: component.buttonPrimaryBackgroundDefault,
          borderRadius: BorderRadius.circular(16),
        ),
        child: CustomTextLabel(
          jsonKey: jsonKey,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelLarge.copyWith(
            color: component.buttonPrimaryForegroundDefault,
          ),
        ),
      ),
    );
  }

  /// One path for every write on this bar — the first add and both stepper
  /// taps. [enforceCartLimit] only on the first add: the cap counts distinct
  /// items, so applying it to a stepper tap would block raising the quantity of
  /// something already in the cart.
  Future<void> _setQuantity(
    BuildContext context,
    ProductDetailVariants variant,
    int quantity, {
    bool enforceCartLimit = false,
    List<AddonOption>? selectedAddons,
    String? cartId,
  }) async {
    if (_isWriting) return;
    setState(() => _isWriting = true);
    try {
      final CartWriteResult result = await context
          .read<CartListProvider>()
          .setQuantity(
            context: context,
            productId: product.id.toString(),
            productVariantId: variant.id.toString(),
            sellerId: product.sellerId.toString(),
            quantity: quantity,
            isUnlimitedStock: product.isUnlimitedStock == "1",
            maximumAllowedQuantity: double.parse(
              product.totalAllowedQuantity.toString(),
            ),
            availableStock: double.parse(variant.stock),
            from: "product_details",
            enforceCartLimit: enforceCartLimit,
            selectedAddons: selectedAddons,
            cartId: cartId,
          );

      // added, rejected and failed all need nothing more here: the bar rebuilds
      // itself off the provider, and the shopper has already been told why a
      // refusal was refused. Only a seller clash is silent, because resolving
      // it is the shopper's call.
      if (result != CartWriteResult.sellerMismatch || !context.mounted) return;

      await showSellerMismatchDialog(
        context: context,
        productId: product.id.toString(),
        productVariantId: variant.id.toString(),
        sellerId: product.sellerId.toString(),
        quantity: quantity,
        isUnlimitedStock: product.isUnlimitedStock == "1",
        maximumAllowedQuantity: double.parse(
          product.totalAllowedQuantity.toString(),
        ),
        availableStock: double.parse(variant.stock),
        from: "product_details",
        selectedAddons: selectedAddons,
      );
    } finally {
      if (mounted) setState(() => _isWriting = false);
    }
  }

  /// Figma node 1979:8255 — what the shopper pays, what it was, and the saving.
  ///
  /// Replaces the unit + price pair this bar used to show. The unit is not lost:
  /// on a multi-variant product the variant selector above names it, and on a
  /// single-variant one it was never a choice to begin with. The crossed price
  /// and the saving only render when there is a discount, so a full-price
  /// product keeps a single line rather than an empty one.
  Widget _buildPricing(BuildContext context, ProductDetailVariants variant) {
    final bool hasDiscount = variant.discountedPrice.toDouble != 0.0;
    // Add-ons are per-unit, so `watch` keeps the quote moving with the ticks.
    final double addonTotal = product.hasAddons
        ? context.watch<AddonSelectionCubit>().addonTotal
        : 0;
    final double base =
        (hasDiscount ? variant.discountedPrice : variant.price).toDouble;
    final String finalPrice = (base + addonTotal).toString().currency;

    final double discountPercentage = hasDiscount
        ? variant.price.toDouble.calculateDiscountPercentage(
            variant.discountedPrice.toDouble,
          )
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Row(
          spacing: 4,
          children: [
            Flexible(
              child: CustomTextLabel(
                text: finalPrice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            if (hasDiscount)
              Flexible(
                child: CustomTextLabel(
                  text: variant.price.currency,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.colors.foregroundSecondary,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: context.colors.foregroundSecondary,
                  ),
                ),
              ),
          ],
        ),
        if (discountPercentage > 0.0)
          CustomTextLabel(
            text:
                "${discountPercentage.toStringAsFixed(0)}% ${getTranslatedValue(context, offLabel)}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMediumProminent.copyWith(
              color: context.colors.statusSuccessDefault,
            ),
          ),
      ],
    );
  }
}

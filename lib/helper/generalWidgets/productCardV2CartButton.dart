import 'package:project/helper/utils/generalImports.dart';

/// Home redesign - compact add-to-cart control (Product Card V2 / Medium).
///
/// Pixel-perfect implementation of the Figma "Add To Cart Button"
/// (node 2484:6619):
/// - multi-variant: two-tier "+ / N Opt" counter (node 429:6586) → opens the
///   variant sheet.
/// - single variant, qty 0: green "+" button → adds to cart.
/// - single variant, qty > 0: horizontal "- / qty / +" stepper.
///
/// Reuses [CartListProvider] so all cart rules (max limit, guest cart,
/// seller mismatch, stock) stay intact. Shared by both the grid card
/// ([HomeScreenProductListItem]) and the horizontal medium card
/// ([ProductCardMedium]).
class ProductCardV2CartButton extends StatelessWidget {
  final ProductListItem product;
  final Variants variant;
  final bool multiVariant;
  final int optionCount;
  final String? heroTag;

  const ProductCardV2CartButton({
    super.key,
    required this.product,
    required this.variant,
    required this.multiVariant,
    required this.optionCount,
    this.heroTag,
  });

  /// Product-level: no variant payload carries `is_unlimited_stock`, and an
  /// unlimited product ships `stock: 0`.
  bool get _isUnlimitedStock => product.isUnlimitedStock.toString() == "1";
  bool get _isFood => Constant.session.getModuleId() == Constant.foodModuleId;

  /// Known-customisable: a fetch this session found groups, or a cart line
  /// carries add-ons. Anything else needs the tap's fetch to find out.
  bool _isCustomisable(BuildContext context) {
    if (!_isFood) return false;
    final String id = product.id.toString();
    if (ProductAddonGroupsCubit.cachedGroups(id)?.isNotEmpty ?? false) {
      return true;
    }
    return context.watch<CartProvider>().hasCustomisedLine(id);
  }

  double get _availableStock => variant.stock.toString().toDouble;
  double get _maxAllowed => product.totalAllowedQuantity.toString().toDouble;

  @override
  Widget build(BuildContext context) {
    if (multiVariant) {
      return _buildVariantButton(context);
    }

    return Consumer<CartListProvider>(
      builder: (context, cartListProvider, _) {
        final int qty =
            int.tryParse(
              cartListProvider.getItemCartItemQuantity(
                product.id.toString(),
                variant.id.toString(),
              ),
            ) ??
            0;
        // Add-ons ride the product, not the variant, so a customisable product
        // is stepped in the sheet: the card would add units without them.
        if (qty > 0 && !_isCustomisable(context)) return _stepper(context);

        if (qty == 0) {
          // Out of stock: variant disabled (status "0", the same signal the
          // product-detail screen uses) or no stock left. Hide the add button so
          // it agrees with the card's "Out of stock" label.
          final bool disabled = variant.status.toString() == "0";
          final bool outOfStock =
              disabled || (!_isUnlimitedStock && _availableStock <= 0);
          if (outOfStock) return const SizedBox.shrink();
        }

        if (_isFood) return _FoodAddButton(card: this);
        return _plusButton(
          context,
          onTap: () => _changeQty(context, cartListProvider, 1),
        );
      },
    );
  }

  /// Outlined "+" for a single-variant product with nothing in the cart
  /// (Figma node 69:1404). An outline on the card's own white, not the solid
  /// brand chip it used to be: the tile behind it already carries the product
  /// photo, so a filled square fought with it.
  Widget _plusButton(
    BuildContext context, {
    required VoidCallback onTap,
    bool busy = false,
  }) {
    final Color brand = context.colors.brandForegroundDefault;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: GestureDetector(
        onTap: onTap,
        // 4 all round on a 24pt glyph, plus the 1pt stroke Flutter insets for,
        // is the design's 32pt content box inside its outside-aligned stroke —
        // 34 overall, which is what the frame measures.
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: context.colors.backgroundDefault,
            border: Border.all(
              color: context.colors.component.buttonPrimaryBorderDefault,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: busy
              ? SizedBox(
                  height: 24,
                  width: 24,
                  child: Center(
                    child: SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: brand,
                      ),
                    ),
                  ),
                )
              : defaultImg(
                  image: AppAssets.addIcon,
                  height: 24,
                  width: 24,
                  iconColor: brand,
                ),
        ),
      ),
    );
  }

  Widget _stepper(BuildContext context) {
    // Aligned like [_plusButton]: the card pins this between both edges, so
    // without it the counter stretches instead of hugging its content.
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: CartQuantityStepper(
        productId: product.id.toString(),
        productVariantId: variant.id.toString(),
        sellerId: product.sellerId.toString(),
        isUnlimitedStock: _isUnlimitedStock,
        maximumAllowedQuantity: _maxAllowed,
        availableStock: _availableStock,
      ),
    );
  }

  /// Two-tier "+ / N Opt" counter for products with multiple variants
  /// (Figma node 429:6586). Tapping opens the "Choose Variant" bottom sheet so
  /// the user can add any pack size inline (instead of leaving for the product
  /// detail screen).
  Widget _buildVariantButton(BuildContext context) {
    final KigenComponentColors component = context.colors.component;
    final Color brand = context.colors.brandForegroundDefault;

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showChooseVariantBottomSheet(context, product),
        // Hug, both axes, exactly as the design frame is set: no width or
        // height of its own. Figma's 40 x 34 is the measurement of this content
        // at this type scale, not a box the content was poured into — an
        // earlier pass read those numbers as a fixed frame and scaled them off
        // the card, which is why the badge kept coming out the wrong size.
        child: Container(
          // The outline is a foreground decoration, not part of the background
          // one. As a background border it both insets the child by its width
          // and leaves the tinted band filling the corner ring underneath the
          // arc, which is what broke the two top corners. Painting it over the
          // child instead means the band clips to the same radius the stroke
          // follows — and it matches the design's "Alignment: Outside" stroke,
          // which does not eat into the content either.
          //
          // antiAliasWithSaveLayer rather than antiAlias: the band meets the
          // clip edge along those corners, and a plain anti-aliased clip leaves
          // a hairline seam there.
          clipBehavior: Clip.antiAliasWithSaveLayer,
          decoration: BoxDecoration(
            color: context.colors.backgroundDefault,
            borderRadius: BorderRadius.circular(8),
          ),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: component.buttonPrimaryBorderDefault),
            borderRadius: BorderRadius.circular(8),
          ),
          // IntrinsicWidth is what actually makes the hug work. A Column set to
          // stretch takes the *incoming* max width, not its children's — and
          // the callers pin this overlay start-and-end, so that max is the
          // whole card. Hence the badge spanning the tile. Measuring the
          // children first gives the text row's width to the column, and the
          // band then stretches to that.
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              // Both rows are full-width in the design; the frame's flex-start
              // is about its own children, which are stretched.
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tinted band carrying the "+", zero padding, so the band is the
                // glyph's own 18. The button is an outline, so the brand colour
                // lives in the glyph and this wash rather than in a solid bar.
                ColoredBox(
                  color: context.colors.brandBackgroundSubtle,
                  child: Center(
                    child: defaultImg(
                      image: AppAssets.addIcon,
                      height: 18,
                      width: 18,
                      iconColor: brand,
                    ),
                  ),
                ),
                // 6 each side, and no bottom padding: labelSmall's 16pt line box
                // already carries ~2.5pt of leading under the glyphs, which is
                // the design's 2pt. That lands the hug at Figma's 34 exactly.
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6, end: 6),
                  child: CustomTextLabel(
                    text:
                        "$optionCount ${getTranslatedValue(context, optLabel)}",
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: AppTypography.labelSmall.copyWith(color: brand),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _changeQty(
    BuildContext context,
    CartListProvider cartListProvider,
    int delta,
  ) async {
    final int currentQty =
        int.tryParse(
          cartListProvider.getItemCartItemQuantity(
            product.id.toString(),
            variant.id.toString(),
          ),
        ) ??
        0;

    if (delta > 0) {
      final int totalItems = context.read<CartProvider>().totalItemsCount;
      if (currentQty == 0 &&
          totalItems >= int.parse(Constant.maxAllowItemsInCart)) {
        showMessage(
          context,
          getTranslatedValue(
            context,
            maximumProductsQuantityLimitReachedMessageLabel,
          ),
          MessageType.success,
        );
        return;
      }
    }

    final CartWriteResult value = await cartListProvider.setQuantity(
      context: context,
      productId: product.id.toString(),
      productVariantId: variant.id.toString(),
      sellerId: product.sellerId.toString(),
      quantity: currentQty + delta,
      isUnlimitedStock: _isUnlimitedStock,
      maximumAllowedQuantity: _maxAllowed,
      availableStock: _availableStock,
    );

    if (value == CartWriteResult.sellerMismatch && context.mounted) {
      await showSellerMismatchDialog(
        context: context,
        productId: product.id.toString(),
        productVariantId: variant.id.toString(),
        sellerId: product.sellerId.toString(),
        quantity: currentQty + delta,
        isUnlimitedStock: _isUnlimitedStock,
        maximumAllowedQuantity: _maxAllowed,
        availableStock: _availableStock,
      );
    }
  }
}

/// A food add from a card: nothing in a list payload says whether the product
/// has add-ons, so the tap fetches its groups and then customises or adds.
class _FoodAddButton extends StatefulWidget {
  final ProductCardV2CartButton card;

  const _FoodAddButton({required this.card});

  @override
  State<_FoodAddButton> createState() => _FoodAddButtonState();
}

class _FoodAddButtonState extends State<_FoodAddButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    final String id = widget.card.product.id.toString();

    List<AddonGroup>? groups = ProductAddonGroupsCubit.cachedGroups(id);
    bool failed = false;
    if (groups == null) {
      setState(() => _busy = true);
      final ProductAddonGroupsCubit cubit = ProductAddonGroupsCubit();
      await cubit.load(productId: id);
      groups = cubit.state.groups;
      failed = cubit.state.status == ProductAddonGroupsStatus.failed;
      await cubit.close();
      if (!mounted) return;
      setState(() => _busy = false);
    }

    if (!context.mounted) return;
    // A failed fetch opens the sheet rather than adding: it retries there, and
    // a silent add would drop add-ons the product may have.
    if (groups.isNotEmpty || failed) {
      showChooseVariantBottomSheet(context, widget.card.product);
      return;
    }
    await widget.card._changeQty(context, context.read<CartListProvider>(), 1);
  }

  @override
  Widget build(BuildContext context) =>
      widget.card._plusButton(context, onTap: _tap, busy: _busy);
}

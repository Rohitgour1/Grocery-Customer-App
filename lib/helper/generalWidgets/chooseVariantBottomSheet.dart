import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Variant list for a multi-variant product, plus the product's add-on groups
/// in the food module. Add-on picks apply to whichever variant is added next.
void showChooseVariantBottomSheet(
  BuildContext context,
  ProductListItem product, {
  bool skipRepeat = false,
}) {
  final CartItem? previous = skipRepeat ? null : _lastLineFor(context, product);
  if (previous != null) {
    showRepeatCustomizationBottomSheet(context, product, previous);
    return;
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ChooseVariantSheet(product: product),
  );
}

/// The most recent cart line for this product, which is what "repeat previous
/// customization" offers. Food only — no other module has add-ons to repeat.
CartItem? _lastLineFor(BuildContext context, ProductListItem product) {
  if (Constant.session.getModuleId() != Constant.foodModuleId) return null;

  // Highest row id, not list order: the cart response is not ordered by
  // insertion, so the newest combination can arrive anywhere in it.
  CartItem? newest;
  int newestId = -1;
  for (final CartItem c in context.read<CartProvider>().cartItems) {
    if (c.productId.toString() != product.id.toString()) continue;
    final int id = int.tryParse(c.cartId) ?? -1;
    if (newest == null || id > newestId) {
      newest = c;
      newestId = id;
    }
  }
  return newest;
}

class _ChooseVariantSheet extends StatefulWidget {
  final ProductListItem product;

  const _ChooseVariantSheet({required this.product});

  @override
  State<_ChooseVariantSheet> createState() => _ChooseVariantSheetState();
}

class _ChooseVariantSheetState extends State<_ChooseVariantSheet> {
  String? _variantId;
  int _qty = 1;
  bool _isWriting = false;

  ProductListItem get product => widget.product;

  bool get _isFoodModule =>
      Constant.session.getModuleId() == Constant.foodModuleId;

  List<Variants> get _variants =>
      (product.variants ?? []).where((v) => v.status != "0").toList();

  bool _inStock(Variants v) =>
      product.isUnlimitedStock.toString() == "1" ||
      v.stock.toString().toDouble > 0;

  @override
  void initState() {
    super.initState();
    if (!_isFoodModule) return;
    final Iterable<Variants> sellable = _variants.where(_inStock);
    if (sellable.isNotEmpty) _variantId = sellable.first.id.toString();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ProductAddonGroupsCubit>(
      create: (_) {
        final ProductAddonGroupsCubit cubit = ProductAddonGroupsCubit();
        if (_isFoodModule) cubit.load(productId: product.id.toString());
        return cubit;
      },
      child: BlocBuilder<ProductAddonGroupsCubit, ProductAddonGroupsState>(
        builder: (context, state) {
          return BlocProvider<AddonSelectionCubit>(
            // Groups arrive after the sheet is on screen; without the signature
            // the provider keeps the cubit it was created with, empty.
            key: ValueKey("addons_${product.id}_${state.signature}"),
            create: (_) => AddonSelectionCubit(groups: state.groups),
            child: _body(context, state),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, ProductAddonGroupsState state) {
    final List<Variants> variants = _variants;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Food turns this into a customise sheet, so the bar names that
            // rather than repeating the variant heading below it.
            BottomSheetTopBar(
              jsonKey: _isFoodModule
                  ? customizeInYourWayLabel
                  : chooseVariantLabel,
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  if (_isFoodModule) ...[
                    const _SectionHeading(
                      titleKey: chooseVariantLabel,
                      subtitleKey: chooseVariantSubtitleLabel,
                    ),
                    getSizedBox(height: 16),
                  ],
                  for (int i = 0; i < variants.length; i++) ...[
                    if (i > 0) getSizedBox(height: 12),
                    _VariantRow(
                      product: product,
                      variant: variants[i],
                      isFood: _isFoodModule,
                      selected: _variantId == variants[i].id.toString(),
                      onSelect: () => setState(
                        () => _variantId = variants[i].id.toString(),
                      ),
                    ),
                  ],
                  if (state.hasGroups) ..._addons(state),
                ],
              ),
            ),
            if (_isFoodModule) _actionBar(context, variants),
          ],
        ),
      ),
    );
  }

  Widget _actionBar(BuildContext context, List<Variants> variants) {
    final Variants? picked = variants
        .where((v) => v.id.toString() == _variantId)
        .firstOrNull;

    return BlocBuilder<AddonSelectionCubit, AddonSelectionState>(
      builder: (context, addons) {
        final double unit = picked == null
            ? 0
            : _variantPrice(picked) +
                  context.read<AddonSelectionCubit>().addonTotal;
        return _SheetActionBar(
          quantity: _qty,
          total: unit * _qty,
          enabled: picked != null && !_isWriting,
          onQuantity: (int next) => setState(() => _qty = next),
          onAdd: () => _addToCart(
            context,
            picked!,
            context.read<AddonSelectionCubit>().selectedOptions,
          ),
        );
      },
    );
  }

  double _variantPrice(Variants v) {
    final double discounted = v.discountedPrice.toString().toDouble;
    return discounted != 0.0 ? discounted : v.price.toString().toDouble;
  }

  Future<void> _addToCart(
    BuildContext context,
    Variants variant,
    List<AddonOption> addons,
  ) async {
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
            quantity: _qty,
            isUnlimitedStock: product.isUnlimitedStock.toString() == "1",
            maximumAllowedQuantity: product.totalAllowedQuantity
                .toString()
                .toDouble,
            availableStock: variant.stock.toString().toDouble,
            enforceCartLimit: true,
            selectedAddons: addons,
          );

      if (!context.mounted) return;
      if (result == CartWriteResult.sellerMismatch) {
        await showSellerMismatchDialog(
          context: context,
          productId: product.id.toString(),
          productVariantId: variant.id.toString(),
          sellerId: product.sellerId.toString(),
          quantity: _qty,
          isUnlimitedStock: product.isUnlimitedStock.toString() == "1",
          maximumAllowedQuantity: product.totalAllowedQuantity
              .toString()
              .toDouble,
          availableStock: variant.stock.toString().toDouble,
          selectedAddons: addons,
        );
      }
      if (context.mounted && result != CartWriteResult.rejected) {
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _isWriting = false);
    }
  }

  List<Widget> _addons(ProductAddonGroupsState state) {
    return [
      for (final AddonGroup group in state.groups) ...[
        getSizedBox(height: 14),
        AddonGroupBand(group: group, padding: EdgeInsets.zero),
      ],
    ];
  }
}

class _SectionHeading extends StatelessWidget {
  final String titleKey;
  final String subtitleKey;

  const _SectionHeading({required this.titleKey, required this.subtitleKey});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        CustomTextLabel(
          jsonKey: titleKey,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.titleMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        Opacity(
          opacity: 0.8,
          child: CustomTextLabel(
            jsonKey: subtitleKey,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLarge.copyWith(
              color: context.colors.foregroundSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _VariantRow extends StatelessWidget {
  final ProductListItem product;
  final Variants variant;

  /// Food picks exactly one variant, so its rows are radios rather than
  /// steppers. Every other module keeps the multi-variant basket.
  final bool isFood;

  final bool selected;
  final VoidCallback onSelect;

  const _VariantRow({
    required this.product,
    required this.variant,
    required this.isFood,
    required this.selected,
    required this.onSelect,
  });

  /// Product-level: no variant carries `is_unlimited_stock`.
  bool get _isUnlimitedStock => product.isUnlimitedStock.toString() == "1";
  double get _availableStock => variant.stock.toString().toDouble;
  double get _maxAllowed => product.totalAllowedQuantity.toString().toDouble;

  /// Products migrated to multi-variant leave the product-level image empty.
  String get _cardImage {
    final String cover = (product.imageUrl ?? "").trim();
    if (cover.isNotEmpty && cover != "null") return cover;
    return variant.firstImage;
  }

  @override
  Widget build(BuildContext context) {
    final bool hasDiscount = variant.discountedPrice.toString().toDouble != 0.0;
    final String finalPrice = _trimZeroDecimals(
      (hasDiscount
              ? variant.discountedPrice.toString()
              : variant.price.toString())
          .currency,
    );
    final String crossedPrice = _trimZeroDecimals(
      variant.price.toString().currency,
    );
    final double discountPercentage = hasDiscount
        ? variant.price.toString().toDouble.calculateDiscountPercentage(
            variant.discountedPrice.toString().toDouble,
          )
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border.all(color: context.colors.borderDefault),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0a000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: context.colors.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            // In front, so the full-bleed photo cannot paint over the edge.
            foregroundDecoration: BoxDecoration(
              border: Border.all(color: context.colors.borderSubtle),
              borderRadius: BorderRadius.circular(8),
            ),
            child: setNetworkImg(
              boxFit: BoxFit.contain,
              image: _cardImage,
              height: double.infinity,
              width: double.infinity,
            ),
          ),
          getSizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextLabel(
                  text: _measurementText(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
                getSizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: CustomTextLabel(
                        text: finalPrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                    if (hasDiscount) ...[
                      getSizedBox(width: 6),
                      Flexible(
                        child: CustomTextLabel(
                          text: crossedPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            color: context.colors.foregroundTertiary,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: context.colors.foregroundTertiary,
                          ),
                        ),
                      ),
                    ],
                    if (discountPercentage > 0.0) ...[
                      getSizedBox(width: 6),
                      Flexible(
                        child: CustomTextLabel(
                          text:
                              "${discountPercentage.toStringAsFixed(0)}% ${getTranslatedValue(context, offLabel)}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: context.colors.brandForegroundDefault,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          getSizedBox(width: 12),
          _buildControl(context),
        ],
      ),
    );
  }

  Widget _buildControl(BuildContext context) {
    if (isFood) return _buildRadio(context);

    final Color primary = context.colors.brandBackgroundDefault;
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
        if (qty == 0) {
          final bool outOfStock = !_isUnlimitedStock && _availableStock <= 0;
          if (outOfStock) {
            return CustomTextLabel(
              jsonKey: outOfStockLabel,
              style: AppTypography.bodySmall.copyWith(
                color: context.colors.statusErrorDefault,
              ),
            );
          }
          return GestureDetector(
            onTap: () => _changeQty(context, cartListProvider, 1),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border.all(color: primary),
                borderRadius: BorderRadius.circular(8),
              ),
              child: defaultImg(
                image: AppAssets.addIcon,
                height: 18,
                width: 18,
                iconColor: primary,
              ),
            ),
          );
        }

        return CartQuantityStepper(
          productId: product.id.toString(),
          productVariantId: variant.id.toString(),
          sellerId: product.sellerId.toString(),
          isUnlimitedStock: _isUnlimitedStock,
          maximumAllowedQuantity: _maxAllowed,
          availableStock: _availableStock,
        );
      },
    );
  }

  /// Selection only — nothing is written until the footer's Add to Cart.
  Widget _buildRadio(BuildContext context) {
    if (!_inStock) {
      return CustomTextLabel(
        jsonKey: outOfStockLabel,
        style: AppTypography.bodySmall.copyWith(
          color: context.colors.statusErrorDefault,
        ),
      );
    }

    return SizedBox.square(
      dimension: 22,
      child: CustomRadio<bool>(
        value: true,
        groupValue: selected,
        activeColor: context.colors.brandBackgroundDefault,
        inactiveColor: context.colors.foregroundSecondary,
        onChanged: selected ? null : (_) => onSelect(),
      ),
    );
  }

  bool get _inStock => _isUnlimitedStock || _availableStock > 0;

  /// "₹118.00" -> "₹118", leaving separators and symbol intact.
  String _trimZeroDecimals(String price) {
    if (Constant.decimalPoints.toString() == "0") return price;
    return price.replaceFirst(RegExp(r'([.,])0+(?=\D*$)'), '');
  }

  String _measurementText() {
    return attributeValuesLabel(
      variant.attributeValues,
      fallbackMeasurement: variant.measurement,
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

    // Only this path creates a line, so only it can carry the add-ons.
    final AddonSelectionCubit addons = context.read<AddonSelectionCubit>();
    final List<AddonOption> picked = addons.selectedOptions;

    final CartWriteResult value = await cartListProvider.setQuantity(
      context: context,
      productId: product.id.toString(),
      productVariantId: variant.id.toString(),
      sellerId: product.sellerId.toString(),
      quantity: currentQty + delta,
      isUnlimitedStock: _isUnlimitedStock,
      maximumAllowedQuantity: _maxAllowed,
      availableStock: _availableStock,
      selectedAddons: picked,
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
        selectedAddons: picked,
      );
    }
  }
}

/// Figma 2360:8189 — quantity on the left, one Add to Cart carrying the total.
class _SheetActionBar extends StatelessWidget {
  final int quantity;
  final double total;
  final bool enabled;
  final ValueChanged<int> onQuantity;
  final VoidCallback onAdd;

  const _SheetActionBar({
    required this.quantity,
    required this.total,
    required this.enabled,
    required this.onQuantity,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 16,
          children: [
            _stepper(context),
            Expanded(child: _addButton(context)),
          ],
        ),
      ),
    );
  }

  Widget _stepper(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Floors at 1: the button beside it is the only way to add, so 0
          // would leave the bar offering to add nothing.
          _tile(
            context,
            key: const Key("sheet_qty_minus"),
            icon: AppAssets.cartRemoveIcon,
            onTap: quantity <= 1 ? null : () => onQuantity(quantity - 1),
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
          _tile(
            context,
            key: const Key("sheet_qty_plus"),
            icon: AppAssets.cartAddIcon,
            onTap: () => onQuantity(quantity + 1),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required Key key,
    required String icon,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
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
          iconColor: onTap == null
              ? context.colors.foregroundDisabled
              : context.colors.foregroundPrimary,
        ),
      ),
    );
  }

  Widget _addButton(BuildContext context) {
    final KigenComponentColors component = context.colors.component;
    return GestureDetector(
      key: const Key("sheet_add_to_cart"),
      onTap: enabled ? onAdd : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: component.buttonPrimaryBackgroundDefault,
            borderRadius: BorderRadius.circular(16),
          ),
          child: CustomTextLabel(
            text:
                "${getTranslatedValue(context, addToCartLabel)} - "
                "${total.toString().currency}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLarge.copyWith(
              color: component.buttonPrimaryForegroundDefault,
            ),
          ),
        ),
      ),
    );
  }
}

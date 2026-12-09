import 'package:project/helper/utils/generalImports.dart';

/// Cart — one "Product Card" row inside the items card (Figma node 218:5918).
///
/// Square image tile, name, an info row of chips, and a right column holding
/// the price pair above the [CartQuantityStepper]. The chips vary by module:
/// grocery shows the unit, eCommerce one chip per variant attribute, pharmacy
/// adds the prescription status.
class CartItemRow extends StatelessWidget {
  final CartItem cart;

  /// Passed to the provider on every write so it refreshes the right list.
  final String from;

  const CartItemRow({super.key, required this.cart, this.from = 'cartList'});

  bool get _isPharmacy =>
      Constant.session.getModuleId() == Constant.pharmacyModuleId;

  bool get _isOutOfStock => cart.status == "0";

  /// Grey pill used for the unit and for each variant attribute.
  Widget _chip(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(100),
      ),
      child: CustomTextLabel(
        text: text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.labelSmall.copyWith(
          color: context.colors.foregroundPlaceholder,
        ),
      ),
    );
  }

  /// eCommerce carries variant attributes ("128 GB", "Blue"); everything else
  /// falls back to the measurement the grocery design shows ("500 g").
  List<Widget> _infoChips(BuildContext context) {
    final List<AttributeValue> attributes = cart.attributeValues ?? [];
    if (attributes.isNotEmpty) {
      // `label`, not `value`: the unit lives in the value's `short_code`, so
      // `value` alone is the bare number — "100" where the design says
      // "100 GM", "128" where it says "128 GB". Ordered by sequence, the same
      // way [attributeValuesLabel] orders the one-line form of this.
      return ([...attributes]..sort((a, b) => a.sequence.compareTo(b.sequence)))
          .map((a) => a.label)
          .where((label) => label.trim().isNotEmpty)
          .map((label) => _chip(context, label))
          .toList();
    }

    final String measurement = attributeValuesLabel(
      cart.attributeValues,
      fallbackMeasurement: cart.measurement,
    );
    return measurement.trim().isEmpty ? [] : [_chip(context, measurement)];
  }

  /// Pharmacy-only: prescription required or optional.
  Widget _prescriptionInfo(BuildContext context) {
    final bool required = cart.requirePrescription == "1";

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        defaultImg(
          image: AppAssets.prescriptionIcon,
          height: 16,
          width: 16,
          iconColor: context.colors.foregroundPrimary,
        ),
        Flexible(
          child: CustomTextLabel(
            jsonKey: required ? requiredLabel : optionalLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: required
                  ? context.colors.foregroundPrimary
                  : context.colors.foregroundSecondary,
            ),
          ),
        ),
      ],
    );
  }

  /// The add-ons this line was carted with, one line of text under the name.
  ///
  /// Named rather than counted ("Extra Cheese, Jalapeno", not "2 add-ons"):
  /// two rows of the same product differ only by this, so it is what tells the
  /// shopper which row is which.
  Widget _addonsLine(BuildContext context) {
    return CustomTextLabel(
      text: cart.selectedAddons.map((AddonOption a) => a.name).join(", "),
      softWrap: true,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.labelSmall.copyWith(
        color: context.colors.foregroundSecondary,
      ),
    );
  }

  Widget _priceRow(BuildContext context) {
    final bool discounted = double.tryParse(cart.discountedPrice) != null
        ? double.parse(cart.discountedPrice) != 0
        : false;

    // Add-ons are charged per unit on top of the variant price, so the row has
    // to print the sum — the bill does, and a row that showed the bare product
    // price would not add up to it.
    final double base = double.tryParse(
          discounted ? cart.discountedPrice : cart.price,
        ) ??
        0;
    final String payable = (base + cart.addonPrice).toString().currency;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        CustomTextLabel(
          text: payable,
          style: AppTypography.bodyMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        if (discounted)
          CustomTextLabel(
            text: cart.price.currency,
            style: AppTypography.labelMedium.copyWith(
              color: context.colors.foregroundSecondary,
              // Struck through, as everywhere else a price pair is drawn.
              // Colour alone did not read as "this is the old price".
              decoration: TextDecoration.lineThrough,
              decorationColor: context.colors.foregroundSecondary,
            ),
          ),
      ],
    );
  }

  /// Sold-out rows lose the stepper — the shopper can only drop the item, which
  /// is also what unblocks checkout.
  Widget _removeButton(BuildContext context) {
    return GestureDetector(
      onTap: () => context.read<CartListProvider>().setQuantity(
        context: context,
        productId: cart.productId.toString(),
        productVariantId: cart.productVariantId.toString(),
        sellerId: cart.sellerId.toString(),
        quantity: 0,
        isUnlimitedStock: cart.isUnlimitedStock == "1",
        maximumAllowedQuantity: double.parse(cart.totalAllowedQuantity),
        availableStock: double.parse(cart.stock),
        from: from,
        cartId: cart.cartId,
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: context.colors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: defaultImg(
          image: AppAssets.trashIcon,
          height: 18,
          width: 18,
          iconColor: context.colors.statusErrorDefault,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> chips = [
      ..._infoChips(context),
      if (_isPharmacy) _prescriptionInfo(context),
    ];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.pushNamed(
        context,
        productDetailScreen,
        arguments: [
          cart.productId.toString(),
          cart.name.toString(),
          null,
          "cart",
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 16,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 12,
              children: [
                // No prescription marker on the thumbnail: the design carries
                // the Rx state in the info row below the name, where it can
                // also say which group covers the item.
                Container(
                  height: 58,
                  width: 58,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  // Hairline in front, not behind, so a full-bleed photo cannot
                  // paint over the tile's own edge. Same treatment as the home
                  // product card — see [HomeScreenProductListItem].
                  foregroundDecoration: BoxDecoration(
                    border: Border.all(color: context.colors.borderSubtle),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  // Full-bleed, no inset. Catalogue photos carry their own white
                  // background, so insetting one inside a grey tile drew a
                  // second, squarer card inside the first.
                  child: setNetworkImg(
                    boxFit: BoxFit.contain,
                    image: cart.imageUrl,
                    height: double.infinity,
                    width: double.infinity,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      CustomTextLabel(
                        text: cart.product?.translations?.name ?? cart.name,
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMediumProminent.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                      if (_isOutOfStock)
                        CustomTextLabel(
                          jsonKey: outOfStockLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelMedium.copyWith(
                            color: context.colors.statusErrorDefault,
                          ),
                        )
                      else if (chips.isNotEmpty)
                        Wrap(spacing: 8, runSpacing: 4, children: chips),
                      if (!_isOutOfStock && cart.selectedAddons.isNotEmpty)
                        _addonsLine(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              _priceRow(context),
              if (_isOutOfStock)
                _removeButton(context)
              else
                CartQuantityStepper(
                  productId: cart.productId.toString(),
                  productVariantId: cart.productVariantId.toString(),
                  sellerId: cart.sellerId.toString(),
                  isUnlimitedStock: cart.isUnlimitedStock == "1",
                  maximumAllowedQuantity: double.parse(
                    cart.totalAllowedQuantity,
                  ),
                  availableStock: double.parse(cart.stock),
                  from: from,
                  // This row is one line. With add-ons the same variant can be
                  // several, so the stepper names the one it drives and takes
                  // the count off it rather than summing the variant.
                  cartId: cart.cartId,
                  quantity: int.tryParse(cart.qty) ?? 0,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

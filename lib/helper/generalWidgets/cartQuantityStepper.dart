import 'package:project/helper/utils/generalImports.dart';

/// The app's quantity counter (Figma node 218:5929).
///
/// Brand pill, 8pt radius, a glyph either side of the count. One widget for
/// every place a carted line can be stepped — the cart rows and the home
/// product cards — so the control can't drift between them. All writes go
/// through [CartListProvider.setQuantity], which owns the stock,
/// allowed-quantity and one-seller-cart rules.
///
/// Glyphs are the existing `cart_add` / `cart_remove` pair, not the newer
/// `qty_*` exports: those carry Figma's `fill="var(--fill-0, …)"`, which
/// flutter_svg cannot parse, so they load without error and paint nothing.
class CartQuantityStepper extends StatelessWidget {
  final String productId;
  final String productVariantId;
  final String sellerId;
  final bool isUnlimitedStock;
  final double maximumAllowedQuantity;
  final double availableStock;

  /// Passed through to the provider so it refreshes the right list.
  final String from;

  /// The cart row this stepper drives, when it drives exactly one — the cart
  /// screen's rows. Add-ons let a variant occupy several rows, so without this
  /// the stepper would show their combined count and step whichever the server
  /// matched first. Left null on product cards, where no single row is meant.
  final String? cartId;

  /// The count to show, when the caller already holds the row it is stepping —
  /// the cart screen, which renders its rows straight off [CartProvider]. Left
  /// null everywhere else, where the count is looked up instead.
  final int? quantity;

  const CartQuantityStepper({
    super.key,
    required this.productId,
    required this.productVariantId,
    required this.sellerId,
    required this.isUnlimitedStock,
    required this.maximumAllowedQuantity,
    required this.availableStock,
    this.from = "",
    this.cartId,
    this.quantity,
  });

  Future<void> _setQuantity(BuildContext context, int quantity) async {
    final CartWriteResult result = await context
        .read<CartListProvider>()
        .setQuantity(
          context: context,
          productId: productId,
          productVariantId: productVariantId,
          sellerId: sellerId,
          quantity: quantity,
          isUnlimitedStock: isUnlimitedStock,
          maximumAllowedQuantity: maximumAllowedQuantity,
          availableStock: availableStock,
          from: from,
          cartId: cartId,
        );

    if (result != CartWriteResult.sellerMismatch || !context.mounted) return;

    await showSellerMismatchDialog(
      context: context,
      productId: productId,
      productVariantId: productVariantId,
      sellerId: sellerId,
      quantity: quantity,
      isUnlimitedStock: isUnlimitedStock,
      maximumAllowedQuantity: maximumAllowedQuantity,
      availableStock: availableStock,
      from: from,
    );
  }

  Widget _glyph(
    BuildContext context, {
    required String image,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: defaultImg(
        image: image,
        height: 24,
        width: 24,
        iconColor: context.colors.component.buttonPrimaryForegroundDefault,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CartListProvider>(
      builder: (context, cartListProvider, _) {
        final int shown =
            quantity ??
            int.tryParse(
              cartListProvider.getItemCartItemQuantity(
                productId,
                productVariantId,
              ),
            ) ??
            0;

        final Widget count = CustomTextLabel(
          text: shown.toString(),
          textAlign: TextAlign.center,
          style: AppTypography.labelLargeProminent.copyWith(
            color: context.colors.component.buttonPrimaryForegroundDefault,
          ),
        );

        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: context.colors.component.buttonPrimaryBackgroundDefault,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              // At 1 this drops to 0, which the provider treats as a removal.
              // At 0 it does nothing: the removal is optimistic, so the count
              // reads 0 while the request is still in flight and the row is
              // still on screen — a second tap in that window used to ask for
              // -1, and a third for -2.
              _glyph(
                context,
                image: AppAssets.cartRemoveIcon,
                onTap: () {
                  if (shown <= 0) return;
                  _setQuantity(context, shown - 1);
                },
              ),
              count,
              _glyph(
                context,
                image: AppAssets.cartAddIcon,
                onTap: () => _setQuantity(context, shown + 1),
              ),
            ],
          ),
        );
      },
    );
  }
}

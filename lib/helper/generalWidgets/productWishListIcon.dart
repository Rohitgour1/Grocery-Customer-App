import 'package:project/helper/utils/generalImports.dart';

class ProductWishListIcon extends StatelessWidget {
  final bool? isListing;
  final ProductListItem? product;

  /// Glyph size. Left null the icon keeps the listing badge's 30pt box with its
  /// 7pt inset; given a size it renders at exactly that and drops the box, for
  /// callers that already provide one (the product-detail app bar's 48pt pill).
  final double? iconSize;

  /// Glyph tint, defaulting to the brand fill the listing badges use.
  final Color? iconColor;

  const ProductWishListIcon({
    Key? key,
    this.isListing,
    this.product,
    this.iconSize,
    this.iconColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductAddOrRemoveFavoriteProvider>(
      builder: (providerContext, value, child) {
        return GestureDetector(
          onTap: () async {
            if (Constant.session.isUserLoggedIn()) {
              Map<String, String> params = {};
              params[ApiAndParams.productId] = product?.id.toString() ?? "0";

              await providerContext
                  .read<ProductAddOrRemoveFavoriteProvider>()
                  .getProductAddOrRemoveFavorite(
                    params: params,
                    context: context,
                    productId: int.parse(product?.id ?? "0"),
                  )
                  .then((value) {
                    if (value) {
                      context
                          .read<ProductWishListProvider>()
                          .addRemoveFavoriteProduct(product);
                    }
                  });
            } else {
              loginUserAccount(context, requiredLoginMessageForWishListLabel);
            }
          },
          child: Container(
            height: iconSize == null ? 30 : null,
            width: iconSize == null ? 30 : null,
            decoration: isListing == false
                ? BoxDecoration(color: Colors.transparent)
                : BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(50),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
            child: Padding(
              padding: iconSize == null
                  ? EdgeInsets.symmetric(
                      vertical: Constant.size7,
                      horizontal: Constant.size7,
                    )
                  : EdgeInsets.zero,
              child:
                  (providerContext
                              .read<ProductAddOrRemoveFavoriteProvider>()
                              .productAddRemoveFavoriteState ==
                          ProductAddRemoveFavoriteState.loading &&
                      providerContext
                              .read<ProductAddOrRemoveFavoriteProvider>()
                              .stateId ==
                          (int.parse(product?.id ?? "0")))
                  ? getLoadingIndicator()
                  : Builder(
                      builder: (BuildContext context) {
                        final bool favourited =
                            Constant.session.isUserLoggedIn() &&
                            Constant.favorite.contains(
                              int.parse(product?.id.toString() ?? "0"),
                            );
                        // Favouriting used to swap in `wishlist_active_icon`,
                        // which was never cut — so the heart vanished the
                        // moment it was tapped. Only one heart ships, so the
                        // state is carried by colour until a filled glyph
                        // exists.
                        return defaultImg(
                          height: iconSize,
                          width: iconSize,
                          image: AppAssets.wishlistIcon,
                          iconColor:
                              iconColor ??
                              (favourited
                                  ? context.colors.brandBackgroundDefault
                                  : context.colors.foregroundSecondary),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }
}

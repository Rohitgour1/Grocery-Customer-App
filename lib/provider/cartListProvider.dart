import 'package:project/helper/utils/generalImports.dart';

enum CartListState { initial, loaded, loading, error }

enum CartWriteResult {
  added,

  /// Refused, and the shopper was already told why; callers stay silent.
  rejected,

  /// Another seller's items are in a one-seller cart. Nothing shown yet; the
  /// caller decides whether to offer clearing it.
  sellerMismatch,

  /// Network or server error, already shown to the shopper.
  failed,
}

class CartListProvider extends ChangeNotifier {
  CartListState cartListState = CartListState.initial;
  List<CartList> cartList = [];
  String currentSelectedProduct = "";
  String currentSelectedVariant = "";

  Future<void> addRemoveCartItemFromLocalList({
    required String productId,
    required String productVariantId,
    required String qty,
    required String sellerId,
    // Guest lines: picks out the one line with these add-ons; null means all.
    List<AddonOption>? selectedAddons,
  }) async {
    final String? key = selectedAddons == null
        ? null
        : CartList.guestKeyFor(
            productVariantId,
            selectedAddons.map((AddonOption a) => a.id),
          );
    bool isLine(CartList line) =>
        line.productId == productId &&
        line.productVariantId == productVariantId &&
        (key == null || line.guestKey == key);

    // Replaced in place, so guest cart rows don't jump on a quantity change.
    final int at = cartList.indexWhere(isLine);
    cartList.removeWhere(isLine);

    // `<= 0`: a repeated decrement must not store a negative quantity.
    if ((int.tryParse(qty) ?? 0) > 0) {
      cartList.insert(
        at == -1 ? cartList.length : at,
        CartList(
          productId: productId,
          productVariantId: productVariantId,
          qty: qty,
          sellerId: sellerId,
          selectedAddons: selectedAddons ?? const [],
        ),
      );
      Constant.session.saveGuestCartItems(CartList.CartItemsToJson(cartList));
    }
    cartListState = CartListState.loaded;
    notifyListeners();
  }

  /// Builds the new list aside and swaps it in: clearing first dropped every
  /// stepper to 0 mid-request, and a failed refresh keeps the old cart.
  getAllCartItems({required BuildContext context}) async {
    if (Constant.session.isUserLoggedIn()) {
      try {
        Map<String, String> params = await Constant.getProductsDefaultParams();
        Map<String, dynamic> getData = await getCartListApi(
          context: context,
          params: params,
        );

        // Non-1 status means the server cart is empty.
        if (getData[ApiAndParams.status].toString() != "1") {
          cartList = [];
          notifyListeners();
          return;
        }

        List<CartItem> carts =
            (getData[ApiAndParams.data][ApiAndParams.cart] as List)
                .map((e) => CartItem.fromJson(Map.from(e)))
                .toList();

        cartList = carts
            .map(
              (item) => CartList(
                productId: item.productId.toString(),
                productVariantId: item.productVariantId.toString(),
                qty: (item.qty).toString(),
                sellerId: item.sellerId.toString(),
                cartId: item.cartId,
              ),
            )
            .toList();
        notifyListeners();
      } catch (e) {
        String message = e.toString();
        showMessage(context, message, MessageType.warning);
      }
    }
  }

  /// One row per distinct add-on set, so a variant can span several rows.
  List<CartList> cartLinesFor(String productId, String productVariantId) {
    return cartList
        .where(
          (CartList line) =>
              line.productId == productId &&
              line.productVariantId == productVariantId,
        )
        .toList();
  }

  /// Sums every row of the variant; add-ons split one variant across rows.
  String getItemCartItemQuantity(String productId, String productVariantId) {
    int quantity = 0;
    for (final CartList line in cartLinesFor(productId, productVariantId)) {
      quantity += int.tryParse(line.qty) ?? 0;
    }
    return quantity.toString();
  }

  /// Product cards step a variant's total. On the guest cart only the plain
  /// line moves, so this is its share; customised lines change from the cart.
  int guestPlainTarget(String productVariantId, int total) {
    int customised = 0;
    for (final CartList line in cartList) {
      if (line.productVariantId == productVariantId &&
          line.selectedAddons.isNotEmpty) {
        customised += int.tryParse(line.qty) ?? 0;
      }
    }
    return total > customised ? total - customised : 0;
  }

  /// Target quantity, not a delta (0 removes). [cartId] names one add-on row;
  /// without it the server changes every row of the variant.
  Future<CartWriteResult> setQuantity({
    required BuildContext context,
    required String productId,
    required String productVariantId,
    required String sellerId,
    required int quantity,
    required bool isUnlimitedStock,
    required double maximumAllowedQuantity,
    required double availableStock,
    String from = "",
    bool enforceCartLimit = false,
    List<AddonOption>? selectedAddons,
    String? cartId,
  }) async {
    if (enforceCartLimit) {
      final int totalItems = context.read<CartProvider>().totalItemsCount;
      if (totalItems >= int.parse(Constant.maxAllowItemsInCart)) {
        showMessage(
          context,
          getTranslatedValue(
            context,
            maximumProductsQuantityLimitReachedMessageLabel,
          ),
          MessageType.success,
        );
        return CartWriteResult.rejected;
      }
    }

    currentSelectedProduct = productId;
    currentSelectedVariant = productVariantId;

    // Stock checks below only run for > 0; a negative would be written as-is.
    if (quantity < 0) quantity = 0;

    final Map<String, String> params = {
      ApiAndParams.productId: productId,
      ApiAndParams.productVariantId: productVariantId,
      ApiAndParams.qty: quantity.toString(),
    };

    for (int i = 0; i < (selectedAddons ?? const []).length; i++) {
      params["${ApiAndParams.selectedAddonIds}[$i]"] = selectedAddons![i].id;
    }
    if ((cartId ?? "").isNotEmpty) {
      params[ApiAndParams.cartId] = cartId!;
    }

    if (Constant.session.isUserLoggedIn()) {
      return addRemoveCartItem(
        context: context,
        params: params,
        isUnlimitedStock: isUnlimitedStock,
        maximumAllowedQuantity: maximumAllowedQuantity,
        availableStock: availableStock,
        actionFor: "add",
        from: from,
        sellerId: sellerId,
      );
    }

    // Guest rows carry a guestKey as their id; a key with no line is stale.
    final List<AddonOption>? guestAddons = (cartId ?? "").isEmpty
        ? (selectedAddons ?? const [])
        : cartList
              .where((CartList line) => line.guestKey == cartId)
              .firstOrNull
              ?.selectedAddons;
    if (guestAddons == null) return CartWriteResult.rejected;

    // No row id and no picks: a product card stepping the variant's total.
    if ((cartId ?? "").isEmpty && selectedAddons == null) {
      params[ApiAndParams.qty] = guestPlainTarget(
        productVariantId,
        quantity,
      ).toString();
    }

    return addRemoveGuestCartItem(
      context: context,
      params: params,
      isUnlimitedStock: isUnlimitedStock,
      maximumAllowedQuantity: maximumAllowedQuantity,
      availableStock: availableStock,
      actionFor: "add",
      from: from,
      sellerId: sellerId,
      selectedAddons: guestAddons,
    );
  }

  Future<CartWriteResult> addRemoveCartItem({
    required BuildContext context,
    required Map<String, String> params,
    required bool isUnlimitedStock,
    required double maximumAllowedQuantity,
    required double availableStock,
    required String sellerId,
    required String from,
    required String actionFor,
  }) async {
    final String productId = params[ApiAndParams.productId].toString();
    final String productVariantId = params[ApiAndParams.productVariantId]
        .toString();
    final int newQty = int.parse(params[ApiAndParams.qty].toString());

    if (newQty > 0 && actionFor == "add") {
      if (isUnlimitedStock) {
        if (newQty > maximumAllowedQuantity) {
          showMessage(
            context,
            getTranslatedValue(
              context,
              maximumProductsQuantityLimitReachedMessageLabel,
            ),
            MessageType.warning,
          );
          return CartWriteResult.rejected;
        }
      } else {
        if (newQty > availableStock) {
          showMessage(
            context,
            getTranslatedValue(context, outOfStockMessageLabel),
            MessageType.warning,
          );
          return CartWriteResult.rejected;
        }
        if (newQty > maximumAllowedQuantity) {
          showMessage(
            context,
            getTranslatedValue(
              context,
              maximumProductsQuantityLimitReachedMessageLabel,
            ),
            MessageType.warning,
          );
          return CartWriteResult.rejected;
        }
      }
    }

    final String previousQty = getItemCartItemQuantity(
      productId,
      productVariantId,
    );
    addRemoveCartItemFromLocalList(
      productId: productId,
      productVariantId: productVariantId,
      qty: newQty.toString(),
      sellerId: sellerId,
    );

    bool promoNeedsRevalidation = false;

    // Read providers before any await: removing the last item unmounts this
    // button, and a later context.read throws into the rollback below.
    final CartProvider cartProvider = context.read<CartProvider>();
    final PromoCodeValidateProvider promoProvider = context
        .read<PromoCodeValidateProvider>();

    // Row mirror for steppers that read their own row. Removal waits for
    // the response: a refused removal would leave nothing to restore.
    final String rowId = params[ApiAndParams.cartId] ?? "";
    final String previousRowQty = rowId.isEmpty
        ? ""
        : cartProvider.qtyOfLine(rowId);
    if (newQty > 0) {
      cartProvider.setLineQuantity(cartId: rowId, qty: newQty);
    }

    // A new add-on row comes back without details, so rows are re-read once.
    final bool createsAddonRow =
        newQty > 0 &&
        (params[ApiAndParams.cartId] ?? "").isEmpty &&
        params.keys.any(
          (String k) => k.startsWith(ApiAndParams.selectedAddonIds),
        );
    Future<void> resyncRows() async {
      if (!context.mounted) return;
      await cartProvider.getCartListProvider(context: context);
    }

    try {
      Map<String, dynamic> response;
      if (newQty > 0) {
        response = await addItemToCartApi(context: context, params: params);
      } else {
        response = await removeItemFromCartApi(
          context: context,
          params: params,
        );
        params[ApiAndParams.qty] = "0";
      }

      if (response[ApiAndParams.status].toString() == "1") {
        cartProvider.setSubTotal(
          double.parse(response[ApiAndParams.subTotal].toString()),
        );
        cartProvider.setItemCount(
          int.parse(response[ApiAndParams.cartItemsCount].toString()),
        );
        promoNeedsRevalidation = true;

        if (newQty == 0 && from == "cartList") {
          if (rowId.isNotEmpty) {
            cartProvider.setLineQuantity(cartId: rowId, qty: 0);
          } else {
            cartProvider.removeItemFromCartList(
              productId: int.parse(productId),
              variantId: int.parse(productVariantId),
            );
          }
        }

        if (createsAddonRow) await resyncRows();
      } else if (newQty == 0) {
        // cart/remove answers 0 if the row is already gone or the cart empties;
        // resync instead of rolling back.
        await resyncRows();
        promoNeedsRevalidation = true;
      } else {
        addRemoveCartItemFromLocalList(
          productId: productId,
          productVariantId: productVariantId,
          qty: previousQty,
          sellerId: sellerId,
        );
        if (previousRowQty.isNotEmpty) {
          cartProvider.setLineQuantity(
            cartId: rowId,
            qty: int.tryParse(previousRowQty) ?? 0,
          );
        }

        // Usually a stale row id: resync on top of the rollback.
        if (rowId.isNotEmpty) await resyncRows();

        if (response.containsKey(ApiAndParams.data)) {
          return CartWriteResult.sellerMismatch;
        } else {
          showMessage(
            context,
            getTranslatedValue(
              context,
              response[ApiAndParams.message].toString(),
            ),
            MessageType.warning,
          );
          return CartWriteResult.rejected;
        }
      }

      if ((await Vibration.hasVibrator())) {
        Vibration.vibrate(duration: 100);
      }

      if (promoNeedsRevalidation &&
          Constant.isPromoCodeApplied &&
          Constant.selectedCoupon.isNotEmpty) {
        final BuildContext? promoContext = context.mounted
            ? context
            : navigatorKey.currentContext;
        if (promoContext != null && promoContext.mounted) {
          await promoProvider.revalidateAppliedPromoCode(
            context: promoContext,
            total: cartProvider.subTotal,
          );
        }
        cartProvider.refresh();
      }

      return CartWriteResult.added;
    } catch (e) {
      addRemoveCartItemFromLocalList(
        productId: productId,
        productVariantId: productVariantId,
        qty: previousQty,
        sellerId: sellerId,
      );
      if (previousRowQty.isNotEmpty) {
        cartProvider.setLineQuantity(
          cartId: rowId,
          qty: int.tryParse(previousRowQty) ?? 0,
        );
      }
      showMessage(context, e.toString(), MessageType.warning);
      return CartWriteResult.failed;
    }
  }

  Future<CartWriteResult> addRemoveGuestCartItem({
    required BuildContext context,
    required Map<String, String> params,
    required bool isUnlimitedStock,
    required double maximumAllowedQuantity,
    required double availableStock,
    required String sellerId,
    String? from = "",
    String? actionFor = "",
    List<AddonOption> selectedAddons = const [],
  }) async {
    // Refusals fall through to the save/vibrate tail; still `added` at the
    // end means success.
    CartWriteResult result = CartWriteResult.added;

    try {
      if (int.parse(params[ApiAndParams.qty].toString()) > 0) {
        if (isUnlimitedStock) {
          if (double.parse(params[ApiAndParams.qty].toString()) >
                  maximumAllowedQuantity &&
              actionFor == "add") {
            showMessage(
              context,
              getTranslatedValue(
                context,
                maximumProductsQuantityLimitReachedMessageLabel,
              ),
              MessageType.warning,
            );
            cartListState = CartListState.error;
            notifyListeners();
            result = CartWriteResult.rejected;
          } else {
            try {
              if (Constant.oneSellerCart == "1" &&
                  await allCartItemsHasSameSeller()) {
                addRemoveCartItemFromLocalList(
                  productId: params[ApiAndParams.productId].toString(),
                  productVariantId: params[ApiAndParams.productVariantId]
                      .toString(),
                  qty: params[ApiAndParams.qty].toString(),
                  sellerId: sellerId,
                  selectedAddons: selectedAddons,
                ).then(
                  (value) => context
                      .read<CartProvider>()
                      .getGuestCartListProvider(context: context),
                );
              } else if (Constant.oneSellerCart == "0") {
                addRemoveCartItemFromLocalList(
                  productId: params[ApiAndParams.productId].toString(),
                  productVariantId: params[ApiAndParams.productVariantId]
                      .toString(),
                  qty: params[ApiAndParams.qty].toString(),
                  sellerId: sellerId,
                  selectedAddons: selectedAddons,
                ).then(
                  (value) => context
                      .read<CartProvider>()
                      .getGuestCartListProvider(context: context),
                );
              } else {
                cartListState = CartListState.error;
                notifyListeners();
                return CartWriteResult.sellerMismatch;
              }
            } catch (e) {
              cartListState = CartListState.error;
              notifyListeners();
              showMessage(
                context,
                getTranslatedValue(
                  context,
                  maximumProductsQuantityLimitReachedMessageLabel,
                ),
                MessageType.warning,
              );
              result = CartWriteResult.failed;
            }
          }
        } else {
          if (double.parse(params[ApiAndParams.qty].toString()) >
                  availableStock &&
              actionFor == "add") {
            showMessage(
              context,
              getTranslatedValue(context, outOfStockMessageLabel),
              MessageType.warning,
            );
            cartListState = CartListState.error;
            notifyListeners();
            result = CartWriteResult.rejected;
          } else if (double.parse(params[ApiAndParams.qty].toString()) >
                  maximumAllowedQuantity &&
              actionFor == "add") {
            showMessage(
              context,
              getTranslatedValue(
                context,
                maximumProductsQuantityLimitReachedMessageLabel,
              ),
              MessageType.warning,
            );
            cartListState = CartListState.error;
            notifyListeners();
            result = CartWriteResult.rejected;
          } else {
            try {
              if (Constant.oneSellerCart == "1" &&
                  await allCartItemsHasSameSeller()) {
                addRemoveCartItemFromLocalList(
                  productId: params[ApiAndParams.productId].toString(),
                  productVariantId: params[ApiAndParams.productVariantId]
                      .toString(),
                  qty: params[ApiAndParams.qty].toString(),
                  sellerId: sellerId,
                  selectedAddons: selectedAddons,
                ).then(
                  (value) => context
                      .read<CartProvider>()
                      .getGuestCartListProvider(context: context),
                );
              } else if (Constant.oneSellerCart == "0") {
                addRemoveCartItemFromLocalList(
                  productId: params[ApiAndParams.productId].toString(),
                  productVariantId: params[ApiAndParams.productVariantId]
                      .toString(),
                  qty: params[ApiAndParams.qty].toString(),
                  sellerId: sellerId,
                  selectedAddons: selectedAddons,
                ).then(
                  (value) => context
                      .read<CartProvider>()
                      .getGuestCartListProvider(context: context),
                );
              } else {
                cartListState = CartListState.error;
                notifyListeners();
                return CartWriteResult.sellerMismatch;
              }
            } catch (e) {
              cartListState = CartListState.error;
              notifyListeners();
              showMessage(
                context,
                getTranslatedValue(
                  context,
                  maximumProductsQuantityLimitReachedMessageLabel,
                ),
                MessageType.warning,
              );
              result = CartWriteResult.failed;
            }
          }
        }
      } else {
        params[ApiAndParams.qty] = "0";

        addRemoveCartItemFromLocalList(
          productId: params[ApiAndParams.productId].toString(),
          productVariantId: params[ApiAndParams.productVariantId].toString(),
          qty: params[ApiAndParams.qty].toString(),
          sellerId: sellerId,
          selectedAddons: selectedAddons,
        ).then(
          (value) => context.read<CartProvider>().getGuestCartListProvider(
            context: context,
          ),
        );
        if (from == "cartList") {
          context.read<CartProvider>().setLineQuantity(
            cartId: CartList.guestKeyFor(
              params[ApiAndParams.productVariantId].toString(),
              selectedAddons.map((AddonOption a) => a.id),
            ),
            qty: 0,
          );
        }
      }

      Constant.session.saveGuestCartItems(CartList.CartItemsToJson(cartList));

      if ((await Vibration.hasVibrator())) {
        Vibration.vibrate(duration: 100);
      }

      return result;
    } catch (e) {
      showMessage(context, e.toString(), MessageType.warning);
      cartListState = CartListState.error;
      notifyListeners();
      return CartWriteResult.failed;
    }
  }

  Future clearCart({required BuildContext context}) async {
    cartList.clear();
    context.read<CartProvider>().setSubTotal(0.0);
    context.read<CartProvider>().setItemCount(0);
    context.read<PromoCodeValidateProvider>().removePromoCode();
    notifyListeners();

    if (Constant.session.isUserLoggedIn()) {
      await removeItemFromCartApi(
        context: context,
        params: {ApiAndParams.removeAllCartItems: "1"},
      );
    } else {
      // Guest cart is local-only; the auth-required API would bounce to login.
      Constant.session.saveGuestCartItems(CartList.CartItemsToJson(cartList));
    }
  }

  Future allCartItemsHasSameSeller() async {
    bool isSameSeller = true;
    for (int i = 0; i < cartList.length; i++) {
      if (cartList[i].sellerId != cartList[0].sellerId) {
        isSameSeller = false;
        break;
      }
    }
    return isSameSeller;
  }

  Future setGuestCartItems() async {
    cartList = Constant.session.getGuestCartItems();
    notifyListeners();
  }
}

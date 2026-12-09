import 'package:project/helper/utils/generalImports.dart';

enum CartState { initial, loading, silentLoading, loaded, error }

class CartProvider extends ChangeNotifier {
  CartState cartState = CartState.initial;
  String message = '';
  late Cart cartData;
  late double subTotal = 0.0;
  late int totalItemsCount = 0;
  String selfPickupMode = "0";
  String doorStepDeliveryMode = "0";

  /// True once a cart payload has been parsed. [cartData] is `late`, so reading
  /// it before the first successful load throws instead of returning null.
  bool hasCartData = false;

  /// The cart lines, or empty when nothing has loaded yet.
  ///
  /// Beware: a write updates [subTotal] and [totalItemsCount] optimistically
  /// from the response but leaves these lines alone, so the two can disagree
  /// until the next full fetch. Anything rendering the lines themselves should
  /// compare `length` against [totalItemsCount] and refetch on a mismatch.
  List<CartItem> get cartItems =>
      hasCartData ? cartData.data.cart : const <CartItem>[];

  /// A line carrying add-ons is what tells a product card the product is
  /// customisable, before anything has fetched its groups.
  bool hasCustomisedLine(String productId) => cartItems.any(
    (CartItem item) =>
        item.productId.toString() == productId &&
        item.selectedAddons.isNotEmpty,
  );

  Future<void> getCartListProvider({required BuildContext context}) async {
    if (cartState == CartState.loaded)
      cartState = CartState.silentLoading;
    else {
      cartState = CartState.loading;
    }
    notifyListeners();

    try {
      Map<String, String> params = await Constant.getProductsDefaultParams();
      Map<String, dynamic> getData = await getCartListApi(
        context: context,
        params: params,
      );

      if (getData[ApiAndParams.status].toString() == "1") {
        cartData = Cart.fromJson(getData);
        hasCartData = true;
        totalItemsCount = cartData.data.cart.length;
        subTotal = double.parse(cartData.data.subTotal);
        cartState = CartState.loaded;
        selfPickupMode = (cartData.data.selfPickupMode).toString();
        doorStepDeliveryMode = (cartData.data.doorStepDeliveryMode).toString();
        _reconcilePrescriptions(context);
        notifyListeners();
      } else {
        // A non-1 status here is the server saying the cart is empty, not a
        // failure — leaving the old rows up is what kept a removed item on
        // screen. Same reading as `CartListProvider.getAllCartItems`.
        if (hasCartData) cartData.data.cart.clear();
        totalItemsCount = 0;
        subTotal = 0.0;
        cartState = CartState.loaded;
        _reconcilePrescriptions(context);
        notifyListeners();
      }
    } catch (e) {
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      cartState = CartState.error;
      notifyListeners();
    }
  }

  Future<void> getGuestCartListProvider({required BuildContext context}) async {
    if (cartState == CartState.loaded)
      cartState = CartState.silentLoading;
    else {
      cartState = CartState.loading;
    }

    notifyListeners();

    try {
      final List<CartList> lines = List.of(
        context.read<CartListProvider>().cartList,
      );
      Map<String, String> params = await Constant.getProductsDefaultParams();
      params.addAll(
        Constant.setGuestCartParams(
          cartList: CartList.perVariant(lines),
          cartParams: params,
        ),
      );

      if (params[ApiAndParams.quantities].toString().isNotEmpty &&
          params[ApiAndParams.variant_ids].toString().isNotEmpty) {
        Map<String, dynamic> getData = await getGuestCartListApi(
          context: context,
          params: params,
        );

        if (getData[ApiAndParams.status].toString() == "1") {
          splitGuestRows(getData[ApiAndParams.data], lines);
          cartData = Cart.fromJson(getData);
          hasCartData = true;
          totalItemsCount = cartData.data.cart.length;
          subTotal = double.parse(cartData.data.subTotal);
          selfPickupMode = (cartData.data.selfPickupMode).toString();
          doorStepDeliveryMode = (cartData.data.doorStepDeliveryMode)
              .toString();
          cartState = CartState.loaded;
          _reconcilePrescriptions(context);
          notifyListeners();
        } else {
          cartState = CartState.error;
          notifyListeners();
        }
      } else {
        subTotal = 0.0;
        cartData.data.cart.clear();
        context.read<CartListProvider>().cartList.clear();
        totalItemsCount = 0;
        selfPickupMode = "0";
        doorStepDeliveryMode = "0";
        cartState = CartState.loaded;
        _reconcilePrescriptions(context);
        notifyListeners();
      }
    } catch (e) {
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      cartState = CartState.error;
      notifyListeners();
    }
  }

  /// `guest_cart` prices each variant once; this splits those rows back into the
  /// device's lines and prices in the add-ons each line stored.
  static void splitGuestRows(Map<String, dynamic> data, List<CartList> lines) {
    final Map<String, Map<String, dynamic>> byVariant = {};
    final dynamic rawRows = data['cart'];
    for (final dynamic row in rawRows is List ? rawRows : const []) {
      if (row is Map) {
        byVariant[row['product_variant_id'].toString()] =
            Map<String, dynamic>.from(row);
      }
    }

    double addonExtra = 0;
    final List<Map<String, dynamic>> rows = [];
    for (final CartList line in lines) {
      final Map<String, dynamic>? row = byVariant[line.productVariantId];
      if (row == null) continue;
      final double addonPrice = line.selectedAddons.fold(
        0,
        (double sum, AddonOption a) => sum + a.effectivePrice,
      );
      addonExtra += addonPrice * (int.tryParse(line.qty) ?? 0);
      rows.add({
        ...row,
        'qty': line.qty,
        'cart_id': line.guestKey,
        'addon_price': addonPrice,
        'selected_addons': [
          for (final AddonOption a in line.selectedAddons) a.toJson(),
        ],
      });
    }

    data['cart'] = rows;
    if (addonExtra > 0) {
      final double base = double.tryParse(data['sub_total'].toString()) ?? 0;
      data['sub_total'] = (base + addonExtra).toString();
    }
  }

  /// Drop prescription groups/selection for variants no longer in the cart
  /// (e.g. user removed a product after attaching its image). Called after each
  /// cart fetch.
  void _reconcilePrescriptions(BuildContext context) {
    context.read<PrescriptionProvider>().reconcile(
      cartItems.map((c) => c.productVariantId.toString()).toList(),
    );
  }

  Future removeItemFromCartList({
    required int productId,
    required int variantId,
  }) async {
    for (int i = 0; i < cartData.data.cart.length; i++) {
      CartItem cartItem = cartData.data.cart[i];

      if (cartItem.productId.toString() == productId.toString() &&
          cartItem.productVariantId.toString() == variantId.toString()) {
        cartData.data.cart.remove(cartItem);
        notifyListeners();
      }
    }
  }

  /// The cart row for this variant carrying exactly these add-on picks.
  ///
  /// Add-ons let one variant sit in the cart several times, so a stepper has to
  /// name the combination it drives rather than the variant.
  CartItem? lineFor({
    required String productId,
    required String productVariantId,
    List<String> addonIds = const <String>[],
  }) {
    final List<String> wanted = [...addonIds]..sort();
    for (final CartItem item in cartItems) {
      if (item.productId.toString() != productId ||
          item.productVariantId.toString() != productVariantId) {
        continue;
      }
      final List<String> has =
          item.selectedAddons.map((AddonOption a) => a.id).toList()..sort();
      if (has.length != wanted.length) continue;
      bool same = true;
      for (int i = 0; i < has.length; i++) {
        if (has[i] != wanted[i]) {
          same = false;
          break;
        }
      }
      if (same) return item;
    }
    return null;
  }

  /// This row's quantity, or "" when it is not in the cart — the empty string
  /// keeps "absent" distinct from "zero" for a rollback.
  String qtyOfLine(String cartId) {
    for (final CartItem item in cartItems) {
      if (item.cartId == cartId) return item.qty;
    }
    return "";
  }

  /// Writes a row's quantity locally so a stepper tap lands before the refetch.
  void setLineQuantity({required String cartId, required int qty}) {
    if (cartId.isEmpty || !hasCartData) return;
    final int index = cartData.data.cart.indexWhere(
      (CartItem item) => item.cartId == cartId,
    );
    if (index == -1) return;
    if (qty <= 0) {
      cartData.data.cart.removeAt(index);
    } else {
      cartData.data.cart[index].qty = qty.toString();
    }
    notifyListeners();
  }

  Future checkCartItemsStockStatus() async {
    bool isOneOrMoreItemsOutOfStock = false;
    for (int i = 0; i < cartData.data.cart.length; i++) {
      if (cartData.data.cart[i].status == "0") {
        isOneOrMoreItemsOutOfStock = true;
      }
    }
    return isOneOrMoreItemsOutOfStock;
  }

  setItemCount(int count) {
    totalItemsCount = count;
    notifyListeners();
  }

  Future setSubTotal(double newSubtotal) async {
    subTotal = newSubtotal;
    notifyListeners();
  }

  resetCartList() {
    subTotal = 0.0;
    totalItemsCount = 0;
    notifyListeners();
  }

  void refresh() {
    notifyListeners();
  }
}

import 'package:project/helper/utils/generalImports.dart';

class CartList {
  CartList({
    required this.productId,
    required this.productVariantId,
    required this.sellerId,
    required this.qty,
    this.cartId = "",
    this.selectedAddons = const [],
  });

  late final String productId;
  late final String productVariantId;
  late final String sellerId;
  late final String qty;

  /// The server row this mirrors. Empty on the guest cart; see [guestKey].
  late final String cartId;

  /// Guest cart only: the picks, stored the way the cart API echoes them.
  late final List<AddonOption> selectedAddons;

  /// The guest cart's stand-in for a row id: one variant can sit on several
  /// lines with different add-ons.
  String get guestKey => guestKeyFor(
    productVariantId,
    selectedAddons.map((AddonOption a) => a.id),
  );

  static String guestKeyFor(String variantId, Iterable<String> addonIds) =>
      "guest_${variantId}_${(addonIds.toList()..sort()).join("-")}";

  /// One entry per variant with quantities summed: `guest_cart` prices
  /// variants, not lines.
  static List<CartList> perVariant(List<CartList> lines) {
    final Map<String, CartList> byVariant = {};
    for (final CartList line in lines) {
      final int earlier =
          int.tryParse(byVariant[line.productVariantId]?.qty ?? "") ?? 0;
      byVariant[line.productVariantId] = CartList(
        productId: line.productId,
        productVariantId: line.productVariantId,
        sellerId: line.sellerId,
        qty: (earlier + (int.tryParse(line.qty) ?? 0)).toString(),
      );
    }
    return byVariant.values.toList();
  }

  CartList.fromJson(Map<String, dynamic> json) {
    productId = json['product_id'].toString();
    productVariantId = json['product_variant_id'].toString();
    sellerId = json['seller_id'].toString();
    qty = json['qty'].toString();
    cartId = (json['cart_id'] ?? "").toString();
    selectedAddons = parseSelectedAddons(json['selected_addons']);
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['product_id'] = productId;
    data['product_variant_id'] = productVariantId;
    data['seller_id'] = sellerId;
    data['qty'] = qty;
    data['cart_id'] = cartId;
    data['selected_addons'] = selectedAddons
        .map((AddonOption a) => a.toJson())
        .toList();
    return data;
  }

  // Function to convert List<CartList> to JSON string
  static String CartItemsToJson(List<CartList> cartItems) {
    final List<Map<String, dynamic>> jsonList = cartItems
        .map((cartItem) => cartItem.toJson())
        .toList();
    return jsonEncode(jsonList);
  }

  // Function to convert JSON string to List<CartList>
  static List<CartList> JsonToCartItems(String jsonString) {
    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((json) => CartList.fromJson(json)).toList();
  }
}

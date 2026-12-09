import 'package:project/models/addon.dart';
import 'package:project/models/productDetail.dart';
import 'package:project/models/productListItem.dart';

class Cart {
  Cart({
    required this.status,
    required this.message,
    required this.total,
    required this.data,
  });

  late final String status;
  late final String message;
  late final String total;
  late final CartData data;

  Cart.fromJson(Map<String, dynamic> json) {
    status = json['status'].toString();
    message = json['message'].toString();
    total = json['total'].toString();
    data = CartData.fromJson(json['data']);
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['status'] = status;
    itemData['message'] = message;
    itemData['total'] = total;
    itemData['data'] = data.toJson();
    return itemData;
  }
}

class CartData {
  CartData({
    required this.subTotal,
    required this.cart,
    required this.selfPickupMode,
    required this.doorStepDeliveryMode,
  });

  late final String subTotal;
  late final List<CartItem> cart;
  late final String selfPickupMode;
  late final String doorStepDeliveryMode;

  CartData.fromJson(Map<String, dynamic> json) {
    subTotal = json['sub_total'].toString();
    cart = List.from(json['cart']).map((e) => CartItem.fromJson(e)).toList();
    selfPickupMode = (json['self_pickup_mode'] ?? 0).toString();
    doorStepDeliveryMode = (json['doorstep_delivery_mode'] ?? 0).toString();
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['sub_total'] = subTotal;
    itemData['cart'] = cart.map((e) => e.toJson()).toList();
    itemData['self_pickup_mode'] = selfPickupMode;
    itemData['doorstep_delivery_mode'] = selfPickupMode;
    return itemData;
  }
}

class CartItem {
  CartItem({
    required this.productId,
    required this.sellerId,
    required this.productVariantId,
    required this.qty,
    required this.isDeliverable,
    required this.measurement,
    required this.discountedPrice,
    required this.price,
    required this.stock,
    required this.totalAllowedQuantity,
    required this.name,
    required this.unit_code,
    required this.status,
    required this.imageUrl,
    required this.requirePrescription,
    this.attributeValues,
  });

  late final String productId;
  late final String sellerId;
  late final String productVariantId;

  // Not final: a stepper tap rewrites it optimistically, before the refetch.
  late String qty;
  late final String isDeliverable;
  late final String isUnlimitedStock;
  late final String measurement;
  late final String discountedPrice;
  late final String price;
  late final String stock;
  late final String totalAllowedQuantity;
  late final String name;
  late final String unit_code;
  late final String status;
  late final String imageUrl;
  // "1" when this product needs a prescription image before checkout.
  late final String requirePrescription;
  CartProduct? product;
  List<AttributeValue>? attributeValues;

  /// This cart row's own id. Add-ons make `(productId, productVariantId)`
  /// ambiguous — the same variant can sit in the cart several times with
  /// different picks — so removal and quantity edits address the row by this.
  late final String cartId;

  /// The add-ons chosen for this row, already resolved to name and price.
  late final List<AddonOption> selectedAddons;

  /// Per-unit add-on total, as the server computed it. Not derived from
  /// [selectedAddons] locally: the server is the authority on what was charged,
  /// and a price edited after the item was carted must not silently re-price the
  /// line on screen.
  late final double addonPrice;

  CartItem.fromJson(Map<String, dynamic> json) {
    productId = json['product_id'].toString();
    sellerId = json['seller_id'].toString();
    productVariantId = json['product_variant_id'].toString();
    qty = json['qty'].toString();
    isDeliverable = json['is_deliverable'].toString();
    isUnlimitedStock = json['is_unlimited_stock'].toString();
    measurement = json['measurement'].toString();
    discountedPrice = json['discounted_price'].toString();
    price = json['price'].toString();
    stock = json['stock'].toString();
    totalAllowedQuantity = json['total_allowed_quantity'].toString();
    name = json['name'].toString();
    unit_code = json['unit_code'].toString();
    status = json['status'].toString();
    imageUrl = json['image_url'].toString();
    requirePrescription = (json['require_prescription'] ?? 0).toString();
    product = (json['product'] is Map<String, dynamic>)
        ? CartProduct.fromJson(json['product'] as Map<String, dynamic>)
        : null;
    attributeValues = parseAttributeValues(json['attribute_values']);
    cartId = (json['cart_id'] ?? "").toString();
    selectedAddons = parseSelectedAddons(json['selected_addons']);
    addonPrice = double.tryParse((json['addon_price'] ?? 0).toString()) ?? 0;
  }

  /// What one unit of this line costs, add-ons included. The variant price the
  /// API sends is the bare product; every total on screen has to add
  /// [addonPrice] or the cart will not match the bill.
  double get unitPriceWithAddons =>
      (double.tryParse(price) ?? 0) + addonPrice;

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['product_id'] = productId;
    data['seller_id'] = sellerId;
    data['product_variant_id'] = productVariantId;
    data['qty'] = qty;
    data['is_deliverable'] = isDeliverable;
    data['is_unlimited_stock'] = isUnlimitedStock;
    data['measurement'] = measurement;
    data['discounted_price'] = discountedPrice;
    data['price'] = price;
    data['stock'] = stock;
    data['total_allowed_quantity'] = totalAllowedQuantity;
    data['name'] = name;
    data['unit_code'] = unit_code;
    data['status'] = status;
    data['image_url'] = imageUrl;
    data['require_prescription'] = requirePrescription;
    data['cart_id'] = cartId;
    data['addon_price'] = addonPrice;
    data['selected_addons'] = selectedAddons
        .map((AddonOption e) => e.toJson())
        .toList();
    if (product != null) {
      data['product'] = product!.toJson();
    }
    if (attributeValues != null) {
      data['attribute_values'] = attributeValues!
          .map((e) => e.toJson())
          .toList();
    }
    return data;
  }
}

class CartProduct {
  String? id;
  ProductTranslation? translations;

  CartProduct({this.id, this.translations});

  CartProduct.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    translations = (json['translations'] is Map<String, dynamic>)
        ? ProductTranslation.fromJson(
            json['translations'] as Map<String, dynamic>,
          )
        : null;
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['id'] = id;
    if (translations != null) {
      data['translations'] = translations!.toJson();
    }
    return data;
  }
}

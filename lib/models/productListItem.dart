import 'package:project/helper/utils/constant.dart';
import 'package:project/models/productDetail.dart';

class ProductListItem {
  String? id;
  String? sellerId;
  String? name;
  String? averageRating;
  String? ratingCount;
  String? taxId;
  String? brandId;
  String? slug;
  String? categoryId;
  String? indicator;
  String? manufacturer;
  String? madeIn;
  String? status;
  String? isUnlimitedStock;
  String? totalAllowedQuantity;
  String? taxIncludedInPrice;
  String? longitude;
  String? latitude;
  String? maxDeliverableDistance;
  bool? isDeliverable;
  bool? isFavorite;

  /// "1" when this product may only be sold against a prescription. Pharmacy
  /// products only; other modules leave it "0". Defaulted rather than nullable
  /// so a response that omits it reads as "not required" instead of throwing.
  String requirePrescription = "0";
  List<Variants>? variants;
  String? imageUrl;
  bool? productRating;
  ProductTranslation? translations;

  ProductListItem({
    this.id,
    this.sellerId,
    this.name,
    this.averageRating,
    this.ratingCount,
    this.taxId,
    this.brandId,
    this.slug,
    this.categoryId,
    this.indicator,
    this.manufacturer,
    this.madeIn,
    this.status,
    this.isUnlimitedStock,
    this.totalAllowedQuantity,
    this.taxIncludedInPrice,
    this.longitude,
    this.latitude,
    this.maxDeliverableDistance,
    this.isDeliverable,
    this.isFavorite,
    this.variants,
    this.imageUrl,
    this.productRating,
    this.translations,
  });

  /// The photo to draw for this product, or "" when it has none.
  ///
  /// Falls back to the first variant's photo, because a product migrated to
  /// multi-variant carries no product-level `image_url` at all — every photo
  /// hangs off a variant instead. Reading only [imageUrl] leaves those blank,
  /// which is why the product cards and the "View More" avatar stack both went
  /// empty on migrated catalogues.
  ///
  /// "null" is treated as absent alongside empty: the models decode with
  /// `json['x'].toString()`, so a null column arrives as that literal string.
  ///
  /// Not a replacement for the product cards' own `_cardImage`, which falls
  /// back to the *selected* variant's photo. This one answers "any photo of
  /// this product" and is for places with no variant in hand.
  String get coverImage {
    final String cover = (imageUrl ?? "").trim();
    if (cover.isNotEmpty && cover != "null") return cover;
    final List<Variants> list = variants ?? const <Variants>[];
    for (final Variants variant in list) {
      final String image = variant.firstImage.trim();
      if (image.isNotEmpty && image != "null") return image;
    }
    return "";
  }

  ProductListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    sellerId = json['seller_id'].toString();
    name = json['name'].toString();
    averageRating = json['average_rating'].toString();
    ratingCount = json['rating_count'].toString();
    taxId = json['tax_id'].toString();
    brandId = json['brand_id'].toString();
    slug = json['slug'].toString();
    categoryId = json['category_id'].toString();
    indicator = json['indicator'].toString();
    manufacturer = json['manufacturer'].toString();
    madeIn = json['made_in'].toString();
    status = json['status'].toString();
    isUnlimitedStock = json['is_unlimited_stock'].toString();
    totalAllowedQuantity = json['total_allowed_quantity'].toString();
    taxIncludedInPrice = json['tax_included_in_price'].toString();
    longitude = json['longitude'].toString();
    latitude = json['latitude'].toString();
    maxDeliverableDistance = json['max_deliverable_distance'].toString();
    isDeliverable = json['is_deliverable'];
    isFavorite = json['is_favorite'];
    requirePrescription = (json['require_prescription'] ?? 0).toString();
    /* if (json['variants'] != null) {
      variants = <Variants>[];
      json['variants'].forEach((v) {
        variants!.add(new Variants.fromJson(v));
      });
    } */
    if (json['variants'] != null) {
      variants = <Variants>[];
      json['variants'].forEach((v) {
        variants!.add(Variants.fromJson(v));
      });

      // Automatically reorder after parsing
      variants = [
        ...variants!.where((v) => v.status != "0"), // Active on top
        ...variants!.where((v) => v.status == "0"), // Inactive at end
      ];
    }
    imageUrl = json['image_url'].toString();
    productRating = Constant.parseBool(json['product_rating']);
    translations = (json['translations'] is Map<String, dynamic>)
        ? ProductTranslation.fromJson(
            json['translations'] as Map<String, dynamic>,
          )
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['seller_id'] = this.sellerId;
    data['name'] = this.name;
    data['average_rating'] = this.averageRating;
    data['rating_count'] = this.ratingCount;
    data['tax_id'] = this.taxId;
    data['brand_id'] = this.brandId;
    data['slug'] = this.slug;
    data['category_id'] = this.categoryId;
    data['indicator'] = this.indicator;
    data['manufacturer'] = this.manufacturer;
    data['made_in'] = this.madeIn;
    data['status'] = this.status;
    data['is_unlimited_stock'] = this.isUnlimitedStock;
    data['total_allowed_quantity'] = this.totalAllowedQuantity;
    data['tax_included_in_price'] = this.taxIncludedInPrice;
    data['longitude'] = this.longitude;
    data['latitude'] = this.latitude;
    data['max_deliverable_distance'] = this.maxDeliverableDistance;
    data['is_deliverable'] = this.isDeliverable;
    data['is_favorite'] = this.isFavorite;
    if (this.variants != null) {
      data['variants'] = this.variants!.map((v) => v.toJson()).toList();
    }
    data['image_url'] = this.imageUrl;
    data['product_rating'] = productRating;
    if (this.translations != null) {
      data['translations'] = this.translations!.toJson();
    }
    return data;
  }
}

class Variants {
  String? id;
  String? type;
  String? status;
  String? measurement;
  String? price;
  String? discountedPrice;
  String? stock;
  String? stockUnitName;
  String? cartCount;
  String? taxableAmount;
  bool? fewQuantityLeft;
  List<AttributeValue>? attributeValues;

  /// Photos attached to this variant, newest API shape first.
  ///
  /// Products migrated to multi-variant hang every photo off a variant and
  /// leave the product-level `image_url` empty, so a card that only reads the
  /// product image renders blank for them. `products` returns this list;
  /// `shop` (the home payload) still omits it entirely, so home sections stay
  /// blank for those products until the backend sends it there too.
  List<String> images = const <String>[];

  Variants({
    this.id,
    this.type,
    this.status,
    this.measurement,
    this.price,
    this.discountedPrice,
    this.stock,
    this.stockUnitName,
    this.cartCount,
    this.taxableAmount,
    this.fewQuantityLeft,
    this.attributeValues,
  });

  /// First usable photo, or "" when the variant carries none.
  String get firstImage =>
      images.firstWhere((image) => image.trim().isNotEmpty, orElse: () => "");

  Variants.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    type = json['type'].toString();
    status = json['status'].toString();
    measurement = json['measurement'].toString();
    price = json['price'].toString();
    discountedPrice = json['discounted_price'].toString();
    stock = json['stock'].toString();
    stockUnitName = json['stock_unit_name'].toString();
    cartCount = json['cart_count'].toString();
    taxableAmount = json['taxable_amount'].toString();
    fewQuantityLeft = Constant.parseBool(json['few_quantity_left']);
    attributeValues = parseAttributeValues(json['attribute_values']);
    // Each entry is an object carrying `image_url`; absent on payloads that do
    // not send variant photos at all, which leaves this an empty list.
    images = (json['images'] is List)
        ? (json['images'] as List)
              .map((image) => (image is Map) ? "${image['image_url']}" : "")
              .where((image) => image.trim().isNotEmpty && image != "null")
              .toList(growable: false)
        : const <String>[];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['type'] = this.type;
    data['status'] = this.status;
    data['measurement'] = this.measurement;
    data['price'] = this.price;
    data['discounted_price'] = this.discountedPrice;
    data['stock'] = this.stock;
    data['stock_unit_name'] = this.stockUnitName;
    data['cart_count'] = this.cartCount;
    data['taxable_amount'] = this.taxableAmount;
    data['few_quantity_left'] = this.fewQuantityLeft;
    if (this.attributeValues != null) {
      data['attribute_values'] = this.attributeValues!
          .map((e) => e.toJson())
          .toList();
    }
    return data;
  }
}

/// One attribute value carried by a variant (e.g. Size=M, Color=Red, "1 KG").
/// Replaces the old unit/measurement pair now that units are gone from the API.
class AttributeValue {
  final String id;
  final String attributeId;
  final String value;
  final String? shortCode;
  final String? colorCode;
  final String? imageUrl;
  final int sequence;
  final String? attributeName;
  final String? attributeType;

  AttributeValue({
    required this.id,
    required this.attributeId,
    required this.value,
    this.shortCode,
    this.colorCode,
    this.imageUrl,
    this.sequence = 0,
    this.attributeName,
    this.attributeType,
  });

  factory AttributeValue.fromJson(Map<String, dynamic> json) {
    final dynamic attr = json['attribute'];
    final Map<String, dynamic>? attrMap = (attr is Map<String, dynamic>)
        ? attr
        : null;
    final dynamic attrTrans = attrMap?['translations'];
    return AttributeValue(
      id: json['id'].toString(),
      attributeId: json['attribute_id'].toString(),
      value: _clean(json['value']) ?? "",
      shortCode: _clean(json['short_code']),
      colorCode: _clean(json['color_code']),
      imageUrl: _clean(json['image_url']),
      sequence: int.tryParse(json['sequence'].toString()) ?? 0,
      attributeName:
          _clean(attrMap?['name']) ??
          _clean(
            (attrTrans is Map<String, dynamic>) ? attrTrans['name'] : null,
          ),
      attributeType: _clean(attrMap?['type']),
    );
  }

  /// null-safe string: turns null / "" / "null" into null.
  static String? _clean(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return (s.isEmpty || s == "null") ? null : s;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'attribute_id': attributeId,
    'value': value,
    'short_code': shortCode,
    'color_code': colorCode,
    'image_url': imageUrl,
    'sequence': sequence,
  };

  /// Label for this single value, decided by which field is populated
  /// (field-presence, not attribute.type — so it also works on the cart
  /// response, which omits the nested `attribute` object):
  ///   color/image      → the value name ("Black")
  ///   numeric text     → "value shortCode" ("41 KG") — unit-style
  ///   descriptive text → the value alone ("M", "small")
  ///
  /// The short code is only appended to numeric values: for a unit-style
  /// attribute ("41" + "KG") it is the unit and must show, but for a
  /// descriptive one ("M" + "M", "small" + "s") it just duplicates the value.
  String get label {
    if (colorCode != null || imageUrl != null) return value;
    final sc = shortCode ?? "";
    if (sc.isNotEmpty && double.tryParse(value) != null) return "$value $sc";
    return value;
  }

  /// Which shape the variant selector draws for this value.
  ///
  /// `attribute.type` is what the admin actually chose, so it wins — including
  /// for an image attribute whose value has no picture yet, which presence
  /// alone would misread as text and drop into a pill mid-row.
  ///
  /// It is absent from the cart-shaped response, which omits the nested
  /// `attribute` object entirely, so field presence is the fallback. Same
  /// reasoning as [label], which is presence-only because a cart row has no
  /// selector to keep uniform.
  AttributeDisplay get display {
    switch (attributeType) {
      case "image":
        return AttributeDisplay.image;
      case "color":
        return AttributeDisplay.color;
      case "text":
        return AttributeDisplay.text;
    }
    if (imageUrl != null) return AttributeDisplay.image;
    if (colorCode != null) return AttributeDisplay.color;
    return AttributeDisplay.text;
  }
}

/// The three shapes an attribute's values can be picked with: a text pill
/// (Figma 1421:5689), a colour swatch card, or an image card (814:6712).
enum AttributeDisplay { text, color, image }

/// Parses a raw `attribute_values` json array into a typed list.
List<AttributeValue> parseAttributeValues(dynamic raw) {
  if (raw is List) {
    return raw
        .whereType<Map<String, dynamic>>()
        .map((e) => AttributeValue.fromJson(e))
        .toList();
  }
  return [];
}

/// Joins a variant's attribute values into one label, ordered by sequence
/// ("41 KG", "M • Red"). Empty list → the raw measurement string as a last
/// resort (no unit lookup); backend guarantees non-empty for new products.
String attributeValuesLabel(
  List<AttributeValue>? values, {
  String? fallbackMeasurement,
}) {
  if (values != null && values.isNotEmpty) {
    final sorted = [...values]
      ..sort((a, b) => a.sequence.compareTo(b.sequence));
    return sorted.map((e) => e.label).where((e) => e.isNotEmpty).join(" • ");
  }
  final m = fallbackMeasurement;
  return (m != null && m.isNotEmpty && m != "null") ? m : "";
}

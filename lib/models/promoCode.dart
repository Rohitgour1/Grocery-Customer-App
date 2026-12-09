class PromoCode {
  PromoCode({
    required this.status,
    required this.message,
    required this.total,
    required this.data,
  });

  late final String status;
  late final String message;
  late final String total;
  late final List<PromoCodeData> data;

  PromoCode.fromJson(Map<String, dynamic> json) {
    status = json['status'].toString();
    message = json['message'].toString();
    total = json['total'].toString();
    data = List.from(
      json['data'],
    ).map((e) => PromoCodeData.fromJson(e)).toList();
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['status'] = status;
    itemData['message'] = message;
    itemData['total'] = total;
    itemData['data'] = data.map((e) => e.toJson()).toList();
    return itemData;
  }
}

class PromoCodeData {
  PromoCodeData({
    required this.id,
    required this.isApplicable,
    required this.message,
    required this.promoCode,
    required this.imageUrl,
    required this.promoCodeMessage,
    required this.total,
    required this.discount,
    required this.discountedAmount,
    this.availableTill,
    this.minOrderAmount,
    this.maxOrderAmount,
    this.translations,
  });

  late final String id;
  late final String isApplicable;
  late final String message;
  late final String promoCode;
  late final String imageUrl;
  late final String promoCodeMessage;
  late final String total;
  late final String discount;
  late final String discountedAmount;

  /// Offer terms shown as bullets on the promo card (Figma 627:8191). Null until
  /// the backend sends the key, and the card just renders fewer bullets.
  late final String? availableTill;
  late final String? minOrderAmount;
  late final String? maxOrderAmount;
  PromoCodeTranslation? translations;

  PromoCodeData.fromJson(Map<String, dynamic> json) {
    id = json['promo_code_id'].toString();
    isApplicable = json['is_applicable'].toString();
    message = json['message'].toString();
    promoCode = json['promo_code'].toString();
    imageUrl = json['image_url'].toString();
    promoCodeMessage = json['promo_code_message'].toString();
    total = json['total'].toString();
    discount = json['discount'].toString();
    discountedAmount = json['discounted_amount'].toString();
    // Second key on two of these is the older admin column name, kept as a
    // fallback so the card fills in whichever the API ends up sending.
    availableTill = _optional(json['available_till'] ?? json['end_date']);
    minOrderAmount = _optional(json['min_order_amount']);
    maxOrderAmount = _optional(
      json['max_order_amount'] ?? json['max_discount_amount'],
    );
    translations = (json['translations'] is Map<String, dynamic>)
        ? PromoCodeTranslation.fromJson(
            json['translations'] as Map<String, dynamic>,
          )
        : null;
  }

  /// How much more the cart needs before this offer can be used, or null when
  /// the minimum is already met, absent, or unparseable.
  ///
  /// [isApplicable] is the server's verdict and covers more than the order
  /// total — expiry, usage limits, per-user caps. So a disabled button is not
  /// proof of a shortfall, and this returns null unless the gap is genuinely
  /// positive. Callers should fall back to the coupon's own message when it is.
  double? shortfallFrom(double subTotal) {
    final double? minimum = double.tryParse(minOrderAmount ?? "");
    if (minimum == null || minimum <= 0) return null;
    final double gap = minimum - subTotal;
    return gap > 0 ? gap : null;
  }

  /// `null` for a missing key, but also for the string "null" — the API sends
  /// unset columns that way, and a raw toString() would print it as a bullet.
  static String? _optional(dynamic value) {
    final String text = value?.toString().trim() ?? "";
    if (text.isEmpty || text == "null") return null;
    return text;
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['id'] = id;
    itemData['is_applicable'] = isApplicable;
    itemData['message'] = message;
    itemData['promo_code'] = promoCode;
    itemData['image_url'] = imageUrl;
    itemData['promo_code_message'] = promoCodeMessage;
    itemData['total'] = total;
    itemData['discount'] = discount;
    itemData['discounted_amount'] = discountedAmount;
    itemData['available_till'] = availableTill;
    itemData['min_order_amount'] = minOrderAmount;
    itemData['max_order_amount'] = maxOrderAmount;
    if (translations != null) {
      itemData['translations'] = translations!.toJson();
    }
    return itemData;
  }
}

class PromoCodeTranslation {
  String? lang;
  String? message;

  PromoCodeTranslation({this.lang, this.message});

  PromoCodeTranslation.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    message = json['message']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['message'] = this.message;
    return data;
  }
}

import 'dart:core';

import 'package:project/helper/utils/constant.dart';
import 'package:project/models/addon.dart';
import 'package:project/models/additionalCharges.dart';
import 'package:project/models/productListItem.dart'
    show AttributeValue, parseAttributeValues;

class Order {
  Order({
    this.id,
    this.userId,
    this.transactionId,
    this.otp,
    this.mobile,
    this.orderNote,
    this.total,
    this.deliveryCharge,
    this.taxAmount,
    this.taxPercentage,
    this.walletBalance,
    this.discount,
    this.promoCode,
    this.promoDiscount,
    this.finalTotal,
    this.paymentMethod,
    this.orderAddress,
    this.deliveryBoyName,
    this.deliveryBoyNumber,
    this.latitude,
    this.longitude,
    this.deliveryTime,
    this.activeStatus,
    this.orderFrom,
    this.pincodeId,
    this.addressId,
    this.areaId,
    this.bankTransferMessage,
    this.bankTransferStatus,
    this.userName,
    this.discountRupees,
    this.items,
    this.date,
    this.createdAt,
    this.status,
    this.additionalCharges,
    this.remainingTotal,
    this.remainingFinal,
    this.orderType,
    this.pickupAddress,
    this.productRating,
    this.orderStatusName,
    this.isDeliveryChargeRefundable,
    this.estimateDate,
  });

  String? id;
  List<List>? status;
  String? userId;
  String? transactionId;
  String? otp;
  String? mobile;
  String? orderNote;
  String? total;
  String? deliveryCharge;
  String? taxAmount;
  String? taxPercentage;
  String? walletBalance;
  String? discount;
  String? promoCode;
  String? promoDiscount;
  String? finalTotal;
  String? paymentMethod;
  String? orderAddress;
  String? deliveryBoyName;
  String? deliveryBoyNumber;
  String? latitude;
  String? longitude;
  String? deliveryTime;
  String? activeStatus;
  String? orderFrom;
  String? pincodeId;
  String? addressId;
  String? areaId;
  String? bankTransferMessage;
  String? bankTransferStatus;
  String? userName;
  String? discountRupees;
  String? date;
  String? createdAt;
  List<OrderItem>? items;
  List<AdditionalCharges>? additionalCharges;
  String? remainingTotal;
  String? remainingFinal;
  String? orderType;
  PickupAddress? pickupAddress;
  bool? productRating;
  String? orderStatusName;
  String? isDeliveryChargeRefundable;
  String? estimateDate;

  /// Rebuilt from items the way the website does: items sharing an image set
  /// form one group, numbered in item order.
  List<OrderPrescriptionGroup> get prescriptionGroups {
    final Map<String, OrderPrescriptionGroup> byImages = {};
    for (final OrderItem item in items ?? const <OrderItem>[]) {
      if (item.prescriptions.isEmpty) continue;
      final String key = ([...item.prescriptions]..sort()).join("|");
      final OrderPrescriptionGroup group = byImages.putIfAbsent(
        key,
        () => OrderPrescriptionGroup(images: item.prescriptions),
      );
      String name = _orderValue(item.productName);
      if (name.isEmpty) name = _orderValue(item.name);
      if (name.isEmpty) name = "#${item.variantId}";
      if (!group.productNames.contains(name)) group.productNames.add(name);
    }
    return byImages.values.toList();
  }

  Order copyWith({
    List<OrderItem>? orderItems,
    String? updatedActiveStatus,
    String? newTotal,
    String? newFinalTotal,
  }) {
    return Order(
      id: id,
      userId: userId,
      transactionId: transactionId,
      otp: otp,
      mobile: mobile,
      orderNote: orderNote,
      total: newTotal ?? total,
      deliveryCharge: deliveryCharge,
      taxAmount: taxAmount,
      taxPercentage: taxPercentage,
      walletBalance: walletBalance,
      discount: discount,
      promoCode: promoCode,
      promoDiscount: promoDiscount,
      finalTotal: newFinalTotal ?? finalTotal,
      paymentMethod: paymentMethod,
      orderAddress: orderAddress,
      deliveryBoyName: deliveryBoyName,
      deliveryBoyNumber: deliveryBoyNumber,
      latitude: latitude,
      longitude: longitude,
      deliveryTime: deliveryTime,
      activeStatus: updatedActiveStatus ?? activeStatus,
      orderFrom: orderFrom,
      pincodeId: pincodeId,
      addressId: addressId,
      areaId: areaId,
      bankTransferMessage: bankTransferMessage,
      bankTransferStatus: bankTransferStatus,
      userName: userName,
      discountRupees: discountRupees,
      items: orderItems ?? items,
      date: date,
      createdAt: createdAt,
      status: status,
      remainingTotal: remainingTotal,
      remainingFinal: remainingFinal,
      orderType: orderType,
      pickupAddress: pickupAddress,
      productRating: productRating,
      orderStatusName: orderStatusName,
      estimateDate: estimateDate,
      isDeliveryChargeRefundable: isDeliveryChargeRefundable,
    );
  }

  Order.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    date = json['date'].toString();
    createdAt = json['created_at'].toString();
    userId = json['user_id'].toString();
    transactionId = json['transaction_id'].toString();
    otp = json['otp'].toString();
    mobile = json['mobile'].toString();
    orderNote = json['order_note'].toString();
    total = json['total'].toString();
    deliveryCharge = json['delivery_charge'].toString();
    taxAmount = json['tax_amount'].toString();
    taxPercentage = json['tax_percentage'].toString();
    walletBalance = json['wallet_balance'].toString();
    discount = json['discount'].toString();
    promoCode = json['promo_code'].toString();
    promoDiscount = json['promo_discount'].toString();
    finalTotal = json['final_total'].toString();
    paymentMethod = json['payment_method'].toString();
    orderAddress = json['order_address'].toString();
    deliveryBoyName = json['delivery_boy_name'].toString();
    deliveryBoyNumber = json['delivery_boy_mobile'].toString();
    latitude = json['latitude'].toString();
    longitude = json['longitude'].toString();
    deliveryTime = json['delivery_time'].toString();
    activeStatus = json['active_status'].toString();
    orderFrom = json['order_from'].toString();
    pincodeId = json['pincode_id'].toString();
    addressId = json['address_id'].toString();
    areaId = json['area_id'].toString();
    bankTransferMessage = json['bank_transfer_message'].toString();
    bankTransferStatus = json['bank_transfer_status'].toString();
    userName = json['user_name'].toString();
    discountRupees = json['discount_rupees'].toString();

    status = ((json['status'] ?? []) as List)
        .map((orderStatus) => List.from(orderStatus))
        .toList();

    items = ((json['items'] ?? []) as List)
        .map((orderItem) => OrderItem.fromJson(Map.from(orderItem ?? {})))
        .toList();
    additionalCharges =
        (json['additional_charges'] != null &&
            json['additional_charges'] is List)
        ? List<AdditionalCharges>.from(
            json['additional_charges'].map(
              (x) => AdditionalCharges.fromJson(x),
            ),
          )
        : [];
    remainingTotal = (json['remaining_total'] ?? "0.0").toString();
    remainingFinal = (json['remaining_final'] ?? "0.0").toString();
    orderType = json['order_type'] ?? "doorstep";
    // pickupAddress = (json['pickup_address'] != null && json['pickup_address'].isNotEmpty) ? PickupAddress.fromJson(json['pickup_address'][0]) : null;
    List pickupAddressList = [];

    if (json['pickup_address'] != null) {
      if (json['pickup_address'] is List) {
        pickupAddressList = json['pickup_address'];
      } else if (json['pickup_address'] is Map) {
        pickupAddressList = [json['pickup_address']];
      }
    }

    pickupAddress = pickupAddressList.isNotEmpty
        ? PickupAddress.fromJson(pickupAddressList[0])
        : null;
    productRating = Constant.parseBool(json['product_rating']);
    orderStatusName = json['order_status_name']?.toString();
    isDeliveryChargeRefundable =
        json['is_delivery_charge_refundable']?.toString() ?? "0";
    estimateDate = json['estimate_date'] ?? "";
  }
}

class OrderPrescriptionGroup {
  OrderPrescriptionGroup({required this.images});

  final List<String> images;
  final List<String> productNames = [];
}

/// Trims a decoded value and treats the stringified-null forms as absent.
String _orderValue(String? raw) {
  final String value = (raw ?? "").trim();
  return (value.isEmpty || value == "null") ? "" : value;
}

class OrderItem {
  OrderItem({
    this.id,
    this.userId,
    this.orderId,
    this.productName,
    this.variantName,
    this.productId,
    this.quantity,
    this.price,
    this.taxAmount,
    this.taxPercentage,
    this.subTotal,
    this.status,
    this.activeStatus,
    this.sellerId,
    this.variantId,
    this.name,
    this.manufacturer,
    this.madeIn,
    this.measurement,
    this.unit,
    this.imageUrl,
    this.cancelableStatus,
    this.returnStatus,
    this.sellerName,
    this.tillStatus,
    this.returnRequested,
    this.returnReason,
    this.itemRating,
    this.returnRemarks,
    this.refundAmount,
    this.translations,
    this.discountedPrice,
    this.cancellationReason,
    this.prescriptions = const [],
  });

  String? id;
  String? userId;
  String? orderId;
  String? productName;
  String? variantName;
  String? productId;
  String? quantity;
  String? price;
  String? taxAmount;
  String? taxPercentage;
  String? subTotal;
  String? status;
  String? activeStatus;
  String? sellerId;
  String? variantId;
  String? name;
  String? manufacturer;
  String? madeIn;
  String? measurement;
  // OrderItemUnit? unit;
  String? unit;

  /// Size/colour/etc. the variant was ordered at. The order payload carries the
  /// same `attribute_values` shape the catalogue does, and its nested
  /// `attribute.translations.name` is the unit ("ML", "GM", "Pack") for
  /// products whose legacy `unit` column was never filled in.
  List<AttributeValue>? attributeValues;

  /// Food-module add-ons this line was ordered with, already resolved to name
  /// and price. Empty for every other line.
  List<AddonOption>? selectedAddons;

  /// Per-unit add-on total for this line, as charged. Kept separate from
  /// [price], which stays the bare product price the rest of the screens print.
  double addonPrice = 0;

  /// What the order screens print under the quantity, e.g. "200 ML", "10 pack".
  ///
  /// `unit` is null on most rows and [OrderItem.fromJson] used to stringify it,
  /// so both screens rendered the literal "10 null". Falls back to the
  /// attribute's own name, then to the bare measurement.
  String get measurementLabel {
    final String size = _orderValue(measurement);
    if (size.isEmpty) return "";

    final String legacy = _orderValue(unit);
    if (legacy.isNotEmpty) return "$size $legacy";

    for (final AttributeValue value in attributeValues ?? const []) {
      final String name = value.attributeName ?? "";
      if (name.isNotEmpty && name != "null") return "$size $name";
    }
    return size;
  }
  String? imageUrl;
  String? cancelableStatus;
  String? returnStatus;
  String? tillStatus;
  String? sellerName;
  String? returnRequested;
  String? returnReason;
  List<ItemRating>? itemRating;
  String? returnRemarks;
  String? refundAmount;
  OrderItemTranslation? translations;
  String? discountedPrice;
  String? cancellationReason;
  List<String> prescriptions = const [];

  OrderItem copyWith({
    String? itemActiveStatus,
    List<ItemRating>? updatedItemRating,
  }) {
    return OrderItem(
      id: id,
      userId: userId,
      orderId: orderId,
      productName: productName,
      variantName: variantName,
      productId: productId,
      quantity: quantity,
      price: price,
      taxAmount: taxAmount,
      taxPercentage: taxPercentage,
      subTotal: subTotal,
      status: status,
      activeStatus: itemActiveStatus ?? activeStatus,
      sellerId: sellerId,
      variantId: variantId,
      name: name,
      manufacturer: manufacturer,
      madeIn: madeIn,
      measurement: measurement,
      unit: unit,
      imageUrl: imageUrl,
      cancelableStatus: cancelableStatus,
      returnStatus: returnStatus,
      sellerName: sellerName,
      tillStatus: tillStatus,
      returnRequested: returnRequested,
      returnReason: returnStatus,
      itemRating: updatedItemRating ?? itemRating,
      returnRemarks: returnRemarks,
      refundAmount: refundAmount,
      translations: translations,
      discountedPrice: discountedPrice,
      cancellationReason: cancellationReason,
      prescriptions: prescriptions,
    );
  }

  OrderItem.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    userId = json['user_id'].toString();
    returnStatus = json['return_status'].toString();
    cancelableStatus = json['cancelable_status'].toString();
    tillStatus = json['till_status'].toString();
    orderId = json['order_id'].toString();
    productName = json['product_name'].toString();
    variantName = json['variant_name'].toString();
    productId = json['product_id'].toString();
    quantity = json['quantity'].toString();
    price = json['price'].toString();
    taxAmount = json['tax_amount'].toString();
    taxPercentage = json['tax_percentage'].toString();
    subTotal = json['sub_total'].toString();
    status = json['status'].toString();
    activeStatus = json['active_status'].toString();
    sellerId = json['seller_id'].toString();
    variantId = json['variant_id'].toString();
    name = json['name'].toString();
    manufacturer = json['manufacturer'].toString();
    madeIn = json['made_in'].toString();
    measurement = json['measurement']?.toString();
    // Not `.toString()`: on a JSON null that yields the literal "null", which
    // is a non-null String, so every `?? ""` downstream silently passed it
    // through and the UI printed "10 null".
    unit = json['unit']?.toString();
    attributeValues = parseAttributeValues(json['attribute_values']);
    imageUrl = json['image_url'].toString();
    sellerName = json['seller_name'].toString();
    returnRequested = json['return_requested'].toString();
    returnReason = json['return_reason'].toString();

    itemRating = ((json['item_rating'] ?? []) as List)
        .map((orderItem) => ItemRating.fromJson(Map.from(orderItem ?? {})))
        .toList();
    returnRemarks = json['return_remarks'] ?? "";
    refundAmount = (json['refund_amount'] ?? 0).toString();
    translations = (json['translations'] is Map<String, dynamic>)
        ? OrderItemTranslation.fromJson(
            json['translations'] as Map<String, dynamic>,
          )
        : null;
    discountedPrice = (json['discounted_price'] ?? 0).toString();
    cancellationReason = json['cancellation_reason'] ?? "";
    selectedAddons = parseSelectedAddons(json['selected_addons']);
    addonPrice = double.tryParse((json['addon_price'] ?? 0).toString()) ?? 0;
    final dynamic urls = json['prescriptions'];
    prescriptions = urls is List
        ? urls
              .map((url) => _orderValue(url?.toString()))
              .where((url) => url.isNotEmpty)
              .toList()
        : [];
  }
}

class OrderItemTranslation {
  String? lang;
  String? name;

  OrderItemTranslation({this.lang, this.name});

  OrderItemTranslation.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    name = json['name']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['name'] = this.name;
    return data;
  }
}

class OrderItemUnit {
  String? lang;
  String? name;
  String? shortCode;

  OrderItemUnit({this.lang, this.name, this.shortCode});

  OrderItemUnit.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    name = json['name']?.toString();
    shortCode = json['short_code']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['name'] = this.name;
    data['short_code'] = this.shortCode;
    return data;
  }
}

//

class ItemRating {
  String? id;
  String? productId;
  String? userId;
  String? rate;
  String? review;
  String? status;
  String? updatedAt;
  ItemRatingUser? user;
  List<ItemRatingImages>? images;

  ItemRating({
    this.id,
    this.productId,
    this.userId,
    this.rate,
    this.review,
    this.status,
    this.updatedAt,
    this.user,
    this.images,
  });

  ItemRating.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    productId = json['product_id'].toString();
    userId = json['user_id'].toString();
    rate = json['rate'].toString();
    review = json['review'].toString();
    status = json['status'].toString();
    updatedAt = json['updated_at'].toString();
    user = json['user'] != null
        ? new ItemRatingUser.fromJson(json['user'])
        : null;
    if (json['images'] != null) {
      images = <ItemRatingImages>[];
      json['images'].forEach((v) {
        images!.add(new ItemRatingImages.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['product_id'] = this.productId;
    data['user_id'] = this.userId;
    data['rate'] = this.rate;
    data['review'] = this.review;
    data['status'] = this.status;
    data['updated_at'] = this.updatedAt;
    if (this.user != null) {
      data['user'] = this.user!.toJson();
    }
    if (this.images != null) {
      data['images'] = this.images!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class ItemRatingUser {
  String? id;
  String? name;
  String? profile;

  ItemRatingUser({this.id, this.name, this.profile});

  ItemRatingUser.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    name = json['name'].toString();
    profile = json['profile'].toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['profile'] = this.profile;
    return data;
  }
}

class ItemRatingImages {
  String? id;
  String? productRatingId;
  String? image;
  String? imageUrl;

  ItemRatingImages({this.id, this.productRatingId, this.image, this.imageUrl});

  ItemRatingImages.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    productRatingId = json['product_rating_id'].toString();
    image = json['image'].toString();
    imageUrl = json['image_url'].toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['product_rating_id'] = this.productRatingId;
    data['image'] = this.image;
    data['image_url'] = this.imageUrl;
    return data;
  }
}

class PickupAddress {
  String? pickupLatitude;
  String? pickupLongitude;
  String? pickupStoreAddress;
  String? openingTime;
  String? closingTime;
  String? sellerMobile;

  PickupAddress({
    this.pickupLatitude,
    this.pickupLongitude,
    this.pickupStoreAddress,
    this.openingTime,
    this.closingTime,
    this.sellerMobile,
  });

  PickupAddress.fromJson(Map<String, dynamic> json) {
    pickupLatitude = json['pickup_latitude'] ?? "";
    pickupLongitude = json['pickup_longitude'] ?? "";
    pickupStoreAddress = json['pickup_store_address'] ?? "";
    openingTime = json['opening_time'] ?? "";
    closingTime = json['closing_time'] ?? "";
    sellerMobile = json['seller_mobile'] ?? "";
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['pickup_latitude'] = this.pickupLatitude;
    data['pickup_longitude'] = this.pickupLongitude;
    data['pickup_store_address'] = this.pickupStoreAddress;
    data['opening_time'] = this.openingTime;
    data['closing_time'] = this.closingTime;
    data['seller_mobile'] = this.sellerMobile;
    return data;
  }
}

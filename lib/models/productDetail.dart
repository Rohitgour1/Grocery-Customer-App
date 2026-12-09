import 'package:project/helper/utils/constant.dart';
import 'package:project/models/addon.dart';
import 'package:project/models/customField.dart';
import 'package:project/models/homeScreenData.dart';
import 'package:project/models/productListItem.dart';

class ProductDetail {
  ProductDetail({
    required this.status,
    required this.message,
    required this.total,
    required this.data,
  });

  late final String status;
  late final String message;
  late final String total;
  late final ProductData data;

  ProductDetail.fromJson(Map<String, dynamic> json) {
    status = json['status'].toString();
    message = json['message'].toString();
    total = json['total'].toString();
    data = ProductData.fromJson(json['data']);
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

class ProductData {
  ProductData({
    required this.id,
    required this.name,
    required this.taxId,
    required this.brandId,
    required this.brandName,
    required this.slug,
    required this.categoryId,
    required this.indicator,
    required this.manufacturer,
    required this.madeIn,
    required this.madeInId,
    required this.returnStatus,
    required this.cancelableStatus,
    required this.tillStatus,
    required this.description,
    required this.status,
    required this.isApproved,
    required this.returnDays,
    required this.type,
    required this.isUnlimitedStock,
    required this.codAllowed,
    required this.totalAllowedQuantity,
    required this.taxIncludedInPrice,
    required this.fssaiLicNo,
    required this.categoryName,
    required this.dType,
    required this.sellerName,
    required this.sellerId,
    this.sellerProductCount,
    required this.images,
    required this.isFavorite,
    required this.variants,
    required this.imageUrl,
    required this.translations,
    this.category,
    this.seller,
    this.brand,
    this.country,
  });

  late final String id;
  late final String name;
  late final String taxId;
  late final String brandId;
  late final String brandName;
  late final String slug;
  late final String categoryId;
  late final String indicator;
  late final String manufacturer;
  late final String madeIn;
  late final String madeInId;
  late final String returnStatus;
  late final String cancelableStatus;
  late final String tillStatus;
  late final String description;
  late final String status;
  late final String isApproved;
  late final String returnDays;
  late final String type;
  late final String isUnlimitedStock;
  late final String codAllowed;
  late final String totalAllowedQuantity;
  late final String taxIncludedInPrice;
  late final String fssaiLicNo;
  late final String categoryName;
  late final String dType;
  late final String sellerName;
  late final String sellerId;

  /// Total products this seller lists. Nullable: older API builds omit
  /// `seller_total_products`, and the store row hides the line when it is null.
  String? sellerProductCount;
  late final List<String> images;
  late final bool isFavorite;

  /// "1" when this product may only be sold against a prescription. Pharmacy
  /// products only; other modules leave it "0". Defaulted rather than late so a
  /// response that omits it reads as "not required" instead of throwing.
  String requirePrescription = "0";
  late final List<ProductDetailVariants> variants;
  late final String imageUrl;
  late final String tagNames;
  late final bool productRating;
  late final ProductTranslation translations;
  CategoryItem? category;
  SellerItem? seller;
  BrandItem? brand;
  CountryItem? country;

  /// Admin-defined extras, keyed by custom field id. Empty unless the admin
  /// configured `module=product` fields and filled them in for this product.
  late final CustomFieldValues customFieldValues;

  /// Empty means "add straight to cart". Defaulted, not late: the placeholder
  /// from [fromProductListItem] never sets it.
  List<AddonGroup> addonGroups = const [];

  bool get hasAddons => addonGroups.isNotEmpty;

  ProductData.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    name = json['name'].toString();
    taxId = json['tax_id'].toString();
    brandId = json['brand_id'].toString();
    brandName = json['brand_name'].toString();
    slug = json['slug'].toString();
    categoryId = json['category_id'].toString();
    indicator = json['indicator'].toString();
    manufacturer = json['manufacturer'].toString();
    // `made_in` is the country object on this endpoint but a bare id inside the
    // nested `variants[].product` copies, so read whichever shape arrived.
    final dynamic madeInJson = json['made_in'];
    madeIn = (madeInJson is Map ? madeInJson['id'] : madeInJson).toString();
    madeInId = json['made_in_id']?.toString() ?? madeIn;
    returnStatus = json['return_status'].toString();
    cancelableStatus = json['cancelable_status'].toString();
    tillStatus = json['till_status'].toString();
    description = json['description'].toString();
    status = json['status'].toString();
    isApproved = json['is_approved'].toString();
    returnDays = (json['return_days']?.toString() ?? "0");
    type = json['type'].toString();
    isUnlimitedStock = json['is_unlimited_stock'].toString();
    codAllowed = json['cod_allowed'].toString();
    totalAllowedQuantity = json['total_allowed_quantity'].toString();
    taxIncludedInPrice = json['tax_included_in_price'].toString();
    fssaiLicNo = json['fssai_lic_no'].toString();
    categoryName = json['category_name'].toString();
    dType = json['d_type'].toString();
    sellerName = json['seller_name'].toString();
    sellerId = json['seller_id'].toString();
    sellerProductCount = json['seller_total_products']?.toString();
    images = List.castFrom<dynamic, String>(json['images']);
    isFavorite = json['is_favorite'] ?? false;
    requirePrescription = (json['require_prescription'] ?? 0).toString();
    variants = List.from(
      json['variants'],
    ).map((e) => ProductDetailVariants.fromJson(e)).toList();
    imageUrl = json['image_url'].toString();
    tagNames = json['tag_names'].toString();
    productRating = (json['product_rating'] ?? false);
    translations = (json['translations'] != null
        ? new ProductTranslation.fromJson(json['translations'])
        : null)!;
    category = (json['category'] is Map<String, dynamic>)
        ? CategoryItem.fromJson(json['category'] as Map<String, dynamic>)
        : null;
    seller = (json['seller'] is Map<String, dynamic>)
        ? SellerItem.fromJson(json['seller'] as Map<String, dynamic>)
        : null;
    brand = (json['brand'] is Map<String, dynamic>)
        ? BrandItem.fromJson(json['brand'] as Map<String, dynamic>)
        : null;
    // The country of origin arrives as `made_in`; `country` is only there on a
    // round-trip through [toJson], which writes the object under that name.
    country = (madeInJson is Map<String, dynamic>)
        ? CountryItem.fromJson(madeInJson)
        : (json['country'] is Map<String, dynamic>)
        ? CountryItem.fromJson(json['country'] as Map<String, dynamic>)
        : null;
    // Products still answer with the flat map; read both so the spec section
    // survives the same migration `user_details` already took.
    customFieldValues = CustomFieldValues.fromRecord(json);
    addonGroups = parseAddonGroupList(json['addon_groups']);
  }

  factory ProductData.fromProductListItem(ProductListItem item) {
    final List<String> imgs = [];
    if (item.imageUrl != null &&
        item.imageUrl!.trim().isNotEmpty &&
        item.imageUrl != "null") {
      imgs.add(item.imageUrl!.trim());
    }
    if (item.variants != null) {
      for (final v in item.variants!) {
        for (final img in v.images) {
          if (img.trim().isNotEmpty &&
              img != "null" &&
              !imgs.contains(img.trim())) {
            imgs.add(img.trim());
          }
        }
      }
    }

    final productData = ProductData(
      id: item.id?.toString() ?? "",
      name: item.name ?? "",
      taxId: item.taxId?.toString() ?? "",
      brandId: item.brandId?.toString() ?? "",
      brandName: "",
      slug: item.slug ?? "",
      categoryId: item.categoryId?.toString() ?? "",
      indicator: item.indicator?.toString() ?? "",
      manufacturer: item.manufacturer ?? "",
      madeIn: item.madeIn ?? "",
      madeInId: item.madeIn ?? "",
      returnStatus: "",
      cancelableStatus: "",
      tillStatus: "",
      description: item.translations?.description ?? "",
      status: item.status?.toString() ?? "1",
      isApproved: "1",
      returnDays: "0",
      type: "",
      isUnlimitedStock: item.isUnlimitedStock?.toString() ?? "0",
      codAllowed: "1",
      totalAllowedQuantity: item.totalAllowedQuantity?.toString() ?? "",
      taxIncludedInPrice: item.taxIncludedInPrice?.toString() ?? "0",
      fssaiLicNo: "",
      categoryName: "",
      dType: "",
      sellerName: "",
      sellerId: item.sellerId?.toString() ?? "",
      images: imgs,
      isFavorite: item.isFavorite ?? false,
      variants:
          item.variants
              ?.map((e) => ProductDetailVariants.fromVariant(e))
              .toList() ??
          [],
      imageUrl: item.coverImage,
      translations:
          item.translations ??
          ProductTranslation(lang: "en", name: item.name, description: ""),
    );

    productData.requirePrescription = item.requirePrescription;
    productData.tagNames = "";
    productData.productRating = item.productRating ?? false;
    productData.customFieldValues = CustomFieldValues.empty;
    return productData;
  }

  Map<String, dynamic> toJson() {
    final itemData = <String, dynamic>{};
    itemData['id'] = id;
    itemData['name'] = name;
    itemData['tax_id'] = taxId;
    itemData['brand_id'] = brandId;
    itemData['brand_name'] = brandName;
    itemData['slug'] = slug;
    itemData['category_id'] = categoryId;
    itemData['indicator'] = indicator;
    itemData['manufacturer'] = manufacturer;
    itemData['made_in'] = madeIn;
    itemData['made_in_id'] = madeInId;
    itemData['return_status'] = returnStatus;
    itemData['cancelable_status'] = cancelableStatus;
    itemData['till_status'] = tillStatus;
    itemData['description'] = description;
    itemData['status'] = status;
    itemData['is_approved'] = isApproved;
    itemData['return_days'] = returnDays;
    itemData['type'] = type;
    itemData['is_unlimited_stock'] = isUnlimitedStock;
    itemData['cod_allowed'] = codAllowed;
    itemData['total_allowed_quantity'] = totalAllowedQuantity;
    itemData['tax_included_in_price'] = taxIncludedInPrice;
    itemData['fssai_lic_no'] = fssaiLicNo;
    itemData['category_name'] = categoryName;
    itemData['d_type'] = dType;
    itemData['seller_name'] = sellerName;
    itemData['seller_id'] = sellerId;
    itemData['seller_total_products'] = sellerProductCount;
    itemData['`images`'] = images;
    itemData['is_favorite'] = isFavorite;
    itemData['variants'] = variants.map((e) => e.toJson()).toList();
    itemData['image_url'] = imageUrl;
    itemData['tag_names'] = tagNames;
    itemData['product_rating'] = productRating;
    itemData['translations'] = translations.toJson();
    if (category != null) {
      itemData['category'] = category!.toJson();
    }
    if (seller != null) {
      itemData['seller'] = seller!.toJson();
    }
    if (brand != null) {
      itemData['brand'] = brand!.toJson();
    }
    if (country != null) {
      itemData['country'] = country!.toJson();
    }
    itemData['custom_field_values'] = customFieldValues.toJson();
    itemData['addon_groups'] = addonGroups
        .map((AddonGroup g) => g.toJson())
        .toList();
    return itemData;
  }
}

class ProductDetailVariants {
  ProductDetailVariants({
    required this.id,
    required this.type,
    required this.measurement,
    required this.price,
    required this.discountedPrice,
    required this.stock,
    required this.stockUnitName,
    required this.cartCount,
    required this.status,
    required this.images,
    required this.fewQuantityLeft,
    this.attributeValues,
  });

  late final String id;
  late final String type;
  late final String measurement;
  late final String price;
  late final String discountedPrice;
  late final String stock;
  late final String stockUnitName;
  late final String cartCount;
  late final String status;
  late final List<String> images;
  late final bool fewQuantityLeft;
  List<AttributeValue>? attributeValues;

  factory ProductDetailVariants.fromVariant(Variants v) {
    return ProductDetailVariants(
      id: v.id?.toString() ?? "",
      type: v.type?.toString() ?? "",
      measurement: v.measurement?.toString() ?? "",
      price: v.price?.toString() ?? "0",
      discountedPrice: v.discountedPrice?.toString() ?? "0",
      stock: v.stock?.toString() ?? "0",
      stockUnitName: v.stockUnitName?.toString() ?? "",
      cartCount: v.cartCount?.toString() ?? "0",
      status: v.status?.toString() ?? "1",
      images: v.images,
      fewQuantityLeft: v.fewQuantityLeft ?? false,
      attributeValues: v.attributeValues,
    );
  }

  ProductDetailVariants.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    type = json['type'].toString();
    measurement = json['measurement'].toString();
    price = json['price'].toString();
    discountedPrice = json['discounted_price'].toString();
    stock = json['stock'].toString();
    stockUnitName = json['stock_unit_name'].toString();
    cartCount = json['cart_count'].toString();
    status = json['status'].toString();
    images = List.castFrom<dynamic, String>(json['images']);
    fewQuantityLeft = Constant.parseBool(json['few_quantity_left']);
    attributeValues = parseAttributeValues(json['attribute_values']);
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['id'] = id;
    data['type'] = type;
    data['measurement'] = measurement;
    data['price'] = price;
    data['discounted_price'] = discountedPrice;
    data['stock'] = stock;
    data['stock_unit_name'] = stockUnitName;
    data['cart_count'] = cartCount;
    data['status'] = status;
    data['images'] = images;
    data['few_quantity_left'] = fewQuantityLeft;
    if (attributeValues != null) {
      data['attribute_values'] = attributeValues!
          .map((e) => e.toJson())
          .toList();
    }
    return data;
  }
}

class ProductTranslation {
  String? lang;
  String? languageId;
  String? name;
  String? tags;
  String? manufacturer;
  String? description;
  String? metaTitle;
  String? metaKeywords;
  String? schemaMarkup;
  String? metaDescription;

  ProductTranslation({
    this.lang,
    this.languageId,
    this.name,
    this.tags,
    this.manufacturer,
    this.description,
    this.metaTitle,
    this.metaKeywords,
    this.schemaMarkup,
    this.metaDescription,
  });

  ProductTranslation.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    languageId = (json['language_id']?.toString() ?? 0).toString();
    name = json['name']?.toString();
    tags = json['tags']?.toString();
    manufacturer = json['manufacturer']?.toString();
    description = json['description']?.toString();
    metaTitle = json['meta_title']?.toString();
    metaKeywords = json['meta_keywords']?.toString();
    schemaMarkup = json['schema_markup']?.toString();
    metaDescription = json['meta_description']?.toString();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['lang'] = lang;
    data['language_id'] = languageId;
    data['name'] = name;
    data['tags'] = tags;
    data['manufacturer'] = manufacturer;
    data['description'] = description;
    data['meta_title'] = metaTitle;
    data['meta_keywords'] = metaKeywords;
    data['schema_markup'] = schemaMarkup;
    data['meta_description'] = metaDescription;
    return data;
  }
}

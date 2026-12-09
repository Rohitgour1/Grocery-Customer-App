import 'package:project/helper/utils/generalImports.dart';

class Shop {
  String? status;
  String? message;
  String? total;
  HomeScreenData? data;

  Shop({this.status, this.message, this.total, this.data});

  Shop.fromJson(Map<String, dynamic> json) {
    status = json['status'].toString();
    message = json['message'].toString();
    total = json['total'].toString();
    data = json['data'] != null
        ? new HomeScreenData.fromJson(json['data'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['status'] = this.status;
    data['message'] = this.message;
    data['total'] = this.total;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class HomeScreenData {
  List<Sliders>? sliders;
  List<OfferImages>? offers;
  List<Sections>? sections;
  String? isCategorySectionInHomepage;
  String? isBrandSectionInHomepage;
  String? isSellerSectionInHomepage;
  String? isCountrySectionInHomepage;
  List<CategoryItem>? categories;
  List<BrandItem>? brands;
  List<SellerItem>? sellers;
  List<CountryItem>? countries;

  HomeScreenData({
    this.sliders,
    this.offers,
    this.sections,
    this.isCategorySectionInHomepage,
    this.isBrandSectionInHomepage,
    this.isSellerSectionInHomepage,
    this.isCountrySectionInHomepage,
    this.categories,
    this.brands,
    this.sellers,
    this.countries,
  });

  HomeScreenData.fromJson(Map<String, dynamic> json) {
    if (json['sliders'] != null) {
      sliders = <Sliders>[];
      json['sliders'].forEach((v) {
        sliders!.add(new Sliders.fromJson(v));
      });
    }
    if (json['offers'] != null) {
      offers = <OfferImages>[];
      json['offers'].forEach((v) {
        offers!.add(new OfferImages.fromJson(v));
      });
    }
    if (json['sections'] != null) {
      sections = <Sections>[];
      json['sections'].forEach((v) {
        sections!.add(new Sections.fromJson(v));
      });
    }
    isCategorySectionInHomepage = json['is_category_section_in_homepage']
        .toString();
    isBrandSectionInHomepage = json['is_brand_section_in_homepage'].toString();
    isSellerSectionInHomepage = json['is_seller_section_in_homepage']
        .toString();
    isCountrySectionInHomepage = json['is_country_section_in_homepage']
        .toString();
    if (json['categories'] != null) {
      categories = <CategoryItem>[];
      json['categories'].forEach((v) {
        categories!.add(new CategoryItem.fromJson(v));
      });
    }
    if (json['brands'] != null) {
      brands = <BrandItem>[];
      json['brands'].forEach((v) {
        brands!.add(new BrandItem.fromJson(v));
      });
    }
    if (json['sellers'] != null) {
      sellers = <SellerItem>[];
      json['sellers'].forEach((v) {
        sellers!.add(new SellerItem.fromJson(v));
      });
    }
    if (json['countries'] != null) {
      countries = <CountryItem>[];
      json['countries'].forEach((v) {
        countries!.add(new CountryItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    if (this.sliders != null) {
      data['sliders'] = this.sliders!.map((v) => v.toJson()).toList();
    }
    if (this.offers != null) {
      data['offers'] = this.offers!.map((v) => v.toJson()).toList();
    }
    if (this.sections != null) {
      data['sections'] = this.sections!.map((v) => v.toJson()).toList();
    }
    data['is_category_section_in_homepage'] = this.isCategorySectionInHomepage;
    data['is_brand_section_in_homepage'] = this.isBrandSectionInHomepage;
    data['is_seller_section_in_homepage'] = this.isSellerSectionInHomepage;
    data['is_country_section_in_homepage'] = this.isCountrySectionInHomepage;
    if (this.categories != null) {
      data['categories'] = this.categories!.map((v) => v.toJson()).toList();
    }
    if (this.brands != null) {
      data['brands'] = this.brands!.map((v) => v.toJson()).toList();
    }
    if (this.sellers != null) {
      data['sellers'] = this.sellers!.map((v) => v.toJson()).toList();
    }
    if (this.countries != null) {
      data['countries'] = this.countries!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Sliders {
  String? id;
  String? type;
  String? typeId;
  String? sliderUrl;
  String? typeName;
  String? imageUrl;
  CategoryItem? category;

  Sliders({
    this.id,
    this.type,
    this.typeId,
    this.sliderUrl,
    this.typeName,
    this.imageUrl,
    this.category,
  });

  Sliders.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    type = json['type'].toString();
    typeId = json['type_id'].toString();
    sliderUrl = json['slider_url'].toString();
    typeName = json['type_name'].toString();
    imageUrl = json['image_url'].toString();
    category = json['category_data'] != null
        ? CategoryItem.fromJson(json['category_data'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['type'] = this.type;
    data['type_id'] = this.typeId;
    data['slider_url'] = this.sliderUrl;
    data['type_name'] = this.typeName;
    data['image_url'] = this.imageUrl;
    return data;
  }
}

class OfferImages {
  String? id;
  String? position;
  String? sectionPosition;
  String? type;
  String? typeId;
  String? offerUrl;
  String? imageUrl;
  String? typeName;
  String? sectionTitle;
  String? section;
  CategoryItem? category;
  Sections? sections;

  OfferImages({
    this.id,
    this.position,
    this.sectionPosition,
    this.type,
    this.typeId,
    this.offerUrl,
    this.imageUrl,
    this.typeName,
    this.sectionTitle,
    this.section,
    this.category,
    this.sections,
  });

  OfferImages.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    position = json['position'].toString();
    sectionPosition = json['section_position'].toString();
    type = json['type'].toString();
    typeId = json['type_id'].toString();
    offerUrl = json['offer_url'].toString();
    imageUrl = json['image_url'].toString();
    typeName = json['type_name'].toString();
    sectionTitle = json['section_title'] ?? "";
    if (json['section'] != null && json['section'] is Map<String, dynamic>) {
      sections = Sections.fromJson(json['section']);
      section = sections?.id;
    } else {
      section = json['section']?.toString();
    }
    category = json['category'] != null
        ? CategoryItem.fromJson(json['category'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['position'] = this.position;
    data['section_position'] = this.sectionPosition;
    data['type'] = this.type;
    data['type_id'] = this.typeId;
    data['offer_url'] = this.offerUrl;
    data['image_url'] = this.imageUrl;
    data['type_name'] = this.typeName;
    data['section_title'] = this.sectionTitle;
    data['section'] = this.section;
    if (this.sections != null) {
      data['sections'] = this.sections!.toJson();
    }
    return data;
  }
}

class CategoryItem {
  String? id;
  String? name;
  String? imageUrl;
  bool? hasChild;
  bool? hasActiveChild;
  String? backgroundColorForLightTheme;
  String? backgroundColorForDarkTheme;
  CategoryTranslations? translations;

  CategoryItem({
    this.id,
    this.name,
    this.imageUrl,
    this.hasChild,
    this.backgroundColorForLightTheme,
    this.backgroundColorForDarkTheme,
    this.translations,
  });

  CategoryItem.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    name = json['name'].toString();
    imageUrl = json['image_url'].toString();
    hasChild = json['has_child'] ?? false;
    backgroundColorForLightTheme = json['background_color_for_light_theme']
        ?.toString();
    backgroundColorForDarkTheme = json['background_color_for_dark_theme']
        ?.toString();
    translations = json['translations'] != null
        ? new CategoryTranslations.fromJson(json['translations'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['image_url'] = this.imageUrl;
    data['has_child'] = this.hasChild;
    data['background_color_for_light_theme'] =
        this.backgroundColorForLightTheme;
    data['background_color_for_dark_theme'] = this.backgroundColorForDarkTheme;
    if (this.translations != null) {
      data['translations'] = this.translations!.toJson();
    }
    return data;
  }
}

class CategoryTranslations {
  String? lang;
  String? name;
  String? subtitle;
  String? metaTitle;
  String? metaKeywords;
  String? schemaMarkup;
  String? metaDescription;

  CategoryTranslations({
    this.lang,
    this.name,
    this.subtitle,
    this.metaTitle,
    this.metaKeywords,
    this.schemaMarkup,
    this.metaDescription,
  });

  CategoryTranslations.fromJson(Map<String, dynamic> json) {
    lang = json['lang'];
    name = json['name'];
    subtitle = json['subtitle'];
    metaTitle = json['meta_title'];
    metaKeywords = json['meta_keywords'];
    schemaMarkup = json['schema_markup'];
    metaDescription = json['meta_description'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['name'] = this.name;
    data['subtitle'] = this.subtitle;
    data['meta_title'] = this.metaTitle;
    data['meta_keywords'] = this.metaKeywords;
    data['schema_markup'] = this.schemaMarkup;
    data['meta_description'] = this.metaDescription;
    return data;
  }
}

class Sections {
  String? id;
  String? title;
  String? shortDescription;
  String? productType;
  String? position;
  String? styleApp;
  String? styleWeb;
  String? backgroundColorForLightTheme;
  String? backgroundColorForDarkTheme;
  String? bannerApp;
  String? bannerWeb;
  List<ProductListItem>? products;
  SectionsTranslation? translations;

  Sections({
    this.id,
    this.title,
    this.shortDescription,
    this.productType,
    this.position,
    this.styleApp,
    this.styleWeb,
    this.backgroundColorForLightTheme,
    this.backgroundColorForDarkTheme,
    this.bannerApp,
    this.bannerWeb,
    this.products,
    this.translations,
  });

  Sections.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    title = json['title'].toString();
    shortDescription = json['short_description'].toString();
    productType = json['product_type'].toString();
    position = json['position'].toString();
    styleApp = json['style_app'].toString();
    styleWeb = json['style_web'].toString();
    backgroundColorForLightTheme = json['background_color_for_light_theme']
        .toString();
    backgroundColorForDarkTheme = json['background_color_for_dark_theme']
        .toString();
    bannerApp = json['banner_app'].toString();
    bannerWeb = json['banner_web'].toString();
    if (json['products'] != null) {
      products = <ProductListItem>[];
      json['products'].forEach((v) {
        products!.add(new ProductListItem.fromJson(v));
      });
    }
    if (json['translations'] != null) {
      translations = SectionsTranslation.fromJson(json['translations']);
    } else {
      translations = null;
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['title'] = this.title;
    data['short_description'] = this.shortDescription;
    data['product_type'] = this.productType;
    data['position'] = this.position;
    data['style_app'] = this.styleApp;
    data['style_web'] = this.styleWeb;
    data['background_color_for_light_theme'] =
        this.backgroundColorForLightTheme;
    data['background_color_for_dark_theme'] = this.backgroundColorForDarkTheme;
    data['banner_app'] = this.bannerApp;
    data['banner_web'] = this.bannerWeb;
    if (this.products != null) {
      data['products'] = this.products!.map((v) => v.toJson()).toList();
    }
    if (this.translations != null) {
      data['translations'] = this.translations!.toJson();
    }
    return data;
  }
}

class BrandItem {
  String? id;
  String? name;
  String? imageUrl;
  String? backgroundColorForLightTheme;
  String? backgroundColorForDarkTheme;
  BrandsTranslations? translations;

  BrandItem({
    this.id,
    this.name,
    this.imageUrl,
    this.backgroundColorForLightTheme,
    this.backgroundColorForDarkTheme,
    this.translations,
  });

  BrandItem.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    name = json['name'].toString();
    imageUrl = json['image_url'].toString();
    backgroundColorForLightTheme = json['background_color_for_light_theme']
        ?.toString();
    backgroundColorForDarkTheme = json['background_color_for_dark_theme']
        ?.toString();
    translations = json['translations'] != null
        ? BrandsTranslations.fromJson(json['translations'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['image_url'] = this.imageUrl;
    data['background_color_for_light_theme'] =
        this.backgroundColorForLightTheme;
    data['background_color_for_dark_theme'] = this.backgroundColorForDarkTheme;
    if (this.translations != null) {
      data['translations'] = this.translations!.toJson();
    }
    return data;
  }
}

class SellerItem {
  String? id;
  String? name;
  String? storeName;
  String? distance;
  String? maxDeliverableDistance;
  String? logoUrl;
  SellerTranslations? translations;

  SellerItem({
    this.id,
    this.name,
    this.storeName,
    this.distance,
    this.maxDeliverableDistance,
    this.logoUrl,
    this.translations,
  });

  SellerItem.fromJson(Map<String, dynamic> json) {
    // `?.toString()`, not `.toString()`: on a missing or null column the latter
    // yields the four-character String "null", which is non-null and non-empty,
    // so every `?? ""` guard downstream is dead code and the value renders as
    // the word "null". `sellers` sends the name only inside `translations`, and
    // `product_by_id` sends a trimmed seller, so absent keys are the norm here.
    id = json['id']?.toString();
    name = json['name']?.toString();
    storeName = json['store_name']?.toString();
    distance = json['distance']?.toString();
    maxDeliverableDistance = json['max_deliverable_distance']?.toString();
    logoUrl = json['logo_url']?.toString();
    translations = json['translations'] != null
        ? SellerTranslations.fromJson(json['translations'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['store_name'] = this.storeName;
    data['distance'] = this.distance;
    data['max_deliverable_distance'] = this.maxDeliverableDistance;
    data['logo_url'] = this.logoUrl;
    if (this.translations != null) {
      data['translations'] = this.translations!.toJson();
    }
    return data;
  }
}

class CountryItem {
  String? id;
  String? name;
  String? dialCode;
  String? code;
  String? logo;
  String? backgroundColorForLightTheme;
  String? backgroundColorForDarkTheme;
  CountryTranslation? translations;

  CountryItem({
    this.id,
    this.name,
    this.dialCode,
    this.code,
    this.logo,
    this.backgroundColorForLightTheme,
    this.backgroundColorForDarkTheme,
    this.translations,
  });

  CountryItem.fromJson(Map<String, dynamic> json) {
    id = json['id'].toString();
    name = json['name'].toString();
    dialCode = json['dial_code'].toString();
    code = json['code'].toString();
    logo = json['logo'].toString();
    backgroundColorForLightTheme = json['background_color_for_light_theme']
        ?.toString();
    backgroundColorForDarkTheme = json['background_color_for_dark_theme']
        ?.toString();
    translations = json['translations'] != null
        ? CountryTranslation.fromJson(json['translations'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['dial_code'] = this.dialCode;
    data['code'] = this.code;
    data['logo'] = this.logo;
    data['background_color_for_light_theme'] =
        this.backgroundColorForLightTheme;
    data['background_color_for_dark_theme'] = this.backgroundColorForDarkTheme;
    if (this.translations != null) {
      data['translations'] = this.translations!.toJson();
    }
    return data;
  }
}

class CountryTranslation {
  String? lang;
  String? name;

  CountryTranslation({this.lang, this.name});

  CountryTranslation.fromJson(Map<String, dynamic> json) {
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

class SectionsTranslation {
  String? lang;
  String? languageId;
  String? title;
  String? shortDescription;

  SectionsTranslation({
    this.lang,
    this.languageId,
    this.title,
    this.shortDescription,
  });

  SectionsTranslation.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    languageId = (json['language_id'] ?? 0).toString();
    title = json['title']?.toString();
    shortDescription = json['short_description']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['language_id'] = this.languageId;
    data['title'] = this.title;
    data['short_description'] = this.shortDescription;
    return data;
  }
}

class SellerTranslations {
  String? lang;
  String? name;
  String? storeName;
  String? storeDescription;

  SellerTranslations({
    this.lang,
    this.name,
    this.storeName,
    this.storeDescription,
  });

  SellerTranslations.fromJson(Map<String, dynamic> json) {
    lang = json['lang']?.toString();
    name = json['name']?.toString();
    storeName = json['store_name']?.toString();
    storeDescription = json['store_description']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['lang'] = this.lang;
    data['name'] = this.name;
    data['store_name'] = this.storeName;
    data['store_description'] = this.storeDescription;
    return data;
  }
}

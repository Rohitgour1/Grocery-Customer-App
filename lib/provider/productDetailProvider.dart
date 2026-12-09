import 'package:project/helper/utils/generalImports.dart';

enum ProductDetailState { initial, loading, loaded, error }

class ProductDetailProvider extends ChangeNotifier {
  ProductDetailState productDetailState = ProductDetailState.initial;
  String message = '';
  late ProductData productData;
  late ProductDetail productDetail;
  late int currentImage = 0;
  late List<String> images = [];
  bool isPreLoaded = false;
  bool expanded = false;

  void setInitialProductData(ProductListItem item, {bool notify = true}) {
    // Stand-ins (e.g. a notification tap) carry no variants; "loaded" would index [0].
    if (item.variants?.isEmpty ?? true) return;
    productData = ProductData.fromProductListItem(item);
    productDetail = ProductDetail(
      status: "1",
      message: "",
      total: "1",
      data: productData,
    );
    currentImage = 0;
    images = _imagesFor(0, productData);
    isPreLoaded = true;
    productDetailState = ProductDetailState.loaded;
    if (notify) {
      notifyListeners();
    }
  }

  Future getProductDetailProvider({
    required Map<String, dynamic> params,
    required BuildContext context,
    bool isSilent = false,
  }) async {
    if (!isSilent) {
      productDetailState = ProductDetailState.loading;
      notifyListeners();
    }

    try {
      Map<String, dynamic> data = await getProductDetailApi(
        context: context,
        params: params,
      );
      if (data[ApiAndParams.status].toString() == "1") {
        productDetail = ProductDetail.fromJson(data);

        productData = productDetail.data;

        setOtherImages(0, productDetail.data);

        isPreLoaded = false;
        productDetailState = ProductDetailState.loaded;

        notifyListeners();
      } else {
        if (!isPreLoaded) {
          message = Constant.somethingWentWrong;
          productDetailState = ProductDetailState.error;
          notifyListeners();
        }
      }
    } catch (e) {
      if (!isPreLoaded) {
        message = e.toString();
        productDetailState = ProductDetailState.error;
        notifyListeners();
        rethrow;
      }
    }
  }

  setCurrentImageIndex(int index) {
    currentImage = index;
    notifyListeners();
  }

  /// Rebuilds the gallery for the variant at [variantIndex], and rewinds to its
  /// first photo.
  ///
  /// Called with 0 when the detail loads — variant 0 is what
  /// [SelectedVariantItemProvider] starts on — and again on every variant
  /// change.
  setOtherImages(int variantIndex, ProductData product) {
    currentImage = 0;
    images = _imagesFor(variantIndex, product);
    notifyListeners();
  }

  /// Photos to show for [variantIndex], in order of preference.
  ///
  /// On a product with more than one variant the selected variant's own photos
  /// win: each variant is a different thing to look at — another colour, another
  /// pack — so showing the whole product's album next to one selected variant
  /// misrepresents what the buyer is choosing.
  ///
  /// Single-variant products keep the product-level cover and album in front,
  /// which is what they have always shown. There is only one thing to look at
  /// there, so scoping buys nothing and would drop a good product cover in
  /// favour of whatever single photo happens to hang off the variant.
  List<String> _imagesFor(int variantIndex, ProductData product) {
    if (product.variants.length > 1 &&
        variantIndex >= 0 &&
        variantIndex < product.variants.length) {
      final List<String> variantImages = product.variants[variantIndex].images
          .where((image) => image.trim().isNotEmpty)
          .toList();
      if (variantImages.isNotEmpty) return variantImages;
      // Falls through: a variant the admin left without photos still has to
      // show something rather than an empty gallery.
    }

    final List<String> productImages = [
      // Cover image, when the admin set one at product level.
      if (product.imageUrl.trim().isNotEmpty) product.imageUrl,
      ...product.images.where((image) => image.trim().isNotEmpty),
    ];
    if (productImages.isNotEmpty) return productImages;

    // Many products carry no product-level image at all and attach every photo
    // to their variants instead (`product_by_id` then returns `image_url: ""`
    // and `images: []`). Without this the gallery rendered a single blank
    // placeholder even though the product had images on the web.
    final List<String> anyVariantImages = [];
    for (final variant in product.variants) {
      for (final image in variant.images) {
        if (image.trim().isNotEmpty && !anyVariantImages.contains(image)) {
          anyVariantImages.add(image);
        }
      }
    }
    return anyVariantImages;
  }

  changeVisibility(bool visibility) {
    if (getVisibility() != visibility) {
      expanded = visibility;
      notifyListeners();
    }
  }

  getVisibility() {
    return expanded;
  }
}

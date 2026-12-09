import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/productDetail.dart';
import 'package:project/models/productListItem.dart';
import 'package:project/provider/productDetailProvider.dart';
import 'package:project/provider/currentOrderProvider.dart';

void main() {
  group('ProductData.fromProductListItem and Optimistic Rendering', () {
    test('converts ProductListItem to ProductData safely without throwing', () {
      final item = ProductListItem(
        id: "101",
        name: "Fresh Red Apple",
        slug: "fresh-red-apple",
        imageUrl: "https://example.com/apple.jpg",
        taxId: "1",
        brandId: "2",
        categoryId: "3",
        indicator: "1",
        manufacturer: "Apple Farm",
        madeIn: "USA",
        isUnlimitedStock: "1",
        totalAllowedQuantity: "10",
        taxIncludedInPrice: "0",
        sellerId: "55",
        isFavorite: true,
        variants: [
          Variants(
            id: "201",
            type: "packet",
            measurement: "1 kg",
            price: "100",
            discountedPrice: "80",
            stock: "50",
            stockUnitName: "kg",
            cartCount: "0",
            status: "1",
            fewQuantityLeft: false,
          )..images = ["https://example.com/apple_v1.jpg"],
        ],
        translations: ProductTranslation(
          lang: "en",
          name: "Fresh Red Apple",
          description: "<p>Crisp and sweet</p>",
        ),
      );

      final productData = ProductData.fromProductListItem(item);

      expect(productData.id, equals("101"));
      expect(productData.name, equals("Fresh Red Apple"));
      expect(productData.slug, equals("fresh-red-apple"));
      expect(productData.isFavorite, isTrue);
      expect(productData.variants.length, equals(1));
      expect(productData.variants.first.id, equals("201"));
      expect(productData.variants.first.price, equals("100"));
      expect(productData.variants.first.discountedPrice, equals("80"));
      expect(productData.images.contains("https://example.com/apple.jpg"), isTrue);
      expect(productData.images.contains("https://example.com/apple_v1.jpg"), isTrue);
      expect(productData.customFieldValues.isEmpty, isTrue);
      // The list API carries no add-ons, and the detail screen paints this
      // placeholder in its loaded branch — reading the field there threw a
      // LateInitializationError until it was defaulted.
      expect(productData.addonGroups, isEmpty);
      expect(productData.hasAddons, isFalse);
    });

    test('ProductDetailProvider.setInitialProductData initializes state to loaded instantly', () {
      final provider = ProductDetailProvider();
      expect(provider.productDetailState, equals(ProductDetailState.initial));

      final item = ProductListItem(
        id: "102",
        name: "Organic Milk",
        slug: "organic-milk",
        imageUrl: "https://example.com/milk.jpg",
        variants: [
          Variants(
            id: "202",
            type: "packet",
            measurement: "1 L",
            price: "60",
            discountedPrice: "55",
            stock: "20",
            status: "1",
          ),
        ],
      );

      provider.setInitialProductData(item);

      expect(provider.productDetailState, equals(ProductDetailState.loaded));
      expect(provider.isPreLoaded, isTrue);
      expect(provider.productData.id, equals("102"));
      expect(provider.productData.name, equals("Organic Milk"));
      expect(provider.productDetail.data.id, equals("102"));
      expect(provider.images.isNotEmpty, isTrue);
    });

    test('CurrentOrderProvider.setInitialOrder initializes state to loaded instantly', () {
      final provider = CurrentOrderProvider();
      expect(provider.currentOrderState, equals(CurrentOrderState.initial));

      provider.setInitialOrder();

      expect(provider.currentOrderState, equals(CurrentOrderState.loaded));
    });
  });
}

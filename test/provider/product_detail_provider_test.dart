import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

void main() {
  test('setInitialProductData ignores a stand-in item without variants', () {
    // Shape of the product_request notification tap: id and name only.
    final ProductDetailProvider provider = ProductDetailProvider();

    provider.setInitialProductData(
      ProductListItem(id: '309', name: 'eMarket'),
      notify: false,
    );

    expect(provider.isPreLoaded, isFalse);
    expect(provider.productDetailState, ProductDetailState.initial);
  });
}

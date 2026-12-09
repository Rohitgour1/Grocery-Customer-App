import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/cart.dart';

CartItem _fakeCartItem({required bool isDeliverable, required bool isUnlimitedStock}) {
  return CartItem.fromJson({
    'product_id': '1',
    'seller_id': '1',
    'product_variant_id': '1',
    'qty': '2',
    'is_deliverable': isDeliverable ? 1 : 0,
    'is_unlimited_stock': isUnlimitedStock ? 1 : 0,
    'measurement': '1 kg',
    'discounted_price': '100',
    'price': '120',
    'stock': '10',
    'total_allowed_quantity': '5',
    'name': 'Test product',
    'unit_code': 'kg',
    'status': '1',
    'image_url': '',
    'require_prescription': 0,
  });
}

void main() {
  group('CartItem.toJson', () {
    test('is_deliverable keeps its own value instead of the unlimited-stock flag', () {
      final item = _fakeCartItem(isDeliverable: true, isUnlimitedStock: false);

      final json = item.toJson();

      // cart.dart:133-134 sets data['is_deliverable'] twice — the second
      // assignment reuses the same key with isUnlimitedStock, so the value
      // that reaches the server is whichever one was written last.
      expect(
        json['is_deliverable'],
        item.isDeliverable,
        reason: 'is_deliverable was overwritten by isUnlimitedStock before the request was sent',
      );
    });

    test('is_unlimited_stock is present in the outgoing payload', () {
      final item = _fakeCartItem(isDeliverable: true, isUnlimitedStock: false);

      final json = item.toJson();

      expect(
        json.containsKey('is_unlimited_stock'),
        isTrue,
        reason: 'is_unlimited_stock is parsed from the response but never written back out',
      );
    });
  });
}

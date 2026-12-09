import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/cart.dart';
import 'package:project/provider/cartProvider.dart';

Map<String, dynamic> _row({
  required String cartId,
  required String qty,
  String variantId = '10',
  List<String> addonIds = const <String>[],
}) {
  return {
    'cart_id': cartId,
    'product_id': '1',
    'seller_id': '1',
    'product_variant_id': variantId,
    'qty': qty,
    'is_deliverable': 1,
    'is_unlimited_stock': 0,
    'measurement': '1 kg',
    'discounted_price': '100',
    'price': '120',
    'stock': '10',
    'total_allowed_quantity': '5',
    'name': 'Pizza',
    'unit_code': 'kg',
    'status': '1',
    'image_url': '',
    'require_prescription': 0,
    'addon_price': 0,
    'selected_addons': addonIds
        .map((String id) => {'id': id, 'name': 'addon $id', 'price': 10})
        .toList(),
  };
}

CartProvider _providerWith(List<Map<String, dynamic>> rows) {
  final CartProvider provider = CartProvider();
  provider.cartData = Cart.fromJson({
    'status': '1',
    'message': 'ok',
    'total': '0',
    'data': {'sub_total': '0', 'cart': rows},
  });
  provider.hasCartData = true;
  return provider;
}

void main() {
  group('CartProvider.lineFor', () {
    test('matches the row carrying exactly these picks', () {
      final CartProvider provider = _providerWith([
        _row(cartId: 'a', qty: '2', addonIds: ['5', '6']),
        _row(cartId: 'b', qty: '3', addonIds: ['7']),
      ]);

      final CartItem? line = provider.lineFor(
        productId: '1',
        productVariantId: '10',
        addonIds: ['7'],
      );

      expect(line?.cartId, 'b');
      expect(line?.qty, '3');
    });

    // Both sides are out of sorted order, and in opposite directions, so a
    // match here can only come from sorting both — not from the two lists
    // happening to line up.
    test('ignores the order the picks arrive in', () {
      final CartProvider provider = _providerWith([
        _row(cartId: 'a', qty: '2', addonIds: ['9', '3', '5']),
      ]);

      expect(
        provider
            .lineFor(
              productId: '1',
              productVariantId: '10',
              addonIds: ['5', '9', '3'],
            )
            ?.cartId,
        'a',
      );
    });

    test('an unloaded cart answers null instead of throwing', () {
      expect(
        CartProvider().lineFor(productId: '1', productVariantId: '10'),
        isNull,
      );
    });

    test('a different set of picks is a different row, not a near match', () {
      final CartProvider provider = _providerWith([
        _row(cartId: 'a', qty: '2', addonIds: ['5', '6']),
      ]);

      expect(
        provider.lineFor(
          productId: '1',
          productVariantId: '10',
          addonIds: ['5'],
        ),
        isNull,
      );
    });

    test('no picks matches the plain row, not an add-on one', () {
      final CartProvider provider = _providerWith([
        _row(cartId: 'a', qty: '2', addonIds: ['5']),
        _row(cartId: 'plain', qty: '1'),
      ]);

      expect(
        provider.lineFor(productId: '1', productVariantId: '10')?.cartId,
        'plain',
      );
    });

    test('does not cross variants', () {
      final CartProvider provider = _providerWith([
        _row(cartId: 'a', qty: '2', variantId: '10', addonIds: ['5']),
      ]);

      expect(
        provider.lineFor(
          productId: '1',
          productVariantId: '11',
          addonIds: ['5'],
        ),
        isNull,
      );
    });
  });

  group('CartProvider.setLineQuantity', () {
    test('writes the named row and leaves its siblings alone', () {
      final CartProvider provider = _providerWith([
        _row(cartId: 'a', qty: '2', addonIds: ['5']),
        _row(cartId: 'b', qty: '3', addonIds: ['7']),
      ]);

      provider.setLineQuantity(cartId: 'a', qty: 4);

      expect(provider.qtyOfLine('a'), '4');
      expect(provider.qtyOfLine('b'), '3');
    });

    test('zero drops the row', () {
      final CartProvider provider = _providerWith([
        _row(cartId: 'a', qty: '2'),
        _row(cartId: 'b', qty: '3'),
      ]);

      provider.setLineQuantity(cartId: 'a', qty: 0);

      expect(provider.cartData.data.cart.length, 1);
      expect(provider.qtyOfLine('a'), '');
    });

    test('an empty cart id is a no-op, not a write to the first row', () {
      final CartProvider provider = _providerWith([_row(cartId: '', qty: '2')]);

      provider.setLineQuantity(cartId: '', qty: 9);

      expect(provider.cartData.data.cart.first.qty, '2');
    });

    test('qtyOfLine tells absent from zero', () {
      final CartProvider provider = _providerWith([_row(cartId: 'a', qty: '2')]);

      expect(provider.qtyOfLine('a'), '2');
      expect(provider.qtyOfLine('missing'), '');
    });
  });
}

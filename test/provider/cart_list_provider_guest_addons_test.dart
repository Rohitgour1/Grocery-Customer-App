import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/sessionManager.dart';
import 'package:project/helper/utils/constant.dart';
import 'package:project/models/addon.dart';
import 'package:project/models/cartList.dart';
import 'package:project/provider/cartListProvider.dart';
import 'package:project/provider/cartProvider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const AddonOption _cheese = AddonOption(id: '7', name: 'Cheese', price: 30);
const AddonOption _olives = AddonOption(
  id: '9',
  name: 'Olives',
  price: 20,
  discountedPrice: 15,
);

CartList _line(String qty, [List<AddonOption> addons = const []]) => CartList(
  productId: '1',
  productVariantId: '11',
  sellerId: '5',
  qty: qty,
  selectedAddons: addons,
);

/// Guests keep add-ons on the device: one variant can sit on several lines,
/// each told apart by its picks.
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
  });

  test('a saved line keeps its add-ons; an older save reads as plain', () {
    final CartList back = CartList.JsonToCartItems(
      CartList.CartItemsToJson([
        _line('2', [_cheese]),
      ]),
    ).single;
    expect(back.selectedAddons.single.name, 'Cheese');
    expect(back.selectedAddons.single.price, 30);

    final CartList old = CartList.fromJson({
      'product_id': '1',
      'product_variant_id': '11',
      'seller_id': '5',
      'qty': '1',
    });
    expect(old.selectedAddons, isEmpty);
  });

  test('the guest key ignores pick order', () {
    expect(
      _line('1', [_cheese, _olives]).guestKey,
      _line('1', [_olives, _cheese]).guestKey,
    );
    expect(_line('1').guestKey, isNot(_line('1', [_cheese]).guestKey));
  });

  test('a quantity change touches only the line with those add-ons', () async {
    final CartListProvider cart = CartListProvider()
      ..cartList = [
        _line('1'),
        _line('2', [_cheese]),
      ];

    await cart.addRemoveCartItemFromLocalList(
      productId: '1',
      productVariantId: '11',
      qty: '3',
      sellerId: '5',
      selectedAddons: [_cheese],
    );
    expect(cart.cartList.map((CartList l) => l.qty), ['1', '3']);

    await cart.addRemoveCartItemFromLocalList(
      productId: '1',
      productVariantId: '11',
      qty: '0',
      sellerId: '5',
      selectedAddons: const [],
    );
    expect(cart.cartList.single.selectedAddons.single.id, '7');
    expect(cart.getItemCartItemQuantity('1', '11'), '3');
  });

  test('a product card step moves only the plain line', () {
    final CartListProvider cart = CartListProvider()
      ..cartList = [
        _line('1'),
        _line('2', [_cheese]),
      ];

    // Total 3 stepped to 4: the plain line goes 1 -> 2.
    expect(cart.guestPlainTarget('11', 4), 2);
    // Stepping below the customised lines never eats into them.
    expect(cart.guestPlainTarget('11', 1), 0);
  });

  test('guest_cart gets each variant once, quantities summed', () {
    final List<CartList> sent = CartList.perVariant([
      _line('1'),
      _line('2', [_cheese]),
    ]);
    expect(sent.single.qty, '3');
  });

  test('guest rows split back into lines with add-ons priced in', () {
    final Map<String, dynamic> data = {
      'sub_total': '300',
      'cart': [
        {
          'product_id': '1',
          'product_variant_id': '11',
          'qty': '3',
          'price': '100',
        },
      ],
    };
    final CartList withAddons = _line('2', [_cheese, _olives]);

    CartProvider.splitGuestRows(data, [_line('1'), withAddons]);

    final List<dynamic> rows = data['cart'] as List<dynamic>;
    expect(rows, hasLength(2));
    expect(rows[0]['cart_id'], _line('1').guestKey);
    expect(rows[1]['qty'], '2');
    expect(rows[1]['cart_id'], withAddons.guestKey);
    // Cheese 30 + olives at their discounted 15.
    expect(rows[1]['addon_price'], 45);
    expect(double.parse(data['sub_total'] as String), 390);
  });

  test('a cart without add-ons keeps the server subtotal untouched', () {
    final Map<String, dynamic> data = {
      'sub_total': '300.00',
      'cart': [
        {'product_variant_id': '11', 'qty': '3'},
      ],
    };
    CartProvider.splitGuestRows(data, [_line('3')]);
    expect(data['sub_total'], '300.00');
  });
}

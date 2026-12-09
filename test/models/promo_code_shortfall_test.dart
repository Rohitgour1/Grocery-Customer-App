import 'package:flutter_test/flutter_test.dart';
import 'package:project/models/promoCode.dart';

/// Guards the rule behind the "You need X more" line on an offer.
///
/// `is_applicable` is the server's verdict and covers more than the order total
/// — expiry, usage caps, per-user limits. So the shortfall must be derived only
/// from `min_order_amount`, and must stay silent whenever it cannot prove a gap.
/// Inventing a number for an expired coupon would tell the shopper to spend more
/// on something that still would not apply.
PromoCodeData _offer({String? minOrderAmount}) {
  return PromoCodeData.fromJson(<String, dynamic>{
    'promo_code_id': 1,
    'is_applicable': 0,
    'message': 'msg',
    'promo_code': 'SAVE10',
    'image_url': '',
    'promo_code_message': 'Flat 10% off',
    'total': '0',
    'discount': '0',
    'discounted_amount': '0',
    'min_order_amount': minOrderAmount,
  });
}

void main() {
  group('PromoCodeData.shortfallFrom', () {
    test('reports the gap when the cart is under the minimum', () {
      expect(_offer(minOrderAmount: '200').shortfallFrom(150), 50);
    });

    test('is null once the cart reaches the minimum exactly', () {
      expect(_offer(minOrderAmount: '200').shortfallFrom(200), isNull);
    });

    test('is null when the cart is over the minimum', () {
      expect(_offer(minOrderAmount: '200').shortfallFrom(260), isNull);
    });

    test('is null when the API omits min_order_amount', () {
      expect(_offer().shortfallFrom(10), isNull);
    });

    test('is null for the string "null" the API sends for unset columns', () {
      expect(_offer(minOrderAmount: 'null').shortfallFrom(10), isNull);
    });

    test('is null for a zero minimum rather than reporting the subtotal', () {
      expect(_offer(minOrderAmount: '0').shortfallFrom(0), isNull);
    });

    test('is null for an unparseable minimum', () {
      expect(_offer(minOrderAmount: 'free').shortfallFrom(10), isNull);
    });
  });
}

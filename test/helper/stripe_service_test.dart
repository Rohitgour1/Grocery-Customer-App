import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/stripeService.dart';

void main() {
  group('StripeService.intentFrom', () {
    test('reads id and client_secret from initiate_transaction data', () {
      final intent = StripeService.intentFrom({
        'status': 1,
        'message': 'Success',
        'total': 1,
        'data': {
          'id': 'pi_test_123',
          'object': 'payment_intent',
          'amount': 27600,
          'currency': 'inr',
          'client_secret': 'pi_test_123_secret_abc',
          'status': 'requires_payment_method',
        },
      });

      expect(intent?.id, 'pi_test_123');
      expect(intent?.clientSecret, 'pi_test_123_secret_abc');
    });

    test('null when the backend refuses the transaction', () {
      expect(
        StripeService.intentFrom({
          'status': 0,
          'message': 'Order not found',
          'data': [],
        }),
        isNull,
      );
    });

    test('null when client_secret is missing', () {
      expect(
        StripeService.intentFrom({
          'status': 1,
          'data': {'id': 'pi_test_123'},
        }),
        isNull,
      );
    });

    test('null when data is not a map', () {
      expect(
        StripeService.intentFrom({'status': '1', 'data': 'pi_test_123'}),
        isNull,
      );
    });
  });
}

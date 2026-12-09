import 'package:project/features/payment/handlers/base_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Stripe, via the native payment sheet.
///
/// Unlike the redirect gateways this one never calls the initiate endpoint —
/// [StripeService] talks to Stripe's API directly, creating a payment intent
/// and presenting the sheet. So there is nothing here to initiate; the whole
/// leg is one call.
///
/// Recording is deliberately not left to [StripeService]: it only still records
/// wallet top-ups from inside itself. Passing `recordTransaction: false` says so
/// explicitly and returns the intent id instead, so the ordinary place-order
/// path records it like every other gateway.
class StripeHandler extends BasePaymentHandler {
  const StripeHandler();

  @override
  String get id => "Stripe";

  @override
  Future<PaymentResult> processPayment({
    required BuildContext context,
    required PaymentData paymentData,
  }) async {
    try {
      final StripeTransactionResponse response =
          await StripeService.payWithPaymentSheet(
            context: context,
            initiateParams: <String, String>{
              ApiAndParams.paymentMethod: paymentData.paymentMethod,
              ApiAndParams.orderId: paymentData.orderId,
              ApiAndParams.type: ApiAndParams.orderType,
            },
            from: "order",
            recordTransaction: false,
          );

      if (response.success == true) {
        return PaymentResult.success(transactionId: response.transactionId);
      }

      return const PaymentResult.cancelled();
    } catch (e) {
      return PaymentResult.failed(message: e.toString());
    }
  }
}

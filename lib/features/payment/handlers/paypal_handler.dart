import 'package:project/features/payment/handlers/redirect_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

class PaypalHandler extends RedirectPaymentHandler {
  const PaypalHandler();

  @override
  String get id => "Paypal";

  @override
  String get paymentRoute => paypalPaymentScreen;

  @override
  String get redirectUrlKey => "paypal_redirect_url";

  @override
  PaymentResult mapStatus({
    required BuildContext context,
    required String? status,
    required Map<String, dynamic> data,
  }) {
    return switch (status) {
      "success" => const PaymentResult.success(),
      "pending" => PaymentResult.pending(
        message: getTranslatedValue(context, orderPaypalPendingLabel),
      ),
      // "fail", not "failed" — PayPal's screen is the odd one out, and the
      // original reported it with the generic cancelled-by-user message rather
      // than a PayPal-specific error.
      "fail" => PaymentResult.failed(
        message: getTranslatedValue(context, paymentCancelledByUserLabel),
      ),
      _ => const PaymentResult.unresolved(),
    };
  }
}

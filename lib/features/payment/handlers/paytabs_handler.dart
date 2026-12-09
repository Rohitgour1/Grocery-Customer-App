import 'package:project/features/payment/handlers/redirect_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

class PaytabsHandler extends RedirectPaymentHandler {
  const PaytabsHandler();

  @override
  String get id => "Paytabs";

  @override
  String get paymentRoute => paytabsPaymentScreen;

  @override
  String get redirectUrlKey => "redirectUrl";

  @override
  PaymentResult mapStatus({
    required BuildContext context,
    required String? status,
    required Map<String, dynamic> data,
  }) {
    return switch (status) {
      "success" => const PaymentResult.success(),
      // Shows Midtrans's message, because the original reached for
      // orderMidtransPendingLabel here and there is no PayTabs equivalent to
      // reach for instead. Carried over rather than quietly repointed: the
      // string is admin-editable, so fixing it in code would be overwritten.
      "pending" => PaymentResult.pending(
        message: getTranslatedValue(context, orderMidtransPendingLabel),
      ),
      "cancelled" => PaymentResult.cancelled(
        message: getTranslatedValue(context, paymentCancelledByUserLabel),
      ),
      _ => const PaymentResult.unresolved(),
    };
  }
}

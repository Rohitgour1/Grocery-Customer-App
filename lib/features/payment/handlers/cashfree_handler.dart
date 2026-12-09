import 'package:project/features/payment/handlers/redirect_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

class CashfreeHandler extends RedirectPaymentHandler {
  const CashfreeHandler();

  @override
  String get id => "Cashfree";

  @override
  String get paymentRoute => cashfreePaymentScreen;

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
      "pending" => PaymentResult.pending(
        message: getTranslatedValue(context, orderCashfreePendingLabel),
      ),
      "failed" => PaymentResult.failed(
        message: getTranslatedValue(context, orderCashfreeErrorLabel),
      ),
      "user_dropped" => PaymentResult.cancelled(
        message: getTranslatedValue(context, orderCashfreeCancelledLabel),
      ),
      _ => const PaymentResult.unresolved(),
    };
  }
}

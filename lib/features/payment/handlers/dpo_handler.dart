import 'package:project/features/payment/handlers/redirect_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

class DpoHandler extends RedirectPaymentHandler {
  const DpoHandler();

  @override
  String get id => "DPO";

  @override
  String get paymentRoute => dpoPaymentScreen;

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
        message: getTranslatedValue(context, orderDpoPendingLabel),
      ),
      "failed" => PaymentResult.failed(
        message: getTranslatedValue(context, orderDpoErrorLabel),
      ),
      "user_dropped" => PaymentResult.cancelled(
        message: getTranslatedValue(context, orderDpoCancelledLabel),
      ),
      _ => const PaymentResult.unresolved(),
    };
  }
}

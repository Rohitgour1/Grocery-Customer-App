import 'package:project/features/payment/handlers/redirect_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

class MidtransHandler extends RedirectPaymentHandler {
  const MidtransHandler();

  @override
  String get id => "Midtrans";

  @override
  String get paymentRoute => midtransPaymentScreen;

  /// Midtrans is the one gateway that does not call it `redirectUrl`.
  @override
  String get redirectUrlKey => "snapUrl";

  @override
  PaymentResult mapStatus({
    required BuildContext context,
    required String? status,
    required Map<String, dynamic> data,
  }) {
    // Midtrans pops HTTP-ish codes rather than words, and 202 counts as a
    // failure here — the original treated everything outside 200/201 as the
    // user walking away.
    return switch (status) {
      "200" => const PaymentResult.success(),
      "201" => PaymentResult.pending(
        message: getTranslatedValue(context, orderMidtransPendingLabel),
      ),
      _ => PaymentResult.cancelled(
        message: getTranslatedValue(context, paymentCancelledByUserLabel),
      ),
    };
  }
}

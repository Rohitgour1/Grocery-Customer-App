import 'package:project/features/payment/handlers/base_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

/// PhonePe does not trust the status its own webview pops.
///
/// On SUCCESS *and* on FAILED it re-asks the server what really happened, and
/// the answer to that second call is what decides the outcome. That is why this
/// one does not extend [RedirectPaymentHandler] — the shared algorithm ends at
/// the popped status, and PhonePe's does not.
///
/// The verify branch is faithfully odd, and the oddness is worth stating
/// exactly, because it inverts what the names suggest. There, PAYMENT_ERROR,
/// PAYMENT_DECLINED and PAYMENT_CANCELLED each keep the order *and route the
/// user to order-placed*, showing the error only as a snackbar over it — so
/// they map to success, not failure. FAILED is the one that keeps the order and
/// leaves the user on checkout.
///
/// The same three strings mean the opposite when they arrive from the webview
/// rather than from verify: there they delete the awaiting order. Preserved as
/// found on both sides.
class PhonePeHandler extends BasePaymentHandler {
  const PhonePeHandler();

  @override
  String get id => "Phonepe";

  @override
  Future<PaymentResult> processPayment({
    required BuildContext context,
    required PaymentData paymentData,
  }) async {
    try {
      final Map<String, String> params = <String, String>{
        ApiAndParams.paymentMethod: paymentData.paymentMethod,
        ApiAndParams.orderId: paymentData.orderId,
        ApiAndParams.type: ApiAndParams.orderType,
      };

      final Map<String, dynamic> response = await getInitiatedTransactionApi(
        context: context,
        params: params,
      );

      if (response[ApiAndParams.status].toString() != "1") {
        return PaymentResult.failed(
          message: response[ApiAndParams.message]?.toString() ?? "",
        );
      }

      final Map<String, dynamic> data = Map<String, dynamic>.from(
        response[ApiAndParams.data] as Map,
      );
      final String url = data["redirectUrl"]?.toString() ?? "";
      if (url.isEmpty) {
        return PaymentResult.failed(
          message: response[ApiAndParams.message]?.toString() ?? "",
        );
      }

      if (!context.mounted) return const PaymentResult.unresolved();

      final Object? popped = await Navigator.pushNamed(
        context,
        phonePePaymentScreen,
        arguments: url,
      );
      if (!context.mounted) return const PaymentResult.unresolved();

      final String? status = popped is String ? popped : null;
      switch (status) {
        case "SUCCESS":
        case "FAILED":
          // Both go back to the server. FAILED does too, because PhonePe
          // reports a failure to the app that the server sometimes settles.
          return await _verify(
            context: context,
            transactionId: data["merchantOrderId"]?.toString() ?? "",
            token: data["token"]?.toString() ?? "",
          );
        case "PENDING":
          return PaymentResult.pending(
            message: getTranslatedValue(context, orderPhonePePendingLabel),
          );
        case "PAYMENT_ERROR":
          return PaymentResult.failed(
            message: getTranslatedValue(context, orderPhonePeErrorLabel),
          );
        case "PAYMENT_DECLINED":
          return PaymentResult.failed(
            message: getTranslatedValue(context, orderPhonePeDeclinedLabel),
          );
        case "PAYMENT_CANCELLED":
          return PaymentResult.cancelled(
            message: getTranslatedValue(context, orderPhonePeCancelledLabel),
          );
        default:
          // Unknown string, or a back press that popped nothing. The original
          // fell through every branch here, keeping the order — so this must
          // not delete it.
          return const PaymentResult.unresolved();
      }
    } catch (e) {
      return PaymentResult.failed(message: e.toString());
    }
  }

  /// Second leg: ask the server what the transaction actually did.
  Future<PaymentResult> _verify({
    required BuildContext context,
    required String transactionId,
    required String token,
  }) async {
    try {
      final Map<String, dynamic> response = await getOrderStatusPhonepeApi(
        context: context,
        params: <String, String>{
          ApiAndParams.transactionId: transactionId,
          ApiAndParams.token: token,
        },
      );

      if (!context.mounted) return const PaymentResult.unresolved();

      if (response[ApiAndParams.status].toString() != "1") {
        // Order deliberately kept: the original only stopped the spinner here,
        // without routing anywhere.
        return PaymentResult.unresolved(
          message: response[ApiAndParams.message]?.toString() ?? "",
        );
      }

      final String verified = response[ApiAndParams.data][ApiAndParams.status]
          .toString();
      return switch (verified) {
        "SUCCESS" || "COMPLETED" => const PaymentResult.success(),
        // Keeps the order and stays put — the one verify outcome that does not
        // send the user to the order-placed screen.
        "FAILED" => PaymentResult.unresolved(
          message: getTranslatedValue(context, orderPhonePeErrorLabel),
        ),
        "PAYMENT_ERROR" => PaymentResult.success(
          message: getTranslatedValue(context, orderPhonePeErrorLabel),
        ),
        "PAYMENT_DECLINED" => PaymentResult.success(
          message: getTranslatedValue(context, orderPhonePeDeclinedLabel),
        ),
        "PAYMENT_CANCELLED" => PaymentResult.success(
          message: getTranslatedValue(context, orderPhonePeCancelledLabel),
        ),
        _ => const PaymentResult.success(),
      };
    } catch (e) {
      // Treated as placed, as the original did — the money may well have moved,
      // so cancelling the order on a failed status check would be worse.
      return PaymentResult.success(message: e.toString());
    }
  }
}

import 'package:project/features/payment/handlers/base_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Gateways that hand off to a webview screen and come back with a status
/// string.
///
/// Six of this app's nine gateways are the same algorithm — initiate, read a
/// url out of the response, push a screen, branch on what that screen popped.
/// In the old provider each one was written out longhand, about eighty lines
/// apiece, which is why a copy-paste slip left PayTabs showing Midtrans's
/// pending message.
///
/// Subclasses supply the parts that genuinely differ: the route, the key the
/// url hides under, and the mapping from popped status to outcome. Those
/// mappings are written out per gateway rather than shared, because they are
/// the part worth reading side by side against the original.
abstract class RedirectPaymentHandler extends BasePaymentHandler {
  const RedirectPaymentHandler();

  /// Named route of the webview screen for this gateway.
  String get paymentRoute;

  /// Key in the initiate response's `data` block holding the url to open.
  /// Most use `redirectUrl`; Midtrans uses `snapUrl`, PayPal
  /// `paypal_redirect_url`.
  String get redirectUrlKey;

  /// Turns whatever [paymentRoute] popped into an outcome.
  ///
  /// [status] is `null` when the user dismissed the screen without it popping a
  /// value — a swipe back, or an Android back press. The old code only tested
  /// `is String`, so those fell through every branch: the order was kept and
  /// the button was left spinning.
  ///
  /// Subclasses map that case to unresolved rather than cancelled, which keeps
  /// the order exactly as the original did while still releasing the button.
  /// Cancelling instead would delete a live order on a back press — and the
  /// user may well have paid in the webview before dismissing it. Midtrans is
  /// the one exception, because its original *does* have an explicit else that
  /// deletes.
  PaymentResult mapStatus({
    required BuildContext context,
    required String? status,
    required Map<String, dynamic> data,
  });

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
        // The old code left most gateways with no else here at all, so a failed
        // initiate returned null and the caller sat on a spinner forever. Only
        // PayPal reported it. Reporting it for all of them is the second
        // deliberate deviation.
        return PaymentResult.failed(
          message: response[ApiAndParams.message]?.toString() ?? "",
        );
      }

      final Map<String, dynamic> data = Map<String, dynamic>.from(
        response[ApiAndParams.data] as Map,
      );
      final String url = data[redirectUrlKey]?.toString() ?? "";
      if (url.isEmpty) {
        return PaymentResult.failed(
          message: response[ApiAndParams.message]?.toString() ?? "",
        );
      }

      if (!context.mounted) return const PaymentResult.unresolved();

      // Awaited, where the original used `.then` and carried on. That is what
      // lets the caller act on the real outcome instead of marking the order
      // placed while the user is still on the payment sheet.
      final Object? popped = await Navigator.pushNamed(
        context,
        paymentRoute,
        arguments: url,
      );

      if (!context.mounted) return const PaymentResult.unresolved();

      return mapStatus(
        context: context,
        status: popped is String ? popped : null,
        data: data,
      );
    } catch (e) {
      return PaymentResult.failed(message: e.toString());
    }
  }
}

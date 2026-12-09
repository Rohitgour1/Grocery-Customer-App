import 'package:project/features/payment/handlers/base_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Razorpay, via its native SDK.
///
/// Two legs: exchange the placed order for a Razorpay order id, then open the
/// SDK against it. The old code had those legs in different files — the
/// provider fetched the id and stored it on itself, the button opened the SDK
/// and owned the three result listeners — so neither half could run without the
/// other being wired up just so.
///
/// The SDK reports through callbacks rather than by returning, so a [Completer]
/// bridges them back into the awaited [PaymentResult] the rest of the payment
/// layer speaks in.
///
/// Not const: it owns the SDK instance, its listeners and the pending completer.
class RazorpayHandler extends BasePaymentHandler {
  RazorpayHandler() {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  final Razorpay _razorpay = Razorpay();

  /// Completed by whichever listener fires first. Null between payments.
  Completer<PaymentResult>? _pending;

  @override
  String get id => "Razorpay";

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
          message: response["message"]?.toString() ?? "",
        );
      }

      final InitiateTransaction transaction = InitiateTransaction.fromJson(
        response,
      );

      if (!context.mounted) return const PaymentResult.unresolved();

      final String key = paymentData.config?.razorpayKey ?? "0";

      // Any leg still waiting is abandoned rather than left dangling — the
      // caller has moved on, and a completer nobody awaits would swallow the
      // next payment's result. Abandoned as unresolved, never cancelled: that
      // older leg may have had money in flight, and its caller would delete a
      // possibly-paid order on a cancelled result.
      _settle(const PaymentResult.unresolved());
      final Completer<PaymentResult> completer = Completer<PaymentResult>();
      _pending = completer;

      _razorpay.open(<String, dynamic>{
        'key': key,
        'order_id': transaction.data.transactionId,
        'prefill': _prefill(),
      });

      return await completer.future;
    } catch (e) {
      return PaymentResult.failed(message: e.toString());
    }
  }

  /// What Razorpay's checkout already knows about the payer.
  ///
  /// Only non-empty entries are sent. Razorpay's mobile SDK opens on a contact
  /// screen when it has no number, so an empty `contact` costs the user a step
  /// the web checkout never shows — the old code passed the bare phone field,
  /// which is blank for accounts created through a social login.
  ///
  /// The number is sent with its country code because Razorpay matches against
  /// an E.164-ish contact; a bare ten-digit string is accepted but not always
  /// treated as prefilled.
  static Map<String, dynamic> _prefill() {
    final String phone = Constant.session.getData(SessionManager.keyPhone);
    final String email = Constant.session.getData(SessionManager.keyEmail);
    final String name = Constant.session.getData(SessionManager.keyUserName);

    String code = Constant.session.getData(SessionManager.keyCountryCode);
    if (code.isNotEmpty && !code.startsWith("+")) code = "+$code";

    final String contact = phone.isEmpty
        ? ""
        : (phone.startsWith("+") ? phone : "$code$phone");

    return <String, dynamic>{
      if (contact.isNotEmpty) 'contact': contact,
      if (email.isNotEmpty) 'email': email,
      if (name.isNotEmpty) 'name': name,
    };
  }

  void _onSuccess(PaymentSuccessResponse response) => _settle(
    PaymentResult.success(transactionId: response.paymentId.toString()),
  );

  void _onError(PaymentFailureResponse response) =>
      _settle(PaymentResult.failed(message: response.message.toString()));

  /// The user left for an external wallet app, so Razorpay cannot say whether
  /// they paid. The original showed the message and released the button but,
  /// unlike the error path one line above it, did *not* delete the awaiting
  /// order and did not route to order-placed. That is exactly [unresolved].
  void _onExternalWallet(ExternalWalletResponse response) =>
      _settle(PaymentResult.unresolved(message: response.toString()));

  /// Completes the pending leg, if one is still open. Guarded because the SDK
  /// can deliver more than one callback for a single transaction.
  void _settle(PaymentResult result) {
    final Completer<PaymentResult>? completer = _pending;
    if (completer == null || completer.isCompleted) return;
    _pending = null;
    completer.complete(result);
  }

  @override
  void dispose() {
    // Same reasoning as the abandon above: at dispose the SDK may have taken
    // payment without the callback having landed, so the order is kept.
    _settle(const PaymentResult.unresolved());
    _razorpay.clear();
  }
}

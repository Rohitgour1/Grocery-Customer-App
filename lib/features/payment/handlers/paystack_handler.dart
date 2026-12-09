import 'package:project/features/payment/handlers/base_payment_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Paystack, via the plugin's own checkout sheet.
///
/// Like Stripe this never calls the initiate endpoint — the charge is built
/// client-side and handed straight to the plugin.
///
/// The one thing gathered up from elsewhere is the transaction reference. The
/// old flow generated it inside `placeOrder`, stored it on the provider as
/// `payStackReference`, assigned the same string to `transactionId`, and then
/// read it back out in the button when opening the sheet — three fields on two
/// files for a value that is only ever used here. It is generated in
/// [processPayment] now and handed back on [PaymentResult.transactionId], which
/// is what the caller records. The format is unchanged, because the server
/// matches on it.
///
/// Not const: the plugin instance is stateful and has to be initialised with
/// the public key before a charge can be raised.
class PaystackHandler extends BasePaymentHandler {
  PaystackHandler();

  final PaystackPlugin _plugin = PaystackPlugin();

  @override
  String get id => "Paystack";

  /// `Charged_From_Android_1720000000000`. Kept byte-for-byte from
  /// `checkoutProvider.placeOrder` — the reference is what reconciliation on
  /// the server keys off, so the shape is not ours to tidy.
  static String buildReference() =>
      "Charged_From_${setFirstLetterUppercase(Platform.operatingSystem)}_${DateTime.now().millisecondsSinceEpoch}";

  @override
  Future<PaymentResult> processPayment({
    required BuildContext context,
    required PaymentData paymentData,
  }) async {
    try {
      final PaymentMethodsData? methods = paymentData.config;

      await _plugin.initialize(publicKey: methods?.paystackPublicKey ?? "0");

      final String reference = buildReference();

      // toInt() truncates where Stripe's path rounds. Left as it was: this is
      // the arithmetic the live integration has been charging with.
      final Charge charge = Charge()
        ..amount = (paymentData.amount * 100).toInt()
        ..currency = methods?.paystackCurrencyCode ?? ""
        ..reference = reference
        ..email = Constant.session.getData(SessionManager.keyEmail);

      final CheckoutResponse response = await _plugin.checkout(
        context,
        fullscreen: false,
        logo: defaultImg(
          height: 50,
          width: 50,
          image: Constant.themedLogo,
          requiredRTL: false,
        ),
        method: CheckoutMethod.card,
        charge: charge,
      );

      if (response.status) {
        return PaymentResult.success(transactionId: reference);
      }

      // The old code showed nothing here, only deleting the awaiting order and
      // releasing the button. Cancelled carries both of those for the caller
      // without inventing a message the user never used to see.
      return const PaymentResult.cancelled();
    } catch (e) {
      return PaymentResult.failed(message: e.toString());
    }
  }
}

import 'package:project/features/payment/handlers/base_payment_handler.dart';
import 'package:project/features/payment/handlers/cashfree_handler.dart';
import 'package:project/features/payment/handlers/dpo_handler.dart';
import 'package:project/features/payment/handlers/midtrans_handler.dart';
import 'package:project/features/payment/handlers/paypal_handler.dart';
import 'package:project/features/payment/handlers/paytabs_handler.dart';
import 'package:project/features/payment/handlers/paystack_handler.dart';
import 'package:project/features/payment/handlers/phonepe_handler.dart';
import 'package:project/features/payment/handlers/razorpay_handler.dart';
import 'package:project/features/payment/handlers/stripe_handler.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Looks up the handler for a gateway and runs it.
///
/// The registry replaces the old `if (paymentMethod == "Stripe") … else if …`
/// chain that appeared, in slightly different form, in both the provider and
/// the place-order button. Adding a gateway is now one handler file plus one
/// line in [_defaultHandlers].
///
/// Keys are the server's gateway strings **exactly** — `"Stripe"`, `"DPO"` — and
/// matching is case-sensitive, because that is what the old chain of `==`
/// comparisons did. Widening it to case-insensitive was considered and dropped:
/// these are live payment paths, and a lookup that starts matching strings the
/// old code ignored is a behaviour change with no reported problem behind it.
class PaymentService {
  PaymentService({List<BasePaymentHandler>? handlers}) {
    for (final BasePaymentHandler handler in handlers ?? _defaultHandlers()) {
      _handlers[handler.id] = handler;
    }
  }

  /// Built per instance rather than held as a const list: the SDK-driven
  /// handlers own listeners and a pending [Completer], so they cannot be
  /// shared between two [PaymentService]s.
  static List<BasePaymentHandler> _defaultHandlers() => <BasePaymentHandler>[
    const CashfreeHandler(),
    const DpoHandler(),
    const MidtransHandler(),
    const PaypalHandler(),
    const PaytabsHandler(),
    const PhonePeHandler(),
    RazorpayHandler(),
    const StripeHandler(),
    PaystackHandler(),
  ];

  final Map<String, BasePaymentHandler> _handlers =
      <String, BasePaymentHandler>{};

  /// Whether [paymentMethod] is one this app can start. Cash on delivery and
  /// the wallet are not gateways and are not registered here.
  bool supports(String paymentMethod) => _handlers.containsKey(paymentMethod);

  BasePaymentHandler? handlerFor(String paymentMethod) =>
      _handlers[paymentMethod];

  /// Runs [paymentMethod]'s gateway leg.
  ///
  /// An unknown gateway is a failure rather than a throw: the list of methods
  /// comes from the server, so a build can legitimately meet one it has no
  /// handler for, and the caller needs to cancel the awaiting order either way.
  Future<PaymentResult> processPayment({
    required BuildContext context,
    required String paymentMethod,
    required PaymentData paymentData,
  }) async {
    final BasePaymentHandler? handler = handlerFor(paymentMethod);
    if (handler == null) {
      return PaymentResult.failed(
        message: "Unsupported payment method: $paymentMethod",
      );
    }
    return handler.processPayment(context: context, paymentData: paymentData);
  }

  void dispose() {
    for (final BasePaymentHandler handler in _handlers.values) {
      handler.dispose();
    }
  }
}

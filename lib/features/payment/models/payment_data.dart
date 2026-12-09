import 'package:project/helper/utils/generalImports.dart' show PaymentMethodsData;

/// What a gateway needs in order to start a transaction.
///
/// Deliberately small. Most gateways in this app initiate against the same
/// endpoint with the same three params; anything a specific gateway needs
/// beyond that it reads out of its own initiate response, not from here.
class PaymentData {
  const PaymentData({
    required this.orderId,
    required this.paymentMethod,
    required this.amount,
    this.config,
  });

  /// The order already placed and awaiting payment. If payment does not
  /// complete this is the id handed to the delete-awaiting-order call.
  final String orderId;

  /// The gateway id as the server names it, e.g. `Stripe`, `Razorpay`. Sent
  /// back to the initiate endpoint so the server signs for the right gateway.
  final String paymentMethod;

  /// Order total in major units. Only the gateways charged directly from the
  /// app need it — Stripe and Paystack, which build their own charge; the rest
  /// initiate server-side and take the amount from the order it already holds.
  final double amount;

  /// The admin's gateway configuration — publishable keys, currency codes,
  /// merchant ids.
  ///
  /// Passed in rather than read from a provider inside each handler. The
  /// handlers used to reach for `PaymentMethodsProvider` through the widget
  /// tree, which tied them to whichever screen happened to have one above it:
  /// the same handler threw on the checkout route and worked on the wallet
  /// route. Carrying the config makes them work anywhere.
  final PaymentMethodsData? config;
}

/// How a gateway leg finished.
///
/// Two independent questions have to come out of this, and they do not move
/// together: whether the awaiting order gets deleted, and whether the user is
/// sent to the order-placed screen. [pending] and [unresolved] differ only on
/// the second — both keep the order.
///
/// [handledByScreen] is the common case here rather than an edge case: most of
/// these gateways run inside a webview screen that pops a status string, and
/// the screen has already navigated by the time control returns.
enum PaymentStatus {
  success,

  /// Paid, not yet settled. Order kept, user moved on — PhonePe's `PENDING`
  /// shows its message and then calls `showOrderPlacedScreen`.
  pending,

  /// Outcome genuinely unknown, and the app must not guess either way. Order
  /// kept, user left on checkout.
  ///
  /// Two real cases: Razorpay reporting the user left for an external wallet
  /// app, and PhonePe's server-side verify answering `FAILED` — which the
  /// original still refused to act on, keeping the order.
  unresolved,

  failed,
  cancelled,
  handledByScreen,
}

/// The outcome of one gateway leg.
///
/// Handlers return this instead of mutating checkout state or navigating to the
/// order-placed screen themselves. That is the whole point of the split: the
/// caller decides what a failure means, so the same handler works from checkout,
/// from a retry, or from a wallet top-up.
class PaymentResult {
  const PaymentResult({
    required this.status,
    this.message,
    this.transactionId,
    this.data,
  });

  const PaymentResult.success({String? message, String? transactionId})
    : this(
        status: PaymentStatus.success,
        message: message,
        transactionId: transactionId,
      );

  /// Paid, but the gateway has not confirmed settlement. Order kept, user sent
  /// to the order-placed screen — the server reconciles later.
  const PaymentResult.pending({String? message, String? transactionId})
    : this(
        status: PaymentStatus.pending,
        message: message,
        transactionId: transactionId,
      );

  /// The result is not known and must not be assumed. Order kept, user left on
  /// checkout with [message] shown.
  const PaymentResult.unresolved({String? message})
    : this(status: PaymentStatus.unresolved, message: message);

  /// The gateway rejected the payment, or the initiate call failed. The
  /// awaiting order should be deleted.
  const PaymentResult.failed({required String message})
    : this(status: PaymentStatus.failed, message: message);

  /// The user backed out. Same cleanup as [PaymentResult.failed] but worth
  /// distinguishing, because it is not an error worth reporting as one.
  const PaymentResult.cancelled({String? message})
    : this(status: PaymentStatus.cancelled, message: message);

  /// The gateway screen already routed the user and recorded the transaction.
  /// The caller must not navigate again.
  const PaymentResult.handledByScreen({String? message, this.data})
    : status = PaymentStatus.handledByScreen,
      message = message,
      transactionId = null;

  final PaymentStatus status;

  /// Translated where the handler had a label to hand, raw otherwise. Callers
  /// show it as-is.
  final String? message;

  final String? transactionId;

  /// The initiate response's `data` block, for gateways whose caller needs a
  /// token out of it — Razorpay's transaction id, the redirect gateways' url.
  final Map<String, dynamic>? data;

  /// True when the awaiting order should be deleted.
  ///
  /// Only the two outcomes that are known to have not paid. Anything uncertain
  /// keeps the order, because deleting one whose money may still be in flight
  /// is the expensive mistake.
  bool get shouldCancelOrder =>
      status == PaymentStatus.failed || status == PaymentStatus.cancelled;

  /// True when the caller should route to the order-placed screen.
  ///
  /// Deliberately not the inverse of [shouldCancelOrder]: [PaymentStatus.unresolved]
  /// answers false to both, and [PaymentStatus.handledByScreen] is false here
  /// because the gateway screen has already navigated — returning true would
  /// push order-placed a second time.
  bool get shouldShowOrderPlaced =>
      status == PaymentStatus.success || status == PaymentStatus.pending;
}

import 'package:flutter/material.dart';
import 'package:project/features/payment/models/payment_data.dart';

/// One payment gateway.
///
/// Ported from the eShop app's `BasePaymentHandler` so the two products keep the
/// same contract. [BuildContext] stays in the signature: several of these
/// gateways push a webview screen or hand control to a native SDK, and inventing
/// a context-free indirection for them would buy nothing the caller does not
/// already have.
///
/// A handler owns exactly one thing — talking to its gateway — and reports the
/// outcome as a [PaymentResult]. It must not delete the awaiting order, show the
/// order-placed screen, or touch checkout state. Those are the caller's, because
/// they are the same for every gateway and differ by *where* payment was started
/// from, not by which gateway ran.
abstract class BasePaymentHandler {
  const BasePaymentHandler();

  /// The gateway id as the server names it, matched case-insensitively by
  /// `PaymentService`.
  String get id;

  /// Runs the gateway leg to completion and reports how it finished.
  ///
  /// Implementations await the whole interaction, including any webview screen.
  /// The original provider used `Navigator.pushNamed(...).then(...)` without
  /// awaiting, so it reported the order as placed while the user was still on
  /// the payment sheet; awaiting is what lets the caller act on the real result.
  Future<PaymentResult> processPayment({
    required BuildContext context,
    required PaymentData paymentData,
  });

  /// Releases anything the handler is holding — SDK listeners, controllers.
  /// Most handlers are stateless and do not override this.
  void dispose() {}
}

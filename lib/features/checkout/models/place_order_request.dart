import 'package:project/helper/utils/generalImports.dart';

/// Everything the place-order call needs, gathered before it is made.
///
/// The old `placeOrder` read these off four providers mid-flight — cart,
/// prescription, payment methods and its own fields — which is why it needed a
/// [BuildContext] and could not be reasoned about without running it. Gathering
/// them up front means the params can be built and checked without a widget
/// tree anywhere in sight.
///
/// Field types deliberately match the *source* types rather than the tidier
/// ones: [subTotal] and [deliveryCharge] stay strings because the original ran
/// `.toDouble.toPrecision(2).toString()` over them, and changing where that
/// rounding happens would change what the server is told the order costs.
class PlaceOrderRequest {
  const PlaceOrderRequest({
    required this.isDoorstepDelivery,
    required this.productVariantId,
    required this.quantity,
    required this.subTotal,
    required this.deliveryCharge,
    required this.finalTotal,
    required this.paymentMethod,
    required this.usedWallet,
    required this.walletUsedAmount,
    required this.addressId,
    required this.orderNote,
    required this.deliveryTime,
    required this.promoCodeId,
    required this.prescriptionGroups,
  });

  /// True for doorstep, false for self-pickup. The original tested
  /// `selectedOrderType == "0"` in four separate places to decide whether to
  /// send the delivery charge, the address and the delivery time; all four now
  /// read this one flag.
  final bool isDoorstepDelivery;

  final String productVariantId;
  final String quantity;

  /// Cart subtotal before delivery, as the delivery-charge response reported it.
  final String subTotal;

  /// Only sent for doorstep orders.
  final String deliveryCharge;

  final double finalTotal;

  /// The gateway id as the server names it, or `COD` / `Wallet`.
  final String paymentMethod;

  final bool usedWallet;
  final double walletUsedAmount;

  /// Null for self-pickup, where there is no address to deliver to.
  final String? addressId;

  /// Null or empty when the user left the note field alone.
  final String? orderNote;

  /// `"$date ${slot.defaultTitle}"`, or the literal `"N/A"` when time slots are
  /// switched off. Null for self-pickup, which does not send the field at all —
  /// note that null and `"N/A"` mean different things here.
  final String? deliveryTime;

  /// Null unless a promo code is currently applied.
  final String? promoCodeId;

  /// Only groups with at least one image; the repository re-indexes them from
  /// zero when building the multipart fields.
  final List<PrescriptionGroup> prescriptionGroups;

  /// `"2"` means the money is already settled — cash on delivery and
  /// wallet-funded orders skip the payment leg entirely. Everything else is
  /// `"1"`, awaiting payment.
  String get orderStatus =>
      (paymentMethod == "COD" || paymentMethod == "Wallet") ? "2" : "1";

  /// Whether this order still has a gateway leg to run after being placed.
  bool get requiresPayment => orderStatus == "1";
}

/// What the server gave back for an accepted order.
class PlacedOrder {
  const PlacedOrder({required this.orderId});

  /// The awaiting order's id, used to start the gateway leg and to delete the
  /// order if that leg fails.
  ///
  /// Empty for cash-on-delivery and wallet orders: the original only parsed
  /// [PlacedPrePaidOrder] out of the response for the prepaid methods, so there
  /// is no id to read on those paths and nothing that would use one.
  final String orderId;
}

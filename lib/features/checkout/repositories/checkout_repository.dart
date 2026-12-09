import 'package:project/features/checkout/models/place_order_request.dart';
import 'package:project/helper/utils/generalImports.dart';

/// The checkout network calls, one method each.
///
/// Wraps the same `*Api` functions the old provider called, so headers, the
/// bearer token, `X-Module-Id` and the 401 handler behave identically — the
/// transport is the last thing worth changing during a payment migration.
class CheckoutRepository {
  const CheckoutRepository();

  /// The user's default address, or null when they have none saved.
  ///
  /// A missing address is not an error — it is the ordinary state of a new
  /// account, and the screen prompts for one. The provider recorded it as
  /// `addressBlank`, a third enum value sitting alongside loaded and error.
  Future<UserAddressData?> getDefaultAddress({
    required BuildContext context,
  }) async {
    final Map<String, dynamic> response = await getAddressApi(
      context: context,
      params: <String, String>{ApiAndParams.isDefault: "1"},
    );

    if (response[ApiAndParams.status].toString() != "1") return null;

    final UserAddress address = UserAddress.fromJson(response);
    final List<UserAddressData>? list = address.data;
    return (list == null || list.isEmpty) ? null : list[0];
  }

  /// Order totals, delivery charges and the wallet balance for a given address
  /// and fulfilment mode.
  ///
  /// Shares an endpoint with the cart listing — the `is_checkout` param is what
  /// makes it return charges.
  Future<DeliveryChargeData> getOrderCharges({
    required BuildContext context,
    required Map<String, String> params,
  }) async {
    final Map<String, dynamic> response = await getCartListApi(
      context: context,
      params: params,
    );

    if (response[ApiAndParams.status].toString() != "1") {
      throw Exception(response["message"]?.toString() ?? "");
    }

    return Checkout.fromJson(response).data!;
  }

  /// The admin's delivery time-slot configuration.
  Future<TimeSlotsData> getTimeSlotsSettings({
    required BuildContext context,
  }) async {
    final Map<String, dynamic> response = await getTimeSlotSettingsApi(
      context: context,
      params: <String, dynamic>{},
    );

    if (response[ApiAndParams.status].toString() != "1") {
      throw Exception(response[ApiAndParams.message]?.toString() ?? "");
    }

    return TimeSlotsSettings.fromJson(response).data;
  }

  /// Places the order and returns its id.
  ///
  /// Throws with the server's message when the order is rejected. The old
  /// version showed a snackbar from in here and returned `false`; reporting is
  /// the caller's job now, which is what lets the same call be reused outside
  /// checkout.
  Future<PlacedOrder> placeOrder({
    required BuildContext context,
    required PlaceOrderRequest request,
  }) async {
    final Map<String, String> params = buildParams(request);

    // Prescription images ride along as multipart fields, re-indexed from zero
    // so a user who filled group 2 but not group 1 still sends `[0]`.
    final List<String> fileFieldNames = <String>[];
    final List<String> filePaths = <String>[];
    for (int i = 0; i < request.prescriptionGroups.length; i++) {
      params['prescriptions[$i][product_variant_ids]'] = request
          .prescriptionGroups[i]
          .variantIds
          .join(',');
      for (final File image in request.prescriptionGroups[i].images) {
        fileFieldNames.add('prescriptions[$i][images][]');
        filePaths.add(image.path);
      }
    }

    final Map<String, dynamic> response = await getPlaceOrderApi(
      context: context,
      params: params,
      prescriptionFileFieldNames: fileFieldNames,
      prescriptionFilePaths: filePaths,
    );

    if (response[ApiAndParams.status].toString() != "1") {
      throw Exception(response[ApiAndParams.message]?.toString() ?? "");
    }

    // Only the prepaid methods carry an order id worth reading — see
    // [PlacedOrder.orderId].
    if (!request.requiresPayment) {
      return const PlacedOrder(orderId: "");
    }

    final PlacedPrePaidOrder placed = PlacedPrePaidOrder.fromJson(response);
    return PlacedOrder(orderId: placed.data.orderId.toString());
  }

  /// Builds the place-order form fields.
  ///
  /// Visible for testing, and kept as one flat method on purpose: this is a
  /// direct transcription of `checkoutProvider.placeOrder:426-500`, and it is
  /// worth being able to read the two side by side. Field order matches the
  /// original so a diff of the two is short.
  ///
  /// Every conditional here is load-bearing — a field that is *absent* is not
  /// the same as one sent empty, which is why self-pickup omits the address,
  /// the delivery charge and the delivery time rather than sending blanks.
  Map<String, String> buildParams(PlaceOrderRequest request) {
    final Map<String, String> params = <String, String>{};

    params[ApiAndParams.productVariantId] = request.productVariantId;
    params[ApiAndParams.quantity] = request.quantity;
    params[ApiAndParams.total] = request.subTotal.toDouble
        .toPrecision(2)
        .toString();

    if (request.isDoorstepDelivery) {
      params[ApiAndParams.deliveryCharge] = request.deliveryCharge.toDouble
          .toPrecision(2)
          .toString();
    }

    params[ApiAndParams.finalTotal] = request.finalTotal
        .toString()
        .toDouble
        .toPrecision(2)
        .toString();
    params[ApiAndParams.paymentMethod] = request.paymentMethod;

    if (request.usedWallet) {
      params[ApiAndParams.walletUsed] = "1";
      params[ApiAndParams.walletBalance] = request.walletUsedAmount
          .toString()
          .toDouble
          .toPrecision(2)
          .toString();
    }

    if (request.isDoorstepDelivery && request.addressId != null) {
      params[ApiAndParams.addressId] = request.addressId!;
    }

    if (request.orderNote != null && request.orderNote!.isNotEmpty) {
      params[ApiAndParams.orderNote] = request.orderNote!;
    }

    if (request.isDoorstepDelivery && request.deliveryTime != null) {
      params[ApiAndParams.deliveryTime] = request.deliveryTime!;
    }

    params[ApiAndParams.status] = request.orderStatus;

    if (request.promoCodeId != null) {
      params[ApiAndParams.promoCodeId] = request.promoCodeId!;
    }

    params[ApiAndParams.orderDeliveryType] = request.isDoorstepDelivery
        ? "doorstep"
        : "selfpickup";

    return params;
  }

  /// Removes an order whose payment never completed.
  ///
  /// Only called for outcomes known to have not paid — see
  /// `PaymentResult.shouldCancelOrder`. Anything uncertain leaves the order in
  /// place for the server to reconcile.
  Future<void> deleteAwaitingOrder({
    required BuildContext context,
    required String orderId,
  }) async {
    await deleteAwaitingOrderApi(
      context: context,
      params: <String, String>{ApiAndParams.orderId: orderId},
    );
  }

  /// Records a completed gateway payment against the order.
  ///
  /// Sends the device type and app version alongside the transaction, as the
  /// original did — the server stores them against the payment, so dropping
  /// them would quietly change what gets recorded. Notably it does *not* send
  /// the amount; the server reads that off the order.
  ///
  /// Throws with the server's message on rejection, leaving the caller to
  /// decide whether that is worth interrupting the user for.
  Future<void> addTransaction({
    required BuildContext context,
    required String orderId,
    required String transactionId,
    required String paymentMethod,
  }) async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();

    final Map<String, dynamic> response = await getAddTransactionApi(
      context: context,
      params: <String, dynamic>{
        ApiAndParams.orderId: orderId,
        ApiAndParams.deviceType: setFirstLetterUppercase(
          Platform.operatingSystem,
        ),
        ApiAndParams.appVersion: packageInfo.version,
        ApiAndParams.transactionId: transactionId,
        ApiAndParams.paymentMethod: paymentMethod,
        ApiAndParams.type: ApiAndParams.orderType,
      },
    );

    if (response[ApiAndParams.status].toString() != "1") {
      throw Exception(response[ApiAndParams.message]?.toString() ?? "");
    }
  }
}

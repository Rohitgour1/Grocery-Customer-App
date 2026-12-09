import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/features/checkout/cubits/checkout_state.dart';
import 'package:project/features/checkout/models/place_order_request.dart';
import 'package:project/features/checkout/repositories/checkout_repository.dart';
import 'package:project/helper/utils/generalImports.dart';
class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit(this._repository) : super(const CheckoutInitial());
  final CheckoutRepository _repository;
  CheckoutData get _data => state.data ?? const CheckoutData();
  void _emitData(CheckoutData data) {
    if (isClosed) return;
    emit(CheckoutSuccess(data));
  }
  Future<String?> loadCheckout({
    required BuildContext context,
    bool isDoorstepDelivery = true,
  }) async {
    emit(const CheckoutProgress());
    CheckoutData data = CheckoutData(isDoorstepDelivery: isDoorstepDelivery);
    try {
      final TimeSlotsData slots = await _repository.getTimeSlotsSettings(
        context: context,
      );
      data = data.copyWith(
        timeSlotsData: slots,
        isTimeSlotsEnabled: slots.timeSlotsIsEnabled == "1",
        selectedDateId: 0,
        selectedDate: CheckoutData.deliveryDateFor(slots, 0),
        selectedTime: 0,
        previousIsFreeDelivery: slots.timeSlots.isNotEmpty
            ? slots.timeSlots[0].isFreeDelivery
            : null,
      );
    } catch (_) {
    }
    if (isClosed) return null;
    try {
      final UserAddressData? address = await _repository.getDefaultAddress(
        context: context,
      );
      data = data.copyWith(selectedAddress: address);
    } catch (e) {
      if (isClosed) return null;
      emit(CheckoutFailure(e.toString()));
      return null;
    }
    if (isClosed) return null;
    _emitData(data);
    if (data.hasAddress && data.isAddressDeliverable && context.mounted) {
      return refreshCharges(context: context);
    }
    return null;
  }
  Future<String?> setSelectedAddress({
    required BuildContext context,
    required UserAddressData address,
  }) async {
    _emitData(_data.copyWith(selectedAddress: address));
    if (address.cityId?.toString() == "0") {
      return addressNotDeliverableSelectedLabel;
    }
    return refreshCharges(context: context);
  }
  Future<String?> refreshCharges({required BuildContext context}) async {
    final CheckoutData current = _data;
    _emitData(current.copyWith(isRefreshingCharges: true));
    final Map<String, String> params = <String, String>{
      ApiAndParams.isCheckout: "1",
      ApiAndParams.latitude:
          current.selectedAddress?.latitude?.toString() ??
          Constant.session.getData(SessionManager.keyLatitude),
      ApiAndParams.longitude:
          current.selectedAddress?.longitude?.toString() ??
          Constant.session.getData(SessionManager.keyLongitude),
      ApiAndParams.isSelfPickup: current.isDoorstepDelivery ? "0" : "1",
    };
    if (current.isDoorstepDelivery) {
      params[ApiAndParams.cityId] =
          current.selectedAddress?.cityId?.toString() ?? "0";
    }
    if (Constant.isPromoCodeApplied) {
      params[ApiAndParams.promoCodeId] = Constant.selectedPromoCodeId;
    }
    final String? freeDelivery = current.previousIsFreeDelivery;
    if (freeDelivery != null) {
      params[ApiAndParams.isFreeDelivery] = freeDelivery;
    }
    try {
      final DeliveryChargeData charges = await _repository.getOrderCharges(
        context: context,
        params: params,
      );
      if (isClosed) return null;
      _emitData(
        current.copyWith(
          deliveryChargeData: charges,
          isCodAllowed: charges.codAllowed?.toString() ?? "0",
          subTotal: double.tryParse(charges.subTotal ?? "0") ?? 0.0,
          orderTotal: double.tryParse(charges.totalAmount ?? "0") ?? 0.0,
          deliveryCharge:
              double.tryParse(
                charges.deliveryCharge?.totalDeliveryCharge ?? "0",
              ) ??
              0.0,
          isDeliveryChargeRefundable:
              charges.deliveryCharge?.isDeliveryChargeRefundable ?? "0",
          sellerWiseDeliveryCharges:
              charges.deliveryCharge?.sellersInfo ?? const <SellersInfo>[],
          additionalCharges: charges.additionalCharges ?? const [],
          selfPickupMode: charges.selfPickupMode ?? "0",
          doorstepDeliveryMode: charges.doorstepDeliveryMode ?? "0",
          sellerSelfPickup: charges.sellerSelfPickup,
          walletBalance:
              double.tryParse(charges.userBalance?.toString() ?? "0") ?? 0.0,
          usedWallet: false,
          isRefreshingCharges: false,
        ),
      );
      return null;
    } catch (e) {
      if (isClosed) return null;
      _emitData(current.copyWith(isRefreshingCharges: false));
      return e.toString();
    }
  }
  Future<void> setDeliveryMode({
    required BuildContext context,
    required bool isDoorstepDelivery,
  }) async {
    if (_data.isDoorstepDelivery == isDoorstepDelivery) return;
    _emitData(_data.copyWith(isDoorstepDelivery: isDoorstepDelivery));
    await refreshCharges(context: context);
  }
  void setSelectedDate({required int index, required String date}) {
    _emitData(
      _data.copyWith(
        selectedDateId: index,
        selectedDate: date,
        selectedTime: 0,
        clearPreviousIsFreeDelivery: true,
      ),
    );
  }
  Future<void> setSelectedTime({
    required BuildContext context,
    required int index,
  }) async {
    final CheckoutData current = _data;
    final TimeSlotsData? slots = current.timeSlotsData;
    if (slots == null || index >= slots.timeSlots.length) return;
    final String newFreeDelivery = slots.timeSlots[index].isFreeDelivery;
    final bool changed =
        current.previousIsFreeDelivery == null ||
        current.previousIsFreeDelivery != newFreeDelivery;
    _emitData(
      current.copyWith(
        selectedTime: index,
        previousIsFreeDelivery: newFreeDelivery,
      ),
    );
    if (changed && current.isDoorstepDelivery) {
      await refreshCharges(context: context);
    }
  }
  void setOrderNote(String note) => _emitData(_data.copyWith(orderNote: note));
  void setUseWallet(bool used) =>
      _emitData(_data.copyWith(usedWallet: used));
  PlaceOrderRequest buildRequest({
    required String paymentMethod,
    required List<PrescriptionGroup> prescriptionGroups,
  }) {
    final CheckoutData data = _data;
    return PlaceOrderRequest(
      isDoorstepDelivery: data.isDoorstepDelivery,
      productVariantId:
          data.deliveryChargeData?.productVariantId?.toString() ?? "0",
      quantity: data.deliveryChargeData?.quantity?.toString() ?? "0",
      subTotal: data.deliveryChargeData?.subTotal?.toString() ?? "0",
      deliveryCharge:
          data.deliveryChargeData?.deliveryCharge?.totalDeliveryCharge ?? "0",
      finalTotal: data.payableAmount,
      paymentMethod: data.isFullWalletPayment ? "Wallet" : paymentMethod,
      usedWallet: data.usedWallet,
      walletUsedAmount: data.walletUsedAmount,
      addressId: data.isDoorstepDelivery
          ? data.selectedAddress?.id?.toString()
          : null,
      orderNote: data.orderNote,
      deliveryTime: data.deliveryTime,
      promoCodeId: Constant.isPromoCodeApplied
          ? Constant.selectedPromoCodeId
          : null,
      prescriptionGroups: prescriptionGroups
          .where((PrescriptionGroup g) => g.images.isNotEmpty)
          .toList(),
    );
  }
}
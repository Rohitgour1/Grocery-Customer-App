import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/additionalCharges.dart';
class CheckoutData {
  const CheckoutData({
    this.selectedAddress,
    this.deliveryChargeData,
    this.subTotal = 0.0,
    this.orderTotal = 0.0,
    this.walletBalance = 0.0,
    this.usedWallet = false,
    this.deliveryCharge = 0.0,
    this.isDeliveryChargeRefundable = "0",
    this.sellerWiseDeliveryCharges = const <SellersInfo>[],
    this.additionalCharges = const <AdditionalCharges>[],
    this.selfPickupMode = "0",
    this.doorstepDeliveryMode = "0",
    this.sellerSelfPickup,
    this.isCodAllowed = "0",
    this.timeSlotsData,
    this.isTimeSlotsEnabled = false,
    this.selectedDateId = 0,
    this.selectedDate,
    this.selectedTime = 0,
    this.previousIsFreeDelivery,
    this.orderNote = "",
    this.isDoorstepDelivery = true,
    this.isRefreshingCharges = false,
  });
  final UserAddressData? selectedAddress;
  final DeliveryChargeData? deliveryChargeData;
  final double subTotal;
  final double orderTotal;
  final double walletBalance;
  final bool usedWallet;
  final double deliveryCharge;
  final String isDeliveryChargeRefundable;
  final List<SellersInfo> sellerWiseDeliveryCharges;
  final List<AdditionalCharges> additionalCharges;
  final String selfPickupMode;
  final String doorstepDeliveryMode;
  final SellerSelfPickup? sellerSelfPickup;
  final String isCodAllowed;
  final TimeSlotsData? timeSlotsData;
  final bool isTimeSlotsEnabled;
  final int selectedDateId;
  final String? selectedDate;
  final int selectedTime;
  final String? previousIsFreeDelivery;
  final String orderNote;
  final bool isDoorstepDelivery;
  final bool isRefreshingCharges;
  double get walletUsedAmount {
    if (!usedWallet) return 0.0;
    if (walletBalance >= orderTotal) return orderTotal;
    return (walletBalance * 100).floorToDouble() / 100;
  }
  double get payableAmount => orderTotal - walletUsedAmount;
  double get remainingWalletBalance => walletBalance - walletUsedAmount;
  bool get isFullWalletPayment => usedWallet && payableAmount <= 0;
  bool get isAddressDeliverable =>
      !isDoorstepDelivery || selectedAddress?.cityId?.toString() != "0";
  bool get hasAddress => selectedAddress?.id != null;
  String? get deliveryTime {
    if (!isDoorstepDelivery) return null;
    if (!isTimeSlotsEnabled) return "N/A";
    final TimeSlotsData? slots = timeSlotsData;
    if (slots == null || selectedTime >= slots.timeSlots.length) return "N/A";
    final String? date = selectedDate;
    if (date == null) return "N/A";
    final TimeSlots slot = slots.timeSlots[selectedTime];
    final String window = <String?>[slot.defaultTitle, slot.title]
        .firstWhere(
          (String? t) => t != null && t.isNotEmpty && t != "null",
          orElse: () => null,
        ) ??
        "";
    if (window.isEmpty) return "N/A";
    return "$date $window";
  }
  static String deliveryDateFor(TimeSlotsData? slots, int index) {
    final int offset =
        (int.tryParse(slots?.estimateDeliveryDays.toString() ?? "0") ?? 0) - 1;
    final DateTime day = DateTime.now().add(Duration(days: offset + index));
    return "${day.day}-${day.month}-${day.year}";
  }
  CheckoutData copyWith({
    UserAddressData? selectedAddress,
    DeliveryChargeData? deliveryChargeData,
    double? subTotal,
    double? orderTotal,
    double? walletBalance,
    bool? usedWallet,
    double? deliveryCharge,
    String? isDeliveryChargeRefundable,
    List<SellersInfo>? sellerWiseDeliveryCharges,
    List<AdditionalCharges>? additionalCharges,
    String? selfPickupMode,
    String? doorstepDeliveryMode,
    SellerSelfPickup? sellerSelfPickup,
    String? isCodAllowed,
    TimeSlotsData? timeSlotsData,
    bool? isTimeSlotsEnabled,
    int? selectedDateId,
    String? selectedDate,
    int? selectedTime,
    String? previousIsFreeDelivery,
    bool clearPreviousIsFreeDelivery = false,
    String? orderNote,
    bool? isDoorstepDelivery,
    bool? isRefreshingCharges,
  }) {
    return CheckoutData(
      selectedAddress: selectedAddress ?? this.selectedAddress,
      deliveryChargeData: deliveryChargeData ?? this.deliveryChargeData,
      subTotal: subTotal ?? this.subTotal,
      orderTotal: orderTotal ?? this.orderTotal,
      walletBalance: walletBalance ?? this.walletBalance,
      usedWallet: usedWallet ?? this.usedWallet,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      isDeliveryChargeRefundable:
          isDeliveryChargeRefundable ?? this.isDeliveryChargeRefundable,
      sellerWiseDeliveryCharges:
          sellerWiseDeliveryCharges ?? this.sellerWiseDeliveryCharges,
      additionalCharges: additionalCharges ?? this.additionalCharges,
      selfPickupMode: selfPickupMode ?? this.selfPickupMode,
      doorstepDeliveryMode: doorstepDeliveryMode ?? this.doorstepDeliveryMode,
      sellerSelfPickup: sellerSelfPickup ?? this.sellerSelfPickup,
      isCodAllowed: isCodAllowed ?? this.isCodAllowed,
      timeSlotsData: timeSlotsData ?? this.timeSlotsData,
      isTimeSlotsEnabled: isTimeSlotsEnabled ?? this.isTimeSlotsEnabled,
      selectedDateId: selectedDateId ?? this.selectedDateId,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedTime: selectedTime ?? this.selectedTime,
      previousIsFreeDelivery: clearPreviousIsFreeDelivery
          ? null
          : (previousIsFreeDelivery ?? this.previousIsFreeDelivery),
      orderNote: orderNote ?? this.orderNote,
      isDoorstepDelivery: isDoorstepDelivery ?? this.isDoorstepDelivery,
      isRefreshingCharges: isRefreshingCharges ?? this.isRefreshingCharges,
    );
  }
}
sealed class CheckoutState {
  const CheckoutState();
  CheckoutData? get data => switch (this) {
    CheckoutSuccess(:final CheckoutData data) => data,
    _ => null,
  };
}
final class CheckoutInitial extends CheckoutState {
  const CheckoutInitial();
}
final class CheckoutProgress extends CheckoutState {
  const CheckoutProgress();
}
final class CheckoutSuccess extends CheckoutState {
  const CheckoutSuccess(this.data);
  @override
  final CheckoutData data;
}
final class CheckoutFailure extends CheckoutState {
  const CheckoutFailure(this.errorMessage);
  final String errorMessage;
}
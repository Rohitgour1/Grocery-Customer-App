sealed class PlaceOrderState {
  const PlaceOrderState();
  bool get isProcessing =>
      this is PlaceOrderPlacing || this is PlaceOrderAwaitingPayment;
}
final class PlaceOrderInitial extends PlaceOrderState {
  const PlaceOrderInitial();
}
final class PlaceOrderPlacing extends PlaceOrderState {
  const PlaceOrderPlacing();
}
final class PlaceOrderAwaitingPayment extends PlaceOrderState {
  const PlaceOrderAwaitingPayment(this.orderId);
  final String orderId;
}
final class PlaceOrderSuccess extends PlaceOrderState {
  const PlaceOrderSuccess(this.orderId, {this.message});
  final String orderId;
  final String? message;
}
final class PlaceOrderHandledByGateway extends PlaceOrderState {
  const PlaceOrderHandledByGateway(this.orderId);
  final String orderId;
}
final class PlaceOrderUnresolved extends PlaceOrderState {
  const PlaceOrderUnresolved(this.orderId, {this.message});
  final String orderId;
  final String? message;
}
final class PlaceOrderFailure extends PlaceOrderState {
  const PlaceOrderFailure(this.message);
  final String message;
}
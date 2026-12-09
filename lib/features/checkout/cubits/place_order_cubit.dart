import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/features/checkout/cubits/place_order_state.dart';
import 'package:project/features/checkout/models/place_order_request.dart';
import 'package:project/features/checkout/repositories/checkout_repository.dart';
import 'package:project/features/payment/models/payment_data.dart';
import 'package:project/features/payment/services/payment_service.dart';
import 'package:project/helper/utils/generalImports.dart';
class PlaceOrderCubit extends Cubit<PlaceOrderState> {
  PlaceOrderCubit({
    required CheckoutRepository repository,
    required PaymentService paymentService,
  }) : _repository = repository,
       _paymentService = paymentService,
       super(const PlaceOrderInitial());
  final CheckoutRepository _repository;
  final PaymentService _paymentService;
  Future<void> placeOrder({
    required BuildContext context,
    required PlaceOrderRequest request,
    PaymentMethodsData? paymentConfig,
  }) async {
    emit(const PlaceOrderPlacing());
    final PlacedOrder placed;
    try {
      placed = await _repository.placeOrder(context: context, request: request);
    } catch (e) {
      if (isClosed) return;
      emit(PlaceOrderFailure(e.toString()));
      return;
    }
    if (isClosed) return;
    if (!request.requiresPayment) {
      emit(PlaceOrderSuccess(placed.orderId));
      return;
    }
    emit(PlaceOrderAwaitingPayment(placed.orderId));
    if (!context.mounted) return;
    final PaymentResult result = await _paymentService.processPayment(
      context: context,
      paymentMethod: request.paymentMethod,
      paymentData: PaymentData(
        orderId: placed.orderId,
        paymentMethod: request.paymentMethod,
        amount: request.finalTotal,
        config: paymentConfig,
      ),
    );
    if (isClosed) return;
    await _finish(
      context: context,
      orderId: placed.orderId,
      paymentMethod: request.paymentMethod,
      result: result,
    );
  }
  Future<void> _finish({
    required BuildContext context,
    required String orderId,
    required String paymentMethod,
    required PaymentResult result,
  }) async {
    final String? transactionId = result.transactionId;
    if (result.shouldShowOrderPlaced &&
        transactionId != null &&
        transactionId.isNotEmpty) {
      try {
        await _repository.addTransaction(
          context: context,
          orderId: orderId,
          transactionId: transactionId,
          paymentMethod: paymentMethod,
        );
      } catch (e) {
        if (isClosed) return;
        emit(PlaceOrderUnresolved(orderId, message: e.toString()));
        return;
      }
      if (isClosed) return;
    }
    if (result.shouldCancelOrder) {
      try {
        await _repository.deleteAwaitingOrder(
          context: context,
          orderId: orderId,
        );
      } catch (_) {
      }
      if (isClosed) return;
      emit(PlaceOrderFailure(result.message ?? ""));
      return;
    }
    if (result.shouldShowOrderPlaced) {
      emit(PlaceOrderSuccess(orderId, message: result.message));
      return;
    }
    if (result.status == PaymentStatus.handledByScreen) {
      emit(PlaceOrderHandledByGateway(orderId));
      return;
    }
    emit(PlaceOrderUnresolved(orderId, message: result.message));
  }
  void reset() {
    if (isClosed) return;
    emit(const PlaceOrderInitial());
  }
}
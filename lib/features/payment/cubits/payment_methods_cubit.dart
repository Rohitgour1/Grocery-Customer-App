import 'package:flutter_bloc/flutter_bloc.dart' show Cubit;
import 'package:project/features/payment/repositories/payment_methods_repository.dart';
import 'package:project/helper/utils/generalImports.dart';

sealed class PaymentMethodsState {
  const PaymentMethodsState();

  /// The admin's payment configuration, or null until it has loaded.
  ///
  /// Exposed off the base class so widgets that only draw the gateway list do
  /// not have to switch on the state: no config means no gateways to draw,
  /// which is the same widget in every state but success.
  PaymentMethodsData? get data => switch (this) {
    PaymentMethodsSuccess(:final PaymentMethods methods) => methods.data,
    _ => null,
  };
}

final class PaymentMethodsInitial extends PaymentMethodsState {
  const PaymentMethodsInitial();
}

final class PaymentMethodsProgress extends PaymentMethodsState {
  const PaymentMethodsProgress();
}

final class PaymentMethodsSuccess extends PaymentMethodsState {
  const PaymentMethodsSuccess(this.methods, {this.selectedMethod = ""});

  final PaymentMethods methods;

  /// The gateway the user picked, empty until they pick one. Held in the
  /// success state rather than beside it so "a method is selected" cannot be
  /// true while the methods themselves are still loading — one of the
  /// combinations the old four-flag provider allowed.
  final String selectedMethod;

  PaymentMethodsSuccess copyWith({String? selectedMethod}) =>
      PaymentMethodsSuccess(
        methods,
        selectedMethod: selectedMethod ?? this.selectedMethod,
      );
}

final class PaymentMethodsFailure extends PaymentMethodsState {
  const PaymentMethodsFailure(this.errorMessage);

  final String errorMessage;
}

/// The admin's payment configuration and the user's choice within it.
///
/// Port of `PaymentMethodsProvider`. Two behaviour changes, both deliberate:
/// a failed load now carries the server's message instead of a stale field,
/// and it no longer shows a snackbar from inside the state layer — the widget
/// decides whether a failure is worth interrupting the user for.
class PaymentMethodsCubit extends Cubit<PaymentMethodsState> {
  PaymentMethodsCubit(this._repository) : super(const PaymentMethodsInitial());

  final PaymentMethodsRepository _repository;

  Future<void> getPaymentMethods({required BuildContext context}) async {
    emit(const PaymentMethodsProgress());
    try {
      final PaymentMethods methods = await _repository.getPaymentMethods(
        context: context,
      );
      if (isClosed) return;
      emit(PaymentMethodsSuccess(methods));
    } catch (e) {
      if (isClosed) return;
      emit(PaymentMethodsFailure(e.toString()));
    }
  }

  /// Ignored unless the methods have loaded — there is nothing to select from
  /// otherwise, and the old provider would happily hold a selection made
  /// against a list that later failed to load.
  void selectPaymentMethod(String method) {
    final PaymentMethodsState current = state;
    if (current is! PaymentMethodsSuccess) return;
    emit(current.copyWith(selectedMethod: method));
  }
}

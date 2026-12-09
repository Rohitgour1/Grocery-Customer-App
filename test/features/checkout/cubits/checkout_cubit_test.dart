import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:project/features/checkout/cubits/checkout_cubit.dart';
import 'package:project/features/checkout/cubits/checkout_state.dart';
import 'package:project/features/checkout/models/place_order_request.dart';
import 'package:project/features/checkout/repositories/checkout_repository.dart';

/// The repository is never exercised here — every method under test is
/// context-free and touches no network. It exists only to satisfy the
/// constructor, which is the seam that makes these tests possible at all.
class MockCheckoutRepository extends Mock implements CheckoutRepository {}

CheckoutCubit _cubit() => CheckoutCubit(MockCheckoutRepository());

void main() {
  group('CheckoutCubit — context-free state transitions', () {
    blocTest<CheckoutCubit, CheckoutState>(
      'setUseWallet flips the flag on the loaded data',
      build: _cubit,
      seed: () => const CheckoutSuccess(
        CheckoutData(orderTotal: 500, walletBalance: 200),
      ),
      act: (cubit) => cubit.setUseWallet(true),
      expect: () => [
        isA<CheckoutSuccess>().having(
          (s) => s.data.usedWallet,
          'usedWallet',
          isTrue,
        ),
      ],
    );

    blocTest<CheckoutCubit, CheckoutState>(
      'toggling the wallet on and back off leaves the totals untouched',
      build: _cubit,
      seed: () => const CheckoutSuccess(
        CheckoutData(orderTotal: 500, walletBalance: 200),
      ),
      act: (cubit) => cubit
        ..setUseWallet(true)
        ..setUseWallet(false),
      // The provider subtracted the wallet out of orderTotal and added it back
      // on untoggle, so a recalculation landing mid-toggle did its arithmetic
      // against a total that no longer existed. Deriving it means the round
      // trip cannot leave a residue.
      expect: () => [
        isA<CheckoutSuccess>().having((s) => s.data.orderTotal, 'orderTotal', 500),
        isA<CheckoutSuccess>()
            .having((s) => s.data.orderTotal, 'orderTotal', 500)
            .having((s) => s.data.walletUsedAmount, 'walletUsedAmount', 0.0),
      ],
    );

    blocTest<CheckoutCubit, CheckoutState>(
      'setOrderNote stores the note without disturbing anything else',
      build: _cubit,
      seed: () => const CheckoutSuccess(CheckoutData(orderTotal: 500)),
      act: (cubit) => cubit.setOrderNote('Leave at the gate'),
      expect: () => [
        isA<CheckoutSuccess>()
            .having((s) => s.data.orderNote, 'orderNote', 'Leave at the gate')
            .having((s) => s.data.orderTotal, 'orderTotal', 500),
      ],
    );

    blocTest<CheckoutCubit, CheckoutState>(
      'setSelectedDate resets the slot and clears the remembered free-delivery flag',
      build: _cubit,
      seed: () => const CheckoutSuccess(
        CheckoutData(selectedTime: 3, previousIsFreeDelivery: '1'),
      ),
      act: (cubit) => cubit.setSelectedDate(index: 2, date: '15-8-2026'),
      // Clearing the flag is what forces the next slot tap to reprice — the
      // first slot of a new day may charge differently.
      expect: () => [
        isA<CheckoutSuccess>()
            .having((s) => s.data.selectedDateId, 'selectedDateId', 2)
            .having((s) => s.data.selectedDate, 'selectedDate', '15-8-2026')
            .having((s) => s.data.selectedTime, 'selectedTime', 0)
            .having(
              (s) => s.data.previousIsFreeDelivery,
              'previousIsFreeDelivery',
              isNull,
            ),
      ],
    );
  });

  group('CheckoutData.walletUsedAmount — rounding', () {
    test('floors a balance-limited amount instead of rounding to nearest', () {
      // A balance of 8286.3666972478 sent as 8286.37 is three tenths of a paisa
      // more than the account holds, and the server answers "Insufficient
      // wallet balance". Partial wallet payment failed on every balance
      // carrying more than two decimals, which is every balance the server
      // produces.
      const data = CheckoutData(
        usedWallet: true,
        walletBalance: 8286.3666972478,
        orderTotal: 10000,
      );

      expect(data.walletUsedAmount, 8286.36);
      expect(data.walletUsedAmount, lessThanOrEqualTo(data.walletBalance));
    });

    test('caps at the order total when the wallet covers it outright', () {
      // Not floored here: the cap is a figure the server itself sent, and
      // shaving a paisa off would leave a crumb for the gateway to charge.
      const data = CheckoutData(
        usedWallet: true,
        walletBalance: 5000,
        orderTotal: 499.99,
      );

      expect(data.walletUsedAmount, 499.99);
      expect(data.payableAmount, 0);
      expect(data.isFullWalletPayment, isTrue);
    });

    test('contributes nothing while the toggle is off', () {
      const data = CheckoutData(
        usedWallet: false,
        walletBalance: 5000,
        orderTotal: 500,
      );

      expect(data.walletUsedAmount, 0.0);
      expect(data.payableAmount, 500);
      expect(data.isFullWalletPayment, isFalse);
    });
  });

  group('CheckoutCubit.buildRequest', () {
    test('forces the method to Wallet when the wallet covers the order', () {
      final cubit = _cubit()
        ..emit(
          const CheckoutSuccess(
            CheckoutData(
              usedWallet: true,
              walletBalance: 1000,
              orderTotal: 500,
              isDoorstepDelivery: false,
            ),
          ),
        );

      final PlaceOrderRequest request = cubit.buildRequest(
        paymentMethod: 'Stripe',
        prescriptionGroups: const [],
      );

      expect(request.paymentMethod, 'Wallet');
      expect(request.finalTotal, 0);
      expect(request.walletUsedAmount, 500);
    });

    test('keeps the chosen gateway when the wallet only covers part', () {
      final cubit = _cubit()
        ..emit(
          const CheckoutSuccess(
            CheckoutData(
              usedWallet: true,
              walletBalance: 200,
              orderTotal: 500,
              isDoorstepDelivery: false,
            ),
          ),
        );

      final PlaceOrderRequest request = cubit.buildRequest(
        paymentMethod: 'Stripe',
        prescriptionGroups: const [],
      );

      expect(request.paymentMethod, 'Stripe');
      expect(request.finalTotal, 300);
      expect(request.walletUsedAmount, 200);
    });

    test('omits the address on a self-pickup order', () {
      final cubit = _cubit()
        ..emit(const CheckoutSuccess(CheckoutData(isDoorstepDelivery: false)));

      final PlaceOrderRequest request = cubit.buildRequest(
        paymentMethod: 'COD',
        prescriptionGroups: const [],
      );

      expect(request.addressId, isNull);
      expect(request.deliveryTime, isNull);
    });
  });
}

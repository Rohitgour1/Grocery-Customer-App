import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

void main() {
  testWidgets(
    'an emptied cart drops the applied promo without asking the server',
    (WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        Builder(
          builder: (BuildContext c) {
            context = c;
            return const SizedBox();
          },
        ),
      );

      Constant.isPromoCodeApplied = true;
      Constant.selectedCoupon = 'code100';
      Constant.discount = 10;
      Constant.discountedAmount = 3333212;
      Constant.selectedPromoCodeId = '19';

      final PromoCodeValidateProvider provider = PromoCodeValidateProvider();
      await provider.revalidateAppliedPromoCode(context: context, total: 0);

      expect(Constant.isPromoCodeApplied, isFalse);
      expect(Constant.selectedCoupon, '');
      expect(Constant.discount, 0);
      expect(Constant.discountedAmount, 0);
      expect(Constant.selectedPromoCodeId, '0');
      // `loading` or `error` here would mean promo_code/validate was called.
      expect(provider.promoCodeValidateState, PromoCodeValidateState.initial);
    },
  );
}

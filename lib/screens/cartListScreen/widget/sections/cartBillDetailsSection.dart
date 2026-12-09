import 'package:project/helper/utils/generalImports.dart';

/// Cart — "Bill Details" card (Figma node 218:4763).
///
/// Amount rows split by hairlines, the final total in bold, and the primary
/// checkout button. [onCheckout] carries the screen's existing guards (the
/// pharmacy prescription gate and the sold-out check).
class CartBillDetailsSection extends StatelessWidget {
  /// Cart subtotal before any coupon.
  final double subTotal;

  final VoidCallback onCheckout;

  const CartBillDetailsSection({
    super.key,
    required this.subTotal,
    required this.onCheckout,
  });

  Widget _amountRow(
    BuildContext context, {
    required String label,
    required String amount,
    bool prominent = false,
  }) {
    final TextStyle style =
        (prominent ? AppTypography.titleSmall : AppTypography.labelLarge)
            .copyWith(color: context.colors.foregroundPrimary);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(
          child: CustomTextLabel(
            text: label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        CustomTextLabel(text: amount, style: style),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PromoCodeValidateProvider>(
      builder: (context, _, __) {
        final bool applied = Constant.isPromoCodeApplied;
        final double total = applied ? Constant.discountedAmount : subTotal;

        return CartSectionCard(
          titleJsonKey: billDetailsLabel,
          children: [
            CartSectionCard.dashedDivider(context),
            _amountRow(
              context,
              label: getTranslatedValue(context, totalAmountLabel),
              amount: subTotal.toString().currency,
            ),
            if (applied)
              _amountRow(
                context,
                label: getTranslatedValue(context, discountLabel),
                amount: "-${Constant.discount.toString().currency}",
              ),
            CartSectionCard.dashedDivider(context),
            _amountRow(
              context,
              label: getTranslatedValue(context, totalAmountLabel),
              amount: total.toString().currency,
              prominent: true,
            ),
            PrimaryButton(
              jsonKey: Constant.session.isUserLoggedIn()
                  ? proceedToCheckoutLabel
                  : loginToCheckoutLabel,
              onTap: onCheckout,
            ),
          ],
        );
      },
    );
  }
}

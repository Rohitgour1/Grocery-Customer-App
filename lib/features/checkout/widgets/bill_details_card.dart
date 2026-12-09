import 'package:project/features/checkout/cubits/checkout_state.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/additionalCharges.dart';

/// The order's money, itemised. Figma `256:7821`.
///
/// Replaces `deliveryChargesWidget.dart`, which hid the same rows behind a
/// collapsed bar and a modal sheet. The figures are on the page now, because
/// the total is the one thing a customer checks before paying.
///
/// Every row here is read off [CheckoutData]; nothing is computed twice. The
/// wallet row in particular shows `walletUsedAmount`, which is derived from the
/// balance and the order total rather than subtracted from a running total, so
/// what is drawn and what is charged cannot disagree.
class BillDetailsCard extends StatefulWidget {
  const BillDetailsCard({super.key, required this.data});

  final CheckoutData data;

  @override
  State<BillDetailsCard> createState() => _BillDetailsCardState();
}

class _BillDetailsCardState extends State<BillDetailsCard> {
  bool _additionalExpanded = false;

  CheckoutData get _data => widget.data;

  double get _savedAmount =>
      double.tryParse(_data.deliveryChargeData?.savedAmount ?? "0") ?? 0.0;

  double get _additionalTotal => _data.additionalCharges.fold<double>(
    0.0,
    (double sum, AdditionalCharges c) =>
        sum + (double.tryParse(c.amount ?? "0") ?? 0.0),
  );

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: <Widget>[
          CustomTextLabel(
            jsonKey: billDetailsLabel,
            style: AppTypography.titleMedium.copyWith(
              color: colors.foregroundPrimary,
            ),
          ),
          // Dashed, as in `338:9157` — a solid rule reads as a hard edge inside
          // a card whose own corners are soft.
          DashedDivider(color: colors.borderSubtle, dashWidth: 11, dashGap: 11),
          _BillRow(labelKey: subtotalLabel, amount: _data.subTotal),

          // Self-pickup has nothing to deliver, so the row is absent rather
          // than showing a zero the customer has to reason about.
          if (_data.isDoorstepDelivery)
            _BillRow(
              labelKey: deliveryChargeLabel,
              amount: _data.deliveryCharge,
              sign: _AmountSign.plus,
              // Underlined because it opens the per-seller breakdown: one cart
              // can span sellers, each charging its own delivery.
              onTapDown: _data.sellerWiseDeliveryCharges.isEmpty
                  ? null
                  : _showSellerBreakdown,
            ),

          if (_data.additionalCharges.isNotEmpty) ...<Widget>[
            _BillRow(
              labelKey: additionalChargesLabel,
              amount: _additionalTotal,
              sign: _AmountSign.plus,
              trailingLabelIcon: _additionalExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              onTap: () =>
                  setState(() => _additionalExpanded = !_additionalExpanded),
            ),
            if (_additionalExpanded) _buildAdditionalBreakdown(context),
          ],

          if (_data.usedWallet && _data.walletUsedAmount > 0)
            _BillRow(
              labelKey: walletLabel,
              amount: _data.walletUsedAmount,
              sign: _AmountSign.minus,
              amountColor: colors.brandForegroundDefault,
            ),

          if (Constant.isPromoCodeApplied)
            _BillRow(
              label:
                  "${getTranslatedValue(context, discountLabel)}"
                  " (${Constant.selectedCoupon})",
              amount:
                  double.tryParse(
                    _data.deliveryChargeData?.promocodeDetails?.discount
                            .toString() ??
                        "0",
                  ) ??
                  0.0,
              sign: _AmountSign.minus,
              amountColor: colors.brandForegroundDefault,
            ),

          // Dashed, as in `338:9157` — a solid rule reads as a hard edge inside
          // a card whose own corners are soft.
          DashedDivider(color: colors.borderSubtle, dashWidth: 11, dashGap: 11),

          // What the customer actually pays now. With the wallet on, that is
          // less than the order total, and the wallet row above accounts for
          // the difference.
          _BillRow(
            labelKey: totalAmountLabel,
            amount: _data.payableAmount,
            isTotal: true,
          ),

          // Below the total and unsigned, because it is not one of the terms
          // above it. `sub_total` already holds discounted prices, so the
          // server's `total_amount` excludes `saved_amount` — it is the gap
          // between MRP and what is being charged. Drawn as `- 79,100` in the
          // arithmetic column it claimed a deduction that never happened, and
          // made a correct total read as broken (3,337,909 + 26 = 3,337,935,
          // with the 79,100 nowhere in it).
          if (_savedAmount > 0)
            _BillRow(
              labelKey: youSavedLabel,
              amount: _savedAmount,
              amountColor: colors.brandForegroundDefault,
            ),
        ],
      ),
    );
  }

  /// One cart can span several sellers, each with its own delivery charge and
  /// its own refund policy. The summed figure alone cannot show that.
  Future<void> _showSellerBreakdown(TapDownDetails details) async {
    final KigenColors colors = context.colors;
    final bool isRefundable = _data.isDeliveryChargeRefundable == "1";

    await showMenu<void>(
      context: context,
      color: colors.surfaceDefault,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      position: RelativeRect.fromLTRB(
        details.globalPosition.dx,
        details.globalPosition.dy - 60,
        details.globalPosition.dx,
        details.globalPosition.dy,
      ),
      items: <PopupMenuEntry<void>>[
        PopupMenuItem<void>(
          enabled: false,
          child: CustomTextLabel(
            jsonKey: sellerWiseDeliveryChargesDetailsLabel,
            style: AppTypography.bodySmall.copyWith(
              color: colors.foregroundTertiary,
            ),
          ),
        ),
        for (final SellersInfo seller in _data.sellerWiseDeliveryCharges)
          PopupMenuItem<void>(
            enabled: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: <Widget>[
                CustomTextLabel(
                  text: seller.sellerName?.toString() ?? "",
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.foregroundPrimary,
                  ),
                ),
                CustomTextLabel(
                  text: seller.deliveryCharge.toString().currency,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.foregroundSecondary,
                  ),
                ),
                CustomTextLabel(
                  jsonKey: isRefundable ? refundableLabel : notRefundableLabel,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.foregroundTertiary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAdditionalBreakdown(BuildContext context) {
    final KigenColors colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: <Widget>[
          for (final AdditionalCharges charge in _data.additionalCharges)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: <Widget>[
                Row(
                  spacing: 8,
                  children: <Widget>[
                    Expanded(
                      child: CustomTextLabel(
                        // The title is a server-side label key, so it goes
                        // through the translation lookup like any other.
                        jsonKey: charge.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.foregroundSecondary,
                        ),
                      ),
                    ),
                    CustomTextLabel(
                      text: charge.amount.toString().currency,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.foregroundPrimary,
                      ),
                    ),
                  ],
                ),
                // On its own line, full width. This is a sentence, not a chip —
                // "Refundable: This amount will be returned if the order is
                // cancelled..." — and sharing the row with the title and the
                // amount overflowed it by 300pt and squeezed the title to
                // nothing. The seller breakdown above already stacks it.
                CustomTextLabel(
                  jsonKey: (charge.isRefundable ?? false)
                      ? refundableLabel
                      : notRefundableLabel,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.foregroundTertiary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Whether the row adds to the bill, takes off it, or is the bill.
enum _AmountSign { none, plus, minus }

/// One `label ......... amount` line.
class _BillRow extends StatelessWidget {
  const _BillRow({
    this.labelKey,
    this.label,
    required this.amount,
    this.sign = _AmountSign.none,
    this.amountColor,
    this.isTotal = false,
    this.onTap,
    this.onTapDown,
    this.trailingLabelIcon,
  }) : assert(
         labelKey != null || label != null,
         '_BillRow needs either a labelKey or a label',
       );

  final String? labelKey;
  final String? label;
  final double amount;
  final _AmountSign sign;
  final Color? amountColor;

  /// The final line: bold on both sides, no sign.
  final bool isTotal;

  final VoidCallback? onTap;
  final ValueChanged<TapDownDetails>? onTapDown;
  final IconData? trailingLabelIcon;

  bool get _isInteractive => onTap != null || onTapDown != null;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;
    final TextStyle base = isTotal
        ? AppTypography.titleSmall
        : AppTypography.labelLarge;

    final String prefix = switch (sign) {
      _AmountSign.plus => "+",
      _AmountSign.minus => "-",
      _AmountSign.none => "",
    };

    return Row(
      spacing: 8,
      children: <Widget>[
        // Expanded, and no Spacer beside it. Flexible is a loose fit: it gave
        // its share of the free space back, and with the Row starting at the
        // leading edge that space landed *after* the amount — so a short label
        // ("Subtotal") pushed its figure ~75pt in from the right while a long
        // one ("Delivery Charge") sat flush, and the column stopped lining up.
        // One tight child that eats the slack keeps every amount on the edge.
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            onTapDown: onTapDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: <Widget>[
                Flexible(
                  child: CustomTextLabel(
                    text: label,
                    jsonKey: label == null ? labelKey : null,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: base.copyWith(
                      color: colors.foregroundPrimary,
                      // Dotted underline marks the rows that open a breakdown,
                      // matching how the app already flags them elsewhere.
                      decoration: _isInteractive
                          ? TextDecoration.underline
                          : null,
                      decorationStyle: TextDecorationStyle.dotted,
                      decorationColor: colors.foregroundPrimary,
                    ),
                  ),
                ),
                if (trailingLabelIcon != null)
                  Icon(
                    trailingLabelIcon,
                    size: 18,
                    color: colors.foregroundPrimary,
                  ),
              ],
            ),
          ),
        ),
        CustomTextLabel(
          // `.currency` applies the admin's symbol and decimal rules; only the
          // sign is prefixed by hand.
          text: "$prefix${amount.toString().currency}",
          maxLines: 1,
          style: base.copyWith(color: amountColor ?? colors.foregroundPrimary),
        ),
      ],
    );
  }
}

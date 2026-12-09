import 'package:project/helper/utils/generalImports.dart';

/// Checkout's payment picker.
///
/// Figma `1572:6929` is the ordinary layout: the enabled gateways two to a row,
/// an `Or`, then cash on delivery across the bottom. `1572:6730` is the special
/// case — with a single gateway switched on there is no grid worth drawing, so
/// the card collapses to the only question left, pay now or pay on delivery.
///
/// Replaces the flat list [PaymentMethodsWidget] draws, which put cash in the
/// same column as the nine gateways and left the user scanning ten equal rows.
/// That widget is not changed: the wallet and subscription screens still use it,
/// and this layout is checkout's alone until those move too.
class ChoosePaymentCard extends StatelessWidget {
  const ChoosePaymentCard({
    super.key,
    required this.gateways,
    required this.cashOption,
    required this.selectedMethod,
    required this.onSelected,
    this.enabled = true,
  });

  /// Everything chargeable now, in display order. Cash on delivery is not in
  /// here — it comes in as [cashOption], because the design gives it its own
  /// place below the divider rather than a cell in the grid.
  final List<PaymentMethodOption> gateways;

  /// Cash on delivery, or null when the cart or the admin disallows it. Already
  /// worded for the fulfilment mode — "Pay On Pickup" on a self-pickup order.
  final PaymentMethodOption? cashOption;

  /// The chosen [PaymentMethodOption.id], empty for no choice yet.
  final String selectedMethod;

  final ValueChanged<String> onSelected;

  /// False while a payment is being processed. The order has already been
  /// placed against the current method by then, so the choice must freeze.
  final bool enabled;

  /// The two-button form, which needs exactly one gateway to stand behind
  /// `Pay Now` and a cash option to stand opposite it.
  ///
  /// With two or more gateways `Pay Now` would have to ask a second question,
  /// which is what the grid is for; with none there is nothing to pay now with.
  bool get _isSingleGateway => gateways.length == 1 && cashOption != null;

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
            jsonKey: choosePaymentLabel,
            style: AppTypography.titleMedium.copyWith(
              color: colors.foregroundPrimary,
            ),
          ),
          if (_isSingleGateway)
            _modeButtons()
          else
            ..._methods(context, colors),
        ],
      ),
    );
  }

  /// Figma `1572:6730`. Each button is a method, not a mode — `Pay Now` is the
  /// one enabled gateway wearing a card glyph instead of its own mark, which is
  /// what the design shows.
  Widget _modeButtons() {
    final PaymentMethodOption gateway = gateways.first;
    final PaymentMethodOption cash = cashOption!;

    return Row(
      spacing: 12,
      children: <Widget>[
        Expanded(
          child: _ModeButton(
            icon: AppAssets.cardPosIcon,
            labelKey: payNowLabel,
            isSelected: selectedMethod == gateway.id,
            onTap: enabled ? () => onSelected(gateway.id) : null,
          ),
        ),
        Expanded(
          child: _ModeButton(
            icon: AppAssets.moneysIcon,
            labelKey: cash.labelKey,
            isSelected: selectedMethod == cash.id,
            onTap: enabled ? () => onSelected(cash.id) : null,
          ),
        ),
      ],
    );
  }

  /// Figma `1572:6929`: the grid, the divider, and cash under it. Any part with
  /// nothing to show drops out, so a cash-only cart is one row and no divider.
  List<Widget> _methods(BuildContext context, KigenColors colors) {
    final PaymentMethodOption? cash = cashOption;

    return <Widget>[
      if (gateways.isNotEmpty) _gatewayGrid(colors),
      if (gateways.isNotEmpty && cash != null) _orDivider(context, colors),
      if (cash != null)
        PaymentOptionRow(
          icon: cash.icon,
          labelKey: cash.labelKey,
          tintIcon: cash.tintIcon,
          isSelected: selectedMethod == cash.id,
          onTap: enabled ? () => onSelected(cash.id) : null,
        ),
    ];
  }

  /// Two per row, laid out by hand rather than with a [GridView].
  ///
  /// The card sits inside the screen's scrolling list, so a grid here would
  /// need shrink-wrapping and its own physics disabled to avoid nesting two
  /// scrollables — more machinery than pairing the list off costs.
  Widget _gatewayGrid(KigenColors colors) {
    final List<Widget> rows = <Widget>[];

    for (int i = 0; i < gateways.length; i += 2) {
      final PaymentMethodOption left = gateways[i];
      final PaymentMethodOption? right = i + 1 < gateways.length
          ? gateways[i + 1]
          : null;

      rows.add(
        Row(
          spacing: 12,
          children: <Widget>[
            Expanded(child: _gatewayCell(colors, left)),
            // An odd count leaves the last cell half-width rather than
            // stretching it, so the column edge stays where the eye expects it.
            Expanded(
              child: right == null
                  ? const SizedBox.shrink()
                  : _gatewayCell(colors, right),
            ),
          ],
        ),
      );
    }

    return Column(mainAxisSize: MainAxisSize.min, spacing: 12, children: rows);
  }

  Widget _gatewayCell(KigenColors colors, PaymentMethodOption method) {
    final bool isSelected = selectedMethod == method.id;

    return InkWell(
      onTap: enabled ? () => onSelected(method.id) : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        // Tighter than the design's 16/12 with a 12 gap. Figma draws this on a
        // 390pt screen, where that leaves 59pt for the name; on a 360pt one it
        // leaves 44, and "Razorpay" needs about 54 — every gateway with a long
        // name truncated to a letter and an ellipsis. Trimming the padding and
        // the gap buys back the 16pt that keeps the names whole, and the cell
        // still stands 48 tall.
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surfaceDefault,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.brandBorderDefault : colors.borderSubtle,
          ),
        ),
        child: Row(
          spacing: 8,
          children: <Widget>[
            PaymentMarkIcon(icon: method.icon, tintIcon: method.tintIcon),
            Expanded(
              child: CustomTextLabel(
                jsonKey: method.labelKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // A step down from the full-width rows: half the width has to
                // hold an icon, a name and a radio, and the design drops to 12
                // rather than let the name truncate.
                style: AppTypography.labelMedium.copyWith(
                  color: colors.foregroundPrimary,
                ),
              ),
            ),
            SizedBox.square(
              dimension: 18,
              child: CustomRadio<bool>(
                value: true,
                groupValue: isSelected,
                activeColor: colors.brandBackgroundDefault,
                inactiveColor: colors.foregroundSecondary,
                // The cell is the tap target; the radio only mirrors state.
                onChanged: enabled ? (_) => onSelected(method.id) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The same fading rule the login screen draws under "Or Continue With" —
  /// solid where it meets the word, gone by the card's edge. A flat [Divider]
  /// here would be the only hard line on a screen built out of soft cards.
  Widget _orDivider(BuildContext context, KigenColors colors) {
    return gradientDividerWidget(
      context,
      jsonKey: orLabel,
      textStyle: AppTypography.labelLarge.copyWith(
        color: colors.foregroundPrimary,
      ),
    );
  }
}

/// One of the two buttons in the single-gateway form. No radio: the design
/// carries the choice on the border alone.
class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.icon,
    required this.labelKey,
    required this.isSelected,
    this.onTap,
  });

  final String icon;
  final String labelKey;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surfaceDefault,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.brandBorderDefault : colors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: <Widget>[
            defaultImg(
              image: icon,
              height: 24,
              width: 24,
              iconColor: colors.foregroundPrimary,
              requiredRTL: false,
            ),
            Flexible(
              child: CustomTextLabel(
                jsonKey: labelKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMedium.copyWith(
                  color: colors.foregroundPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

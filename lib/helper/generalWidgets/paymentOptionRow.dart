import 'package:project/helper/utils/generalImports.dart';

/// One selectable payment row: icon, label, radio.
///
/// Figma `1572:6848`. Deliberately global rather than checkout-local, because
/// the same row serves three different lists — the Pay Now / Pay On Delivery
/// choice, the gateway list under it, and the wallet and subscription screens'
/// own gateway lists. One row means one place to restyle.
///
/// Holds no state and reads no provider: whether it is selected and what
/// happens on tap are both the caller's business.
class PaymentOptionRow extends StatelessWidget {
  const PaymentOptionRow({
    super.key,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.labelKey,
    this.label,
    this.tintIcon = false,
  });

  /// Asset name for the leading mark.
  final String icon;

  /// Brand marks are multi-coloured and must not be tinted. Set this only for
  /// monochrome glyphs — Stripe's and cash-on-delivery's, which would otherwise
  /// disappear against a dark background.
  final bool tintIcon;

  /// Translation key, or [label] for text that is already resolved.
  final String? labelKey;
  final String? label;

  final bool isSelected;

  /// Null disables the row — used while a payment is already being processed,
  /// so the user cannot switch method mid-flight.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surfaceDefault,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.brandBorderDefault : colors.borderSubtle,
          ),
        ),
        child: Row(
          spacing: 16,
          children: <Widget>[
            PaymentMarkIcon(icon: icon, tintIcon: tintIcon),
            Expanded(
              child: CustomTextLabel(
                jsonKey: labelKey,
                text: label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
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
                // The row is the tap target; the radio only mirrors state.
                onChanged: onTap == null ? null : (_) => onTap!(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A gateway's brand mark, boxed to 24pt however the file is drawn.
///
/// The marks are not icons: they are wordmarks exported onto 1024×512 canvases,
/// and three of them (`ic_paypal`, `ic_stripe`, `ic_razorpay`) carry no
/// `viewBox` at all. Without one there is no coordinate system to fit into, so
/// passing width and height to [defaultImg] sized the box but did not scale what
/// was painted in it — the marks drew past their box and ate the label beside
/// them, which is why the payment grid showed "P…" instead of "PayPal".
///
/// [FittedBox] scales the painted result rather than the box, so it holds
/// whether or not the file declares a `viewBox`. Fixing the exports would be the
/// better cure; this keeps the layout honest until they are re-cut.
class PaymentMarkIcon extends StatelessWidget {
  const PaymentMarkIcon({
    super.key,
    required this.icon,
    this.tintIcon = false,
    this.size = 24,
  });

  final String icon;

  /// See [PaymentOptionRow.tintIcon] — only the monochrome marks.
  final bool tintIcon;

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: FittedBox(
        fit: BoxFit.contain,
        // No width or height on the image itself: FittedBox needs the drawing's
        // own size to scale from, and giving it one here would re-introduce the
        // box that does not constrain.
        child: defaultImg(
          image: icon,
          iconColor: tintIcon ? context.colors.foregroundPrimary : null,
          requiredRTL: false,
        ),
      ),
    );
  }
}

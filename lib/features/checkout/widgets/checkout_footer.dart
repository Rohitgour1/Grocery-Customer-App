import 'package:project/helper/utils/generalImports.dart';

/// The pinned pay bar. Figma `256:8661` — Item Details `256:8668` on the left,
/// the primary action `256:8663` on the right.
///
/// Replaces the inline total bar plus `placeOrderButtonWidget.dart`. That widget
/// held a `Razorpay` instance, a `PaystackPlugin`, three SDK listeners and a
/// 290-line gateway `if`/`else` chain inside a button — none of which is a
/// button's job. All of it now lives behind the payment handlers, so this is a
/// caption, an amount and a tap.
class CheckoutFooter extends StatelessWidget {
  const CheckoutFooter({
    super.key,
    required this.amount,
    required this.onAction,
    this.caption,
    this.captionKey,
    this.paymentIcon,
    this.tintPaymentIcon = true,
    this.actionLabelKey = placeOrderLabel,
    this.enabled = true,
    this.isLoading = false,
  });

  /// What the customer pays now — the payable amount, wallet already taken off.
  final double amount;

  final VoidCallback onAction;

  /// Composed caption, e.g. "Pay via Stripe". Wins over [captionKey].
  final String? caption;

  /// Translation key for a plain caption. Falls back to the total when neither
  /// is given, which is what a self-pickup or full-wallet order shows.
  final String? captionKey;

  /// The selected gateway's mark. Falls back to the cash glyph, which is what
  /// a full-wallet or cash order settles as.
  final String? paymentIcon;

  /// True for the monochrome marks — the wallet, the banknotes, Stripe's
  /// wordmark — which need the theme's foreground colour to stay legible in
  /// dark mode. False for the full-colour brand logos, which must not be
  /// repainted. Defaults true because the fallback mark is monochrome.
  final bool tintPaymentIcon;

  final String actionLabelKey;

  /// False when the order cannot be placed yet — no address, an undeliverable
  /// one, no payment method chosen.
  final bool enabled;

  /// An order is being placed or a gateway leg is in flight.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return Container(
      color: colors.surfaceDefault,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 16,
            children: <Widget>[
              Expanded(
                child: Row(
                  spacing: 12,
                  children: <Widget>[
                    Container(
                      height: 48,
                      width: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: PaymentMarkIcon(
                        icon: paymentIcon ?? AppAssets.moneysIcon,
                        tintIcon: tintPaymentIcon,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: <Widget>[
                          CustomTextLabel(
                            text: caption,
                            jsonKey: caption == null
                                ? (captionKey ?? totalLabel)
                                : null,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelLarge.copyWith(
                              color: colors.foregroundSecondary,
                            ),
                          ),
                          CustomTextLabel(
                            text: amount.toString().currency,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium.copyWith(
                              color: colors.foregroundPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PrimaryButton(
                  jsonKey: actionLabelKey,
                  onTap: onAction,
                  enabled: enabled,
                  isLoading: isLoading,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The caption for a given gateway — "Pay via Stripe".
  ///
  /// Composed here rather than formatted from one key because gateway names are
  /// brand names and are never translated, so only the prefix goes through the
  /// lookup.
  static String payViaCaption(BuildContext context, String methodLabelKey) =>
      "${getTranslatedValue(context, payViaLabel)} "
      "${getTranslatedValue(context, methodLabelKey)}";
}

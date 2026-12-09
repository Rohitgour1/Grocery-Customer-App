import 'package:project/helper/utils/generalImports.dart';

/// Pay part or all of the order from the wallet balance.
///
/// Figma `627:7255`, with `627:7386` for the empty wallet. Replaces the inline
/// wallet `Row` on the old checkout screen and adds the state that row had no
/// answer for: a balance too small to cover the order, which now offers a
/// top-up.
///
/// Two forms, decided by [_isEmpty] alone:
///
/// - money in the wallet — "Available balance", a checkbox, and a dashed
///   `Add {shortfall} to Wallet` under it when the balance falls short;
/// - empty — "No balance", and the checkbox's place taken by an `Add Fund` pill.
///
/// The design's third state, "Insufficient balance" in error red, is not built.
/// See [noBalanceLabel].
///
/// The checkbox and the top-up are **not alternatives**, which is the whole
/// point of the card. They answer two different intents against the same short
/// balance: spend what is there and put the rest on a gateway, or top the
/// wallet up so it covers the order outright. The first build made them
/// mutually exclusive on `balance <= 0`, so a user with money in the wallet but
/// not enough of it was never offered the second.
///
/// Ticking this does not move any money here — it flips one flag on the
/// checkout state, and how much the wallet actually covers is derived from the
/// order total and the balance. See `CheckoutData.walletUsedAmount`.
class UseWalletCard extends StatelessWidget {
  const UseWalletCard({
    super.key,
    required this.balance,
    required this.orderTotal,
    required this.isUsed,
    required this.onChanged,
    required this.onAddFund,
    this.enabled = true,
  });

  /// The user's balance, as the server reported it — not reduced by the current
  /// order.
  final double balance;

  /// What the order costs before the wallet is applied. Only used to decide
  /// whether a top-up is worth offering and for how much.
  final double orderTotal;

  final bool isUsed;
  final ValueChanged<bool> onChanged;

  /// Opens the wallet top-up screen, carrying [_shortfall] as the amount to
  /// prefill.
  final ValueChanged<double> onAddFund;

  /// False while a payment is being processed.
  final bool enabled;

  /// Nothing to spend. The one state where the wallet cannot contribute at all,
  /// so it is the one that swaps the checkbox for a top-up.
  ///
  /// Any positive balance is spendable — whatever it does not cover goes on the
  /// gateway — so a short wallet is not a special state, and there is nothing
  /// here for the design's "insufficient balance" to mean.
  bool get _isEmpty => balance <= 0;

  /// What the wallet is short of paying the order outright.
  ///
  /// Rounded up to a whole currency unit: the raw figure carries the server's
  /// full precision (`8512.3666972478`), and a top-up button asking for
  /// `8512.3666972478` is not something a user can act on. Rounding *up* rather
  /// than to nearest is deliberate — rounding down would leave the wallet a
  /// fraction short of the total the button just promised to cover.
  double get _shortfall => (orderTotal - balance).ceilToDouble();

  /// A wallet that already covers the order has nothing to top up.
  bool get _canTopUp => _shortfall > 0;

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
            jsonKey: useWalletLabel,
            style: AppTypography.titleMedium.copyWith(
              color: colors.foregroundPrimary,
            ),
          ),
          Container(
            padding: const EdgeInsetsDirectional.only(
              start: 8,
              end: 12,
              top: 8,
              bottom: 8,
            ),
            decoration: BoxDecoration(
              color: colors.brandBackgroundSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              spacing: 12,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceDefault,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x0A000000),
                        offset: Offset(0, 12),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: defaultImg(
                    image: AppAssets.walletIcon,
                    height: 18,
                    width: 18,
                    iconColor: colors.brandForegroundDefault,
                    requiredRTL: false,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: <Widget>[
                      CustomTextLabel(
                        jsonKey: _isEmpty
                            ? noBalanceLabel
                            : availableBalanceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          // Muted rather than the design's error red. An empty
                          // wallet blocks nothing — the order still pays by
                          // gateway or cash — so colouring it as a failure
                          // spends attention the screen needs elsewhere.
                          color: _isEmpty
                              ? colors.foregroundTertiary
                              : colors.brandForegroundDefault,
                        ),
                      ),
                      CustomTextLabel(
                        // `.currency` is the app's formatter — it applies the
                        // admin's symbol and decimal rules, so the amount must
                        // not be concatenated by hand.
                        text: balance.toString().currency,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Bold 14 rather than the card's semibold 16 — the
                        // amount is the value here, the heading is the label.
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.foregroundPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                // An empty wallet has nothing to tick, so the checkbox gives its
                // place to the top-up rather than sitting there greyed out.
                if (_isEmpty)
                  _AddFundButton(
                    enabled: enabled,
                    onTap: () => onAddFund(_shortfall),
                  )
                else
                  SizedBox.square(
                    dimension: 24,
                    child: CustomCheckbox(
                      value: isUsed,
                      activeColor: colors.brandBackgroundDefault,
                      onChanged: enabled
                          ? (bool? value) => onChanged(value ?? false)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          // Only under a wallet that holds something. On an empty one the
          // pill in the row is already the top-up, and two of them would ask
          // the same question twice.
          if (!_isEmpty && _canTopUp)
            DashedActionButton(
              // Interpolated rather than keyed whole: the amount is the point
              // of the label, and a user who cannot see what the top-up will
              // cost has to guess it on the next screen.
              label: getTranslatedValue(
                context,
                addAmountToWalletLabel,
              ).replaceAll("{amount}", _shortfall.toString().currency),
              enabled: enabled,
              onTap: () => onAddFund(_shortfall),
            ),
        ],
      ),
    );
  }
}

/// The compact top-up, shown inside the balance row when the wallet is empty.
///
/// Figma `627:7410`. Solid brand fill rather than the dashed outline the other
/// top-up wears: that one sits under a usable balance and is the second of two
/// offers, while this one is the only thing the row has to offer.
class _AddFundButton extends StatelessWidget {
  const _AddFundButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          // No disabled brand fill in the token set; the neutral disabled
          // surface is what the rest of the app greys controls with.
          color: enabled
              ? colors.brandBackgroundDefault
              : colors.surfaceDisabled,
          borderRadius: BorderRadius.circular(8),
        ),
        child: CustomTextLabel(
          jsonKey: addFundLabel,
          maxLines: 1,
          style: AppTypography.labelMedium.copyWith(
            color: colors.brandForegroundInverse,
          ),
        ),
      ),
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

/// A gateway the admin has switched on.
class PaymentMethodOption {
  const PaymentMethodOption({
    required this.id,
    required this.icon,
    required this.labelKey,
    this.tintIcon = false,
  });

  /// Exactly as the server names it — `COD`, `Razorpay`, `DPO`. This string is
  /// sent with the order and matched by the payment handlers, so its case
  /// matters.
  final String id;

  final String icon;
  final String labelKey;

  /// See [PaymentOptionRow.tintIcon] — only the monochrome marks.
  final bool tintIcon;
}

/// The list of enabled payment methods, with one selected.
///
/// Rewritten from eleven near-identical copy-pasted blocks into one table.
/// That duplication was hiding a real defect: the PayTabs block compared the
/// selection against `"Midtrans"` when choosing its border colour, so selecting
/// PayTabs never brand-coloured its border. A table cannot drift that way.
///
/// Takes its data rather than reading a provider, so the same widget serves
/// checkout (driven by a cubit) and the wallet and subscription screens (still
/// driven by `PaymentMethodsProvider`) without knowing which is which.
class PaymentMethodsWidget extends StatelessWidget {
  const PaymentMethodsWidget({
    super.key,
    required this.methods,
    required this.selectedMethod,
    required this.onSelected,
    this.enabled = true,
    this.title,
  });

  final List<PaymentMethodOption> methods;

  /// The chosen [PaymentMethodOption.id], or empty for no choice yet.
  final String selectedMethod;

  final ValueChanged<String> onSelected;

  /// False while a payment is being processed, which freezes the choice — the
  /// order has already been placed against the current method by then.
  final bool enabled;

  final String? title;

  /// Every gateway this app can present, in display order, paired with the flag
  /// on [PaymentMethodsData] that switches it on.
  ///
  /// The single source of truth for "which methods exist". Adding a gateway is
  /// one row here plus one handler.
  static List<PaymentMethodOption> optionsFrom({
    required PaymentMethodsData? data,
    required bool isCodAllowed,
    bool isSelfPickup = false,
  }) {
    if (data == null) return const <PaymentMethodOption>[];

    final List<PaymentMethodOption> options = <PaymentMethodOption>[];

    // Cash on delivery carries a second condition the gateways do not: the cart
    // itself must allow it, which comes off the delivery-charge response.
    if (data.codPaymentMethod == "1" && isCodAllowed) {
      options.add(
        PaymentMethodOption(
          // The id stays "COD" whatever the label says — it is what the server
          // is sent and what decides the order is settled on placement. Only
          // the wording changes, and it follows the fulfilment mode rather than
          // whether the mode is switchable: nothing is delivered on a
          // self-pickup order, so the customer pays when they collect, and that
          // stays true for a seller who offers pickup only and shows no tabs.
          id: "COD",
          // Line-art banknotes, tinted like Stripe's wordmark. Replaces the old
          // `ic_cod`, a full-colour illustration on a 1024pt canvas that sat
          // beside nine flat brand marks and read as a sticker next to them.
          icon: AppAssets.moneysIcon,
          labelKey: isSelfPickup ? payOnPickupLabel : payOnDeliveryLabel,
          tintIcon: true,
        ),
      );
    }

    void addIf(
      String? flag,
      String id,
      String icon,
      String labelKey, {
      bool tintIcon = false,
    }) {
      if (flag == "1") {
        options.add(
          PaymentMethodOption(
            id: id,
            icon: icon,
            labelKey: labelKey,
            tintIcon: tintIcon,
          ),
        );
      }
    }

    addIf(
      data.paytabsPaymentMethod,
      "Paytabs",
      AppAssets.icPaytabsIcon,
      paytabsLabel,
    );
    addIf(
      data.midtransPaymentMethod,
      "Midtrans",
      AppAssets.icMidtransIcon,
      midtransLabel,
    );
    addIf(
      data.phonePePaymentMethod,
      "Phonepe",
      AppAssets.icPhonepeIcon,
      phonePeLabel,
    );
    addIf(
      data.razorpayPaymentMethod,
      "Razorpay",
      AppAssets.icRazorpayIcon,
      razorpayLabel,
    );
    addIf(
      data.cashfreePaymentMethod,
      "Cashfree",
      AppAssets.icCashfreeIcon,
      cashfreeLabel,
    );
    addIf(
      data.paystackPaymentMethod,
      "Paystack",
      AppAssets.icPaystackIcon,
      paystackLabel,
    );
    // Stripe's mark is a single-colour wordmark, so it needs the tint to stay
    // legible in dark mode; the rest are full-colour brand logos.
    addIf(
      data.stripePaymentMethod,
      "Stripe",
      AppAssets.icStripeIcon,
      stripeLabel,
      tintIcon: true,
    );
    addIf(
      data.paypalPaymentMethod,
      "Paypal",
      AppAssets.icPaypalIcon,
      paypalLabel,
    );
    addIf(data.dpoPaymentMethod, "DPO", AppAssets.icDpoIcon, dpoLabel);

    return options;
  }

  @override
  Widget build(BuildContext context) {
    if (methods.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: <Widget>[
          CustomTextLabel(
            jsonKey: title ?? paymentMethodLabel,
            style: AppTypography.titleMedium.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
          for (final PaymentMethodOption method in methods)
            PaymentOptionRow(
              icon: method.icon,
              labelKey: method.labelKey,
              tintIcon: method.tintIcon,
              isSelected: selectedMethod == method.id,
              onTap: enabled ? () => onSelected(method.id) : null,
            ),
        ],
      ),
    );
  }
}

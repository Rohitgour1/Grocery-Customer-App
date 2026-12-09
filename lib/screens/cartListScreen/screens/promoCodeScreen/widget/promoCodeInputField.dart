import 'package:project/helper/utils/generalImports.dart';

/// "Enter Promocode Here" card — the offers screen (Figma 627:7921) and the
/// cart's no-offers state (Figma 582:6219).
///
/// Free-text entry for a code that isn't in the list. Validation goes through
/// the same [PromoCodeValidateProvider] the offer cards use, so a rejected code
/// surfaces the API's own message.
class PromoCodeInputField extends StatefulWidget {
  /// Cart subtotal the code is validated against.
  final double amount;

  /// Run instead of popping once a code is accepted. The offers screen leaves
  /// this null and pops with `true`, which is how the cart knows to show the
  /// success dialog; embedded in the cart there is nothing to pop, so the host
  /// passes a rebuild here.
  final VoidCallback? onApplied;

  /// Cart layout: submit sits in a brand circle beside the field. The offers
  /// screen keeps it inside the field instead.
  final bool detachedSubmitButton;

  const PromoCodeInputField({
    super.key,
    required this.amount,
    this.onApplied,
    this.detachedSubmitButton = false,
  });

  @override
  State<PromoCodeInputField> createState() => _PromoCodeInputFieldState();
}

class _PromoCodeInputFieldState extends State<PromoCodeInputField> {
  /// Field height, and the diameter of the detached submit button so the two
  /// line up.
  static const double _fieldHeight = 47;

  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String code = _controller.text.trim();
    if (code.isEmpty) return;

    FocusScope.of(context).unfocus();

    final PromoCodeValidateProvider validate = context
        .read<PromoCodeValidateProvider>();
    await validate.validatePromoCodeProvider(
      context: context,
      promoCode: code,
      total: widget.amount.toString(),
    );

    if (!mounted) return;
    if (validate.promoCodeValidateState != PromoCodeValidateState.loaded) {
      return;
    }
    validate.applyPromoCode();
    _controller.clear();

    if (widget.onApplied != null) {
      widget.onApplied!();
      return;
    }
    Navigator.pop(context, true);
  }

  /// The bordered code field. [trailing] is the inline submit arrow, absent when
  /// the host draws its own button beside the field.
  Widget _field(BuildContext context, {Widget? trailing}) {
    return Container(
      height: _fieldHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border.all(color: context.colors.borderDefault),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 16,
        children: [
          defaultImg(
            image: AppAssets.giftIcon,
            height: 24,
            width: 24,
            iconColor: context.colors.foregroundPrimary,
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: AppTypography.labelLarge.copyWith(
                color: context.colors.foregroundPrimary,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: getTranslatedValue(context, promocodeHintLabel),
                hintStyle: AppTypography.labelLarge.copyWith(
                  color: context.colors.foregroundPlaceholder,
                ),
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  /// Cart variant of submit: a brand-tinted disc the width of the field height.
  Widget _submitButton(BuildContext context) {
    return GestureDetector(
      onTap: _submit,
      child: Container(
        height: _fieldHeight,
        width: _fieldHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.brandBackgroundSubtle,
          shape: BoxShape.circle,
        ),
        child: defaultImg(
          image: AppAssets.arrowRightIcon,
          height: 24,
          width: 24,
          iconColor: context.colors.brandBackgroundDefault,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CartSectionCard(
      titleJsonKey: enterPromocodeHereLabel,
      children: [
        if (widget.detachedSubmitButton)
          Row(
            spacing: 12,
            children: [
              Expanded(child: _field(context)),
              _submitButton(context),
            ],
          )
        else
          _field(
            context,
            trailing: GestureDetector(
              onTap: _submit,
              child: defaultImg(
                image: AppAssets.arrowRightIcon,
                height: 24,
                width: 24,
                iconColor: context.colors.foregroundPrimary,
              ),
            ),
          ),
      ],
    );
  }
}

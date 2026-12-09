import 'package:project/helper/utils/generalImports.dart';

/// Cart — "Offers & Discount" card (Figma nodes 218:5032 applied / 582:6219
/// unapplied).
///
/// Two states in one card: once a coupon is on the order it shows the saving on
/// a green strip with a "Remove" action, otherwise it pages through the offers
/// the promo API returned, each with an "Apply" button.
class CartOffersSection extends StatefulWidget {
  /// Cart subtotal, needed to re-validate a coupon against the current order.
  final double amount;

  const CartOffersSection({super.key, required this.amount});

  @override
  State<CartOffersSection> createState() => _CartOffersSectionState();
}

class _CartOffersSectionState extends State<CartOffersSection> {
  final PageController _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _apply(PromoCodeData promoCode) async {
    final PromoCodeValidateProvider validate = context
        .read<PromoCodeValidateProvider>();

    await validate.validatePromoCodeProvider(
      context: context,
      promoCode: promoCode.promoCode,
      total: widget.amount.toString(),
    );

    if (!mounted) return;
    if (validate.promoCodeValidateState != PromoCodeValidateState.loaded) {
      return;
    }
    validate.applyPromoCode();
    setState(() {});
  }

  void _remove() {
    context.read<PromoCodeValidateProvider>().removePromoCode();
    setState(() {});
  }

  void _openOfferList() {
    Navigator.pushNamed(
      context,
      promoCodeScreen,
      arguments: widget.amount,
    ).then((value) {
      if (!mounted) return;
      if (value == true) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => CustomPromoCodeDialog(
            couponAmount: Constant.discount,
            couponCode: Constant.selectedCoupon,
          ),
        );
      } else if (value == false) {
        Constant.selectedCoupon = "";
        Constant.discountedAmount = 0.0;
        Constant.discount = 0.0;
        Constant.isPromoCodeApplied = false;
      }
      setState(() {});
    });
  }

  /// Vertical padding inside one offer strip.
  static const double _stripPadding = 8;

  /// Measured line box of the savings headline (titleSmall).
  static const double _stripHeadlineLine = 22;

  /// Measured line box of the sub-line (labelSmall).
  static const double _stripSubLine = 17;

  /// Gap between the two.
  static const double _stripLineGap = 4;

  /// Height of the offer carousel.
  ///
  /// Figma draws the strip at a flat 58, which is 1pt short of what the text
  /// engine actually returns — 22 + 4 + 17 is 43, and 43 + 8 + 8 is 59. The
  /// strip had always overflowed by exactly 1px; it only surfaced once there was
  /// a reason to look at this screen.
  ///
  /// [twoLines] reserves a second sub-line. The shortfall copy is longer than
  /// the ~130pt the sub-line gets, so it wraps, and a [PageView] gives every
  /// page the same height — the carousel therefore has to be sized for the
  /// tallest offer in the list, not per page. Lists with no blocked coupon keep
  /// the one-line height.
  ///
  /// Scaled by the text scaler, so a larger system font grows the strip instead
  /// of clipping the line that explains why Apply is disabled.
  double _stripHeight(BuildContext context, {required bool twoLines}) {
    final double content =
        _stripHeadlineLine +
        _stripLineGap +
        _stripSubLine * (twoLines ? 2 : 1);
    return MediaQuery.textScalerOf(context).scale(content) + _stripPadding * 2;
  }

  /// The gap between the cart and this coupon's minimum, or null when there is
  /// none to show. Kept in one place because the carousel needs it before the
  /// strips are built, to decide how tall the pages are.
  double? _shortfallFor(PromoCodeData promoCode) {
    if (promoCode.isApplicable == "1") return null;
    return promoCode.shortfallFrom(widget.amount);
  }

  /// The tile the offer artwork sits in (Figma 1600:5914) — 42pt, subtle fill,
  /// hairline border, radius 8, artwork running full-bleed to the edge.
  ///
  /// The artwork is uploaded with the promo code in the admin panel, so it is a
  /// network image rather than a bundled glyph; [PromoArtwork] draws the
  /// discount badge for a code that has none, and that badge stays inset.
  ///
  /// Border on the foreground so the cover-fit artwork cannot overrun it at the
  /// antialiased corners.
  Widget _iconTile(BuildContext context, String imageUrl) {
    const double tile = 42;

    return Container(
      height: tile,
      width: tile,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(8),
      ),
      child: PromoArtwork(
        imageUrl: imageUrl,
        size: tile,
        boxFit: BoxFit.cover,
      ),
    );
  }

  /// Artwork for the coupon currently on the order. The validate response
  /// carries it, but that object is gone after a restart while the applied
  /// coupon survives in [Constant], so fall back to the matching offer in the
  /// promo list.
  String _appliedImageUrl(
    PromoCodeProvider promoCodeProvider,
    PromoCodeValidateProvider validate,
  ) {
    final PromoCodeData? validated = validate.validatedPromoCode;
    if (validated != null && validated.promoCode == Constant.selectedCoupon) {
      return validated.imageUrl;
    }

    if (promoCodeProvider.promoCodeState != PromoCodeState.loaded) return "";
    for (final PromoCodeData offer in promoCodeProvider.promoCode.data) {
      if (offer.promoCode == Constant.selectedCoupon) return offer.imageUrl;
    }
    return "";
  }

  Widget _appliedStrip(BuildContext context, String imageUrl) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 12, 8),
      decoration: BoxDecoration(
        color: context.colors.statusSuccessBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 12,
        children: [
          _iconTile(context, imageUrl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: AppTypography.titleSmall.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                    children: [
                      TextSpan(
                        text: "${getTranslatedValue(context, youSavedLabel)} ",
                      ),
                      TextSpan(
                        text: Constant.discount.toString().currency,
                        style: AppTypography.titleSmall.copyWith(
                          color: context.colors.statusSuccessDefault,
                          decoration: TextDecoration.underline,
                          decorationStyle: TextDecorationStyle.dotted,
                          decorationColor: context.colors.statusSuccessDefault,
                        ),
                      ),
                    ],
                  ),
                ),
                CustomTextLabel(
                  text:
                      "${getTranslatedValue(context, withCouponLabel)} - ${Constant.selectedCoupon}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colors.foregroundSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _remove,
            child: CustomTextLabel(
              jsonKey: removeLabel,
              style: AppTypography.labelLarge.copyWith(
                color: context.colors.foregroundPrimary,
                decoration: TextDecoration.underline,
                decorationColor: context.colors.foregroundPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Offer headline — "Save **₹20.00** Instantly" (Figma 1221:7489), the amount
  /// in brand colour under a dotted underline, matching how the applied strip
  /// already marks a saving.
  ///
  /// Falls back to the coupon's own label when there is no saving to name. The
  /// API zeroes `discount` on any coupon it has ruled inapplicable — it computes
  /// the figure against the current subtotal, not against the minimum — so the
  /// old headline rendered a literal "You will save ₹0.00" on exactly the
  /// coupons the shopper most needs to understand. "10% OFF" is the only
  /// truthful thing available until the API returns a potential discount.
  Widget _headline(BuildContext context, PromoCodeData promoCode) {
    final TextStyle base = AppTypography.titleSmall.copyWith(
      color: context.colors.foregroundPrimary,
    );

    if (promoCode.discount.toDouble <= 0) {
      return CustomTextLabel(
        text: promoCode.translations?.message ?? promoCode.promoCodeMessage,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: base,
      );
    }

    // Split rather than concatenate: a translation may put the amount first, or
    // last, and "Save " + amount would hard-code English word order.
    final List<String> parts = getTranslatedValue(
      context,
      saveAmountInstantlyLabel,
    ).split("{amount}");

    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: base,
        children: [
          TextSpan(text: parts.first),
          TextSpan(
            text: promoCode.discount.currency,
            style: base.copyWith(
              color: context.colors.brandBackgroundDefault,
              decoration: TextDecoration.underline,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: context.colors.brandBackgroundDefault,
            ),
          ),
          if (parts.length > 1) TextSpan(text: parts[1]),
        ],
      ),
    );
  }

  Widget _offerStrip(BuildContext context, PromoCodeData promoCode) {
    final bool applicable = promoCode.isApplicable == "1";
    // Only when the cart is genuinely short of the minimum. A coupon can be
    // inapplicable for reasons the client cannot see (expiry, usage caps), and
    // those keep the coupon's own message rather than inventing a number.
    final double? shortfall = _shortfallFor(promoCode);

    return Container(
      // 8 on the artwork side, 12 on the button side (Figma 1221:7485).
      padding: const EdgeInsetsDirectional.fromSTEB(
        _stripPadding,
        _stripPadding,
        12,
        _stripPadding,
      ),
      decoration: BoxDecoration(
        color: context.colors.brandBackgroundSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 12,
        children: [
          _iconTile(context, promoCode.imageUrl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                _headline(context, promoCode),
                // The shortfall replaces the coupon blurb rather than adding a
                // line: the strip is a fixed 58pt and a third line overflows it.
                // It is also the more useful of the two here — the blurb is
                // still on the full offer card behind "View All".
                CustomTextLabel(
                  text: shortfall != null
                      ? getTranslatedValue(
                          context,
                          promoCodeShortfallLabel,
                        ).replaceAll("{amount}", shortfall.toString().currency)
                      : promoCode.translations?.message ??
                            promoCode.promoCodeMessage,
                  // Two lines only for the shortfall: it runs past the ~130pt
                  // this column gets and would otherwise ellipsise mid-amount.
                  // The coupon blurb stays on one line, so a list with no
                  // blocked coupon keeps the shorter strip.
                  maxLines: shortfall != null ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: shortfall != null
                        ? context.colors.statusWarningDefault
                        : context.colors.foregroundSecondary,
                  ),
                ),
              ],
            ),
          ),
          PrimaryButton.small(
            jsonKey: applyLabel,
            enabled: applicable,
            onTap: () => _apply(promoCode),
          ),
        ],
      ),
    );
  }

  /// Figma 649:8328 — a 4pt bar per offer, the current one in brand colour.
  Widget _dots(BuildContext context, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: List.generate(count, (index) {
        final bool active = index == _page;
        return Container(
          height: 4,
          width: 25,
          decoration: BoxDecoration(
            color: active
                ? context.colors.brandBackgroundDefault
                : context.colors.borderSubtle,
            borderRadius: BorderRadius.circular(100),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<PromoCodeProvider, PromoCodeValidateProvider>(
      builder: (context, promoCodeProvider, validate, _) {
        if (Constant.isPromoCodeApplied) {
          return CartSectionCard(
            titleJsonKey: offersAndDiscountLabel,
            trailing: _viewAll(context),
            children: [
              _appliedStrip(
                context,
                _appliedImageUrl(promoCodeProvider, validate),
              ),
            ],
          );
        }

        final List<PromoCodeData> offers =
            promoCodeProvider.promoCodeState == PromoCodeState.loaded
            ? promoCodeProvider.promoCode.data
            : <PromoCodeData>[];

        // Nothing to advertise and nothing applied — the card would be an empty
        // heading, so drop it entirely.
        if (offers.isEmpty) return const SizedBox.shrink();

        // Deferred to a later release: with no offers, show manual code entry
        // here instead of nothing (Figma 582:6219). Restore by swapping the
        // return above for this block.
        //hidden promo code
        // Deliberately not gated on PromoCodeState.loaded — an empty list comes
        // back as status 0 / "Data not Found!", which lands the provider in
        // error, not loaded, so a loaded gate hides the field in exactly the
        // case it exists for.
        //
        // if (offers.isEmpty) {
        //   return PromoCodeInputField(
        //     amount: widget.amount,
        //     detachedSubmitButton: true,
        //     // No route to pop from here; the applied strip replaces this card
        //     // on the rebuild, and Bill Details picks the discount up through
        //     // its own PromoCodeValidateProvider consumer.
        //     onApplied: () => setState(() {}),
        //   );
        // }

        // A PageView gives every page the same height, so the carousel is sized
        // for the tallest strip in the list — two sub-lines as soon as any one
        // coupon is short of its minimum.
        final bool anyShortfall = offers.any(
          (PromoCodeData offer) => _shortfallFor(offer) != null,
        );

        return CartSectionCard(
          titleJsonKey: offersAndDiscountLabel,
          trailing: _viewAll(context),
          children: [
            SizedBox(
              height: _stripHeight(context, twoLines: anyShortfall),
              child: PageView.builder(
                controller: _pageController,
                itemCount: offers.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) =>
                    _offerStrip(context, offers[index]),
              ),
            ),
            if (offers.length > 1) _dots(context, offers.length),
          ],
        );
      },
    );
  }

  Widget _viewAll(BuildContext context) {
    return GestureDetector(
      onTap: _openOfferList,
      child: CustomTextLabel(
        jsonKey: viewAllLabel,
        style: AppTypography.labelLarge.copyWith(
          color: context.colors.foregroundSecondary,
        ),
      ),
    );
  }
}

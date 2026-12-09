import 'package:project/helper/utils/generalImports.dart';

/// "Offers & Discounts" (Figma node 627:7911).
///
/// Manual code entry on top, then every offer the promo API returned. Applying
/// or removing pops back to the cart with `true`/`false`, which is what the
/// cart uses to decide whether to show the coupon dialog.
class PromoCodeListScreen extends StatefulWidget {
  final double amount;

  const PromoCodeListScreen({Key? key, required this.amount}) : super(key: key);

  @override
  State<PromoCodeListScreen> createState() => _PromoCodeListScreenState();
}

class _PromoCodeListScreenState extends State<PromoCodeListScreen> {
  @override
  void initState() {
    super.initState();

    //fetch PromoCodeList from api
    Future.delayed(Duration.zero).then((value) async {
      await context.read<PromoCodeProvider>().getPromoCodeProvider(
        params: {ApiAndParams.amount: widget.amount.toString()},
        context: context,
      );
    });
  }

  @override
  dispose() {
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
    Navigator.pop(context, true);
  }

  void _remove() {
    context.read<PromoCodeValidateProvider>().removePromoCode();
    Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.backgroundSubtle,
      appBar: const CartAppBar(
        titleJsonKey: offersAndDiscountsTitleLabel,
        showBackButton: true,
        showSearchButton: false,
      ),
      body: setRefreshIndicator(
        refreshCallback: () async {
          context.read<CartListProvider>().getAllCartItems(context: context);
          await context.read<PromoCodeProvider>().getPromoCodeProvider(
            params: {ApiAndParams.amount: widget.amount.toString()},
            context: context,
          );
        },
        child: Consumer<PromoCodeProvider>(
          builder: (context, promoCodeProvider, _) {
            if (promoCodeProvider.promoCodeState == PromoCodeState.loading) {
              return promoCodeListShimmer();
            }

            final List<PromoCodeData> offers =
                promoCodeProvider.promoCodeState == PromoCodeState.loaded
                ? promoCodeProvider.promoCode.data
                : <PromoCodeData>[];

            return ListView(
              // Always overscrollable so pull-to-refresh works on a short list.
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                PromoCodeInputField(amount: widget.amount),
                const SizedBox(height: 16),
                if (offers.isEmpty)
                  DefaultBlankItemMessageScreen(
                    scrollable: false,
                    image: AppAssets.noPromoCodeIcon,
                    title: noCouponAvailableTitleLabel,
                    description: noCouponAvailableMessageLabel,
                    buttonTitle: goBackLabel,
                    callback: () {
                      Navigator.pop(context);
                    },
                  )
                else
                  for (final PromoCodeData promoCode in offers) ...[
                    PromoCodeOfferCard(
                      promoCode: promoCode,
                      applied: Constant.selectedCoupon == promoCode.promoCode,
                      subTotal: widget.amount,
                      onApply: () => _apply(promoCode),
                      onRemove: _remove,
                    ),
                    const SizedBox(height: 16),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }

  promoCodeListShimmer() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: List.generate(6, (index) {
        return const Padding(
          padding: EdgeInsetsDirectional.only(bottom: 16),
          child: CustomShimmer(
            height: 154,
            width: double.maxFinite,
            borderRadius: 16,
          ),
        );
      }),
    );
  }
}

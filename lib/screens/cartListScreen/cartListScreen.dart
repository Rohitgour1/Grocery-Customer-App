import 'package:project/helper/utils/generalImports.dart';
import 'package:project/screens/cartListScreen/widget/cartPrescriptionSection.dart';

class CartListScreen extends StatefulWidget {
  /// Shown as a bottom-nav tab (a root route): a back arrow would pop the app.
  final bool isEmbedded;

  const CartListScreen({Key? key, this.isEmbedded = false}) : super(key: key);

  @override
  State<CartListScreen> createState() => _CartListScreenState();
}

class _CartListScreenState extends State<CartListScreen> {
  double get _navInset =>
      widget.isEmbedded ? bottomNavContentInset(context) : 0;

  /// Captured in initState so dispose never reads a deactivated context.
  late final CartProvider _cart;

  /// Subtotal the offers list was fetched for; avoids needless refetches.
  double? _offersAmount;

  Timer? _offersDebounce;

  @override
  void initState() {
    super.initState();

    Constant.isPromoCodeApplied = false;
    Constant.selectedCoupon = "";
    Constant.discountedAmount = 0.0;
    Constant.discount = 0.0;
    Constant.selectedPromoCodeId = "0";

    _cart = context.read<CartProvider>();
    _cart.addListener(_onCartChanged);

    Future.delayed(Duration.zero).then((value) async {
      callApi();
    });
  }

  /// Refetches offers when the subtotal moves: `is_applicable` is decided
  /// server-side per amount, so the old list goes stale.
  void _onCartChanged() {
    if (!Constant.session.isUserLoggedIn()) return;
    final double amount = _cart.subTotal;
    if (amount <= 0 || amount == _offersAmount) return;

    _offersDebounce?.cancel();
    _offersDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      // Re-check: the first load arms this before callApi's fetchOffers.
      if (_cart.subTotal == _offersAmount) return;
      fetchOffers();
    });
  }

  callApi() async {
    if (Constant.session.isUserLoggedIn()) {
      await context.read<CartProvider>().getCartListProvider(context: context);
      if (!mounted) return;
      if (Constant.isPromoCodeApplied && Constant.selectedCoupon.isNotEmpty) {
        await context
            .read<PromoCodeValidateProvider>()
            .revalidateAppliedPromoCode(
              context: context,
              total: context.read<CartProvider>().subTotal,
            );
        if (!mounted) return;
        setState(() {});
      }
      if (mounted) fetchOffers();
    } else {
      if (context.read<CartListProvider>().cartList.isNotEmpty) {
        await context.read<CartProvider>().getGuestCartListProvider(
          context: context,
        );
      }
    }
  }

  Future<void> fetchOffers() async {
    final double amount = context.read<CartProvider>().subTotal;
    if (amount <= 0) return;
    // Set before the await so a mid-request change compares to this amount.
    _offersAmount = amount;
    await context.read<PromoCodeProvider>().getPromoCodeProvider(
      params: {ApiAndParams.amount: amount.toString()},
      context: context,
    );
  }

  @override
  dispose() {
    _offersDebounce?.cancel();
    _cart.removeListener(_onCartChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CartProvider cart = context.watch<CartProvider>();

    // totalItemsCount, not cartList: cartList empties during every refresh and
    // flashed "Cart is Empty". cartList still covers the guest cart.
    final bool hasItems =
        cart.totalItemsCount > 0 ||
        context.watch<CartListProvider>().cartList.isNotEmpty;

    return Scaffold(
      backgroundColor: context.colors.backgroundSubtle,
      appBar: CartAppBar(showBackButton: !widget.isEmbedded),
      body: setRefreshIndicator(
        refreshCallback: () async {
          context.read<CartListProvider>().getAllCartItems(context: context);
          callApi();
        },
        child:
            // Shimmer on first load only; pull-to-refresh keeps the cart shown.
            cart.cartState == CartState.loading
            ? getCartListShimmer(context: context)
            : (hasItems || cart.cartState == CartState.error)
            ? cartWidget()
            : Container(
                alignment: Alignment.center,
                height: context.height,
                width: context.width,
                padding: EdgeInsets.only(bottom: _navInset),
                child: DefaultBlankItemMessageScreen(
                  image: AppAssets.cartEmptyIcon,
                  title: emptyCartListMessageLabel,
                  description: emptyCartListDescriptionLabel,
                  buttonTitle: emptyCartListButtonNameLabel,
                  callback: () {
                    context
                        .read<HomeMainScreenProvider>()
                        .selectBottomMenu(0)
                        .then(
                          (value) => Navigator.of(
                            context,
                          ).popUntil((Route<dynamic> route) => route.isFirst),
                        );
                  },
                ),
              ),
      ),
    );
  }

  Future<void> onCheckout() async {
    if (!Constant.session.isUserLoggedIn()) {
      Navigator.pushNamed(
        context,
        loginAccountScreen,
        arguments: "add_to_cart_register",
      ).then((value) => callApi());
      return;
    }

    if (Constant.session.getModuleId() == Constant.pharmacyModuleId) {
      final List<String> requiredIds = context
          .read<CartProvider>()
          .cartData
          .data
          .cart
          .where((c) => c.requirePrescription == "1")
          .map((c) => c.productVariantId.toString())
          .toList();
      if (!context.read<PrescriptionProvider>().allCovered(requiredIds)) {
        showMessage(
          context,
          getTranslatedValue(context, attachPrescriptionForAllLabel),
          MessageType.warning,
        );
        return;
      }
    }

    final bool hasSoldOutItems = await context
        .read<CartProvider>()
        .checkCartItemsStockStatus();
    if (!mounted) return;

    if (hasSoldOutItems) {
      showMessage(
        context,
        getTranslatedValue(context, removeSoldOutItemsLabel),
        MessageType.warning,
      );
      return;
    }

    Navigator.pushNamed(
      context,
      checkoutScreen,
      arguments: [
        context.read<CartProvider>().selfPickupMode,
        context.read<CartProvider>().subTotal.toString(),
        context.read<CartProvider>().doorStepDeliveryMode,
      ],
    );
  }

  cartWidget() {
    return Consumer<CartProvider>(
      builder: (context, cartProvider, child) {
        return (cartProvider.cartState == CartState.initial ||
                cartProvider.cartState == CartState.loading)
            ? getCartListShimmer(context: context)
            : (cartProvider.cartState == CartState.loaded ||
                  cartProvider.cartState == CartState.silentLoading)
            ? ListView(
                // Keeps pull-to-refresh working on a short list.
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + _navInset),
                children: [
                  CartItemsCard(items: cartProvider.cartData.data.cart),
                  const SizedBox(height: 16),
                  // Pharmacy only; brings its own bottom gap.
                  const CartPrescriptionSection(),
                  if (Constant.session.isUserLoggedIn()) ...[
                    CartOffersSection(amount: cartProvider.subTotal),
                    const SizedBox(height: 16),
                  ],
                  CartBillDetailsSection(
                    subTotal: cartProvider.subTotal,
                    onCheckout: onCheckout,
                  ),
                ],
              )
            : DefaultBlankItemMessageScreen(
                title: emptyCartListMessageLabel,
                description: emptyCartListDescriptionLabel,
                buttonTitle: emptyCartListButtonNameLabel,
                callback: () {
                  context
                      .read<HomeMainScreenProvider>()
                      .selectBottomMenu(0)
                      .then(
                        (value) => Navigator.of(
                          context,
                        ).popUntil((Route<dynamic> route) => route.isFirst),
                      );
                },
                image: AppAssets.cartEmptyIcon,
              );
      },
    );
  }

  getCartListShimmer({required BuildContext context}) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + _navInset),
      children: const [
        CustomShimmer(width: double.maxFinite, height: 262, borderRadius: 16),
        SizedBox(height: 16),
        CustomShimmer(width: double.maxFinite, height: 122, borderRadius: 16),
        SizedBox(height: 16),
        CustomShimmer(width: double.maxFinite, height: 230, borderRadius: 16),
      ],
    );
  }
}

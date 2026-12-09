import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/keyboardOverlay.dart';

class WalletRechargeScreen extends StatefulWidget {
  const WalletRechargeScreen({super.key, this.initialAmount});

  /// Prefills the amount field.
  ///
  /// Set only by checkout's Use Wallet card, which knows what the order is
  /// short by and says so on the button that opens this screen. Null from the
  /// profile menu, where the user is topping up for no particular order and
  /// there is no figure to suggest.
  final String? initialAmount;

  @override
  State<WalletRechargeScreen> createState() => _WalletRechargeScreenState();
}

class _WalletRechargeScreenState extends State<WalletRechargeScreen> {
  TextEditingController rechargeAmount = TextEditingController();

  FocusNode focusNode = FocusNode();

  @override
  void initState() {
    final String? amount = widget.initialAmount;
    if (amount != null && amount.isNotEmpty) {
      // Through the same formatter the field enforces, so a suggested amount
      // cannot be one the user is not allowed to type.
      rechargeAmount.text = RegExp(r'^\d+\.?\d*').stringMatch(amount) ?? "";
    }
    focusNode.addListener(() {
      bool hasFocus = focusNode.hasFocus;
      if (hasFocus) {
        KeyboardOverlay.showOverlay(context);
      } else {
        KeyboardOverlay.removeOverlay();
      }
    });
    Future.delayed(Duration.zero).then((value) {
      context.read<PaymentMethodsProvider>().getPaymentMethods(
        context: context,
        from: "wallet_recharge",
      );
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: getAppBar(
        context: context,
        title: CustomTextLabel(
          jsonKey: walletRechargeLabel,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
      ),
      body: Consumer<PaymentMethodsProvider>(
        builder: (context, paymentMethodsProvider, _) {
          return Consumer<WalletRechargeProvider>(
            builder: (context, walletRechargeProvider, _) {
              if (paymentMethodsProvider.paymentMethodsState ==
                  PaymentMethodsState.loading) {
                return ListView(
                  shrinkWrap: true,
                  children: [
                    CustomShimmer(
                      width: context.width,
                      height: 60,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                    getSizedBox(height: 10),
                    CustomShimmer(
                      width: context.width * 0.4,
                      height: 30,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                    CustomShimmer(
                      width: context.width,
                      height: 50,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                    CustomShimmer(
                      width: context.width,
                      height: 50,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                    CustomShimmer(
                      width: context.width,
                      height: 50,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                    CustomShimmer(
                      width: context.width,
                      height: 50,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                    CustomShimmer(
                      width: context.width,
                      height: 50,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                    getSizedBox(height: 10),
                    CustomShimmer(
                      width: context.width,
                      height: 50,
                      margin: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 10,
                      ),
                    ),
                  ],
                );
              } else if (paymentMethodsProvider.paymentMethodsState ==
                  PaymentMethodsState.loaded) {
                return ListView(
                  shrinkWrap: true,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 20,
                      ),
                      child: editBoxWidget(
                        context,
                        rechargeAmount,
                        focusNode: Platform.isIOS ? focusNode : null,
                        (value) => amountValidation(value),
                        getTranslatedValue(context, rechargeAmountLabel),
                        getTranslatedValue(context, enterValidAmountLabel),
                        TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+\.?\d*'),
                          ),
                        ],
                      ),
                    ),
                    PaymentMethodsWidget(
                      methods: PaymentMethodsWidget.optionsFrom(
                        data: context
                            .watch<PaymentMethodsProvider>()
                            .paymentMethodsData,
                        // Topping up a wallet is never cash on delivery — there
                        // is nothing being delivered to pay for.
                        isCodAllowed: false,
                      ),
                      selectedMethod: context
                          .watch<PaymentMethodsProvider>()
                          .selectedPaymentMethod,
                      onSelected: (String method) => context
                          .read<PaymentMethodsProvider>()
                          .setSelectedPaymentMethod(method),
                      enabled: !context
                          .watch<WalletRechargeProvider>()
                          .isPaymentUnderProcessing,
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.all(10),
                      child: WalletRechargeButtonWidget(
                        context: context,
                        rechargeAmount: rechargeAmount,
                      ),
                    ),
                  ],
                );
              } else {
                return SizedBox.shrink();
              }
            },
          );
        },
      ),
    );
  }
}

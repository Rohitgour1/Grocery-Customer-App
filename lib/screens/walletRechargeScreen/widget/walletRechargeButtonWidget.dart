import 'package:project/helper/utils/generalImports.dart';

class WalletRechargeButtonWidget extends StatefulWidget {
  final BuildContext context;
  final TextEditingController rechargeAmount;

  const WalletRechargeButtonWidget({
    Key? key,
    required this.context,
    required this.rechargeAmount,
  }) : super(key: key);

  @override
  State<WalletRechargeButtonWidget> createState() =>
      WalletRechargeButtonWidgetState();
}

class WalletRechargeButtonWidgetState
    extends State<WalletRechargeButtonWidget> {
  final Razorpay _razorpay = Razorpay();
  late String razorpayKey = "";
  late String paystackKey = "";
  late double amount = 0.00;
  late PaystackPlugin paystackPlugin;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero).then((value) async {
      paystackPlugin = PaystackPlugin();

      _razorpay.on(
        Razorpay.EVENT_PAYMENT_SUCCESS,
        _handleRazorPayPaymentSuccess,
      );
      _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleRazorPayPaymentError);
      _razorpay.on(
        Razorpay.EVENT_EXTERNAL_WALLET,
        _handleRazorPayExternalWallet,
      );
    });
  }

  void _handleRazorPayPaymentSuccess(PaymentSuccessResponse response) {
    context.read<WalletRechargeProvider>().transactionId = response.paymentId
        .toString();
    context.read<WalletRechargeProvider>().addWalletTransaction(
      context: context,
      walletRechargeAmount: widget.rechargeAmount.text.toString(),
    );
  }

  void _handleRazorPayPaymentError(PaymentFailureResponse response) {
    context.read<WalletRechargeProvider>().setWalletPaymentProcessState(false);
    showMessage(context, response.message.toString(), MessageType.warning);
  }

  void _handleRazorPayExternalWallet(ExternalWalletResponse response) {
    context.read<WalletRechargeProvider>().setWalletPaymentProcessState(false);
    showMessage(context, response.toString(), MessageType.warning);
  }

  void openRazorPayGateway() async {
    final options = {
      'key': razorpayKey, //this should be come from server
      'order_id': context.read<WalletRechargeProvider>().razorpayOrderId,
      'prefill': {
        'contact': Constant.session.getData(SessionManager.keyPhone),
        'email': Constant.session.getData(SessionManager.keyEmail),
      },
    };

    _razorpay.open(options);
  }

  // Using package flutter_paystack
  Future openPaystackPaymentGateway() async {
    try {
      await paystackPlugin.initialize(
        publicKey:
            context
                .read<PaymentMethodsProvider>()
                .paymentMethodsData
                ?.paystackPublicKey ??
            "0",
      );

      Charge charge = Charge()
        ..amount = (widget.rechargeAmount.text.toString().toDouble * 100)
            .toInt()
        ..currency =
            context
                .read<PaymentMethodsProvider>()
                .paymentMethodsData
                ?.paystackCurrencyCode ??
            ""
        ..reference = DateTime.now().millisecondsSinceEpoch.toString()
        ..email = Constant.session.getData(SessionManager.keyEmail);

      CheckoutResponse response = await paystackPlugin.checkout(
        context,
        fullscreen: false,
        logo: defaultImg(
          height: 50,
          width: 50,
          image: Constant.themedLogo,
          requiredRTL: false,
        ),
        method: CheckoutMethod.card,
        charge: charge,
      );

      if (response.status) {
        context.read<WalletRechargeProvider>().transactionId = response
            .reference
            .toString();
        context.read<WalletRechargeProvider>().addWalletTransaction(
          context: context,
          walletRechargeAmount: widget.rechargeAmount.text.toString(),
        );
      } else {
        context.read<WalletRechargeProvider>().setWalletPaymentProcessState(
          false,
        );
      }
    } catch (e) {
      showMessage(context, e.toString(), MessageType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PaymentMethodsProvider>(
      builder: (context, paymentMethodsProvider, child) {
        return Consumer<WalletRechargeProvider>(
          builder: (context, walletRechargeProvider, child) {
            return gradientBtnWidget(
              context,
              5,
              callback: () async {
                if (widget.rechargeAmount.text.isNotEmpty &&
                    amountValidation(widget.rechargeAmount.text) == null &&
                    !walletRechargeProvider.isPaymentUnderProcessing) {
                  if (paymentMethodsProvider.selectedPaymentMethod.isEmpty) {
                    showMessage(
                      context,
                      getTranslatedValue(
                        context,
                        pleaseSelectPaymentMethodLabel,
                      ),
                      MessageType.warning,
                    );
                    return;
                  }
                  walletRechargeProvider.setWalletPaymentProcessState(true).then((
                    value,
                  ) {
                    amount = widget.rechargeAmount.text.toString().toDouble;
                    if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Razorpay") {
                      razorpayKey =
                          paymentMethodsProvider
                              .paymentMethodsData
                              ?.razorpayKey ??
                          "0";
                      // amount = widget.rechargeAmount.text.toString().toDouble;

                      context
                          .read<WalletRechargeProvider>()
                          .initiateWalletRazorpayTransaction(
                            context: context,
                            rechargeAmount: widget.rechargeAmount.text
                                .toString(),
                          )
                          .then((value) /*  => */ {
                            if (value["status"].toString() == "1") {
                              debugPrint("value:${value}");
                              openRazorPayGateway();
                            } else {
                              context
                                  .read<WalletRechargeProvider>()
                                  .setWalletPaymentProcessState(false);
                              showMessage(
                                context,
                                value["message"],
                                MessageType.warning,
                              );
                            }
                          });
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Paystack") {
                      // amount = widget.rechargeAmount.text.toString().toDouble;
                      return openPaystackPaymentGateway();
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Stripe") {
                      // amount = widget.rechargeAmount.text.toString().toDouble;

                      try {
                        StripeService.init(
                          stripeId:
                              paymentMethodsProvider
                                  .paymentMethods
                                  ?.data
                                  .stripePublishableKey ??
                              "",
                        ).then((value) {
                          StripeService.payWithPaymentSheet(
                            context: context,
                            initiateParams: <String, String>{
                              ApiAndParams.paymentMethod: paymentMethodsProvider
                                  .selectedPaymentMethod
                                  .toString(),
                              ApiAndParams.walletAmount: widget.rechargeAmount.text.toString(),
                              ApiAndParams.type: ApiAndParams.walletType,
                            },
                            from: "wallet",
                          ).then((value) {
                            return context
                                .read<WalletRechargeProvider>()
                                .setWalletPaymentProcessState(false);
                          });
                        });
                      } catch (e) {
                        showMessage(context, e.toString(), MessageType.error);
                      }
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Paypal") {
                      // amount = widget.rechargeAmount.text.toString().toDouble;
                      context
                          .read<WalletRechargeProvider>()
                          .initiateWalletPaypalTransaction(
                            context: context,
                            rechargeAmount: widget.rechargeAmount.text
                                .toString(),
                          )
                          .then((value) {
                            context
                                .read<WalletRechargeProvider>()
                                .setWalletPaymentProcessState(false);
                          });
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Midtrans") {
                      // amount = widget.rechargeAmount.text.toString().toDouble;
                      context
                          .read<WalletRechargeProvider>()
                          .initiateWalletMidtransTransaction(
                            context: context,
                            rechargeAmount: widget.rechargeAmount.text
                                .toString(),
                          );
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Phonepe") {
                      // amount = widget.rechargeAmount.text.toString().toDouble;
                      context
                          .read<WalletRechargeProvider>()
                          .initiateWalletPhonePeTransaction(
                            context: context,
                            rechargeAmount: widget.rechargeAmount.text
                                .toString(),
                          );
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Cashfree") {
                      /* if (context
                                .read<PaymentMethodsProvider>()
                                .paymentMethodsData
                                ?.cashfreeMode ==
                            "sandbox") {
                          showMessage(
                              context,
                              getTranslatedValue(
                                  context, cashfreeSandboxWarningLabel),
                              MessageType.warning);
                        } */
                      // amount = widget.rechargeAmount.text.toString().toDouble;
                      context
                          .read<WalletRechargeProvider>()
                          .initiateWalletCashfreeTransaction(
                            context: context,
                            rechargeAmount: widget.rechargeAmount.text
                                .toString(),
                          )
                          .then((value) {
                            context
                                .read<WalletRechargeProvider>()
                                .setWalletPaymentProcessState(false);
                          });
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "Paytabs") {
                      // amount = widget.rechargeAmount.text.toString().toDouble;
                      context
                          .read<WalletRechargeProvider>()
                          .initiateWalletPaytabsTransaction(
                            context: context,
                            rechargeAmount: widget.rechargeAmount.text
                                .toString(),
                          )
                          .then((value) {
                            context
                                .read<WalletRechargeProvider>()
                                .setWalletPaymentProcessState(false);
                          });
                    } else if (paymentMethodsProvider.selectedPaymentMethod ==
                        "DPO") {
                      /* if (context
                                .read<PaymentMethodsProvider>()
                                .paymentMethodsData
                                ?.cashfreeMode ==
                            "sandbox") {
                          showMessage(
                              context,
                              getTranslatedValue(
                                  context, cashfreeSandboxWarningLabel),
                              MessageType.warning);
                        } */
                      // amount = widget.rechargeAmount.text.toString().toDouble;
                      context
                          .read<WalletRechargeProvider>()
                          .initiateWalletDPOTransaction(
                            context: context,
                            rechargeAmount: widget.rechargeAmount.text
                                .toString(),
                          )
                          .then((value) {
                            context
                                .read<WalletRechargeProvider>()
                                .setWalletPaymentProcessState(false);
                          });
                    }
                  });
                } else {
                  showMessage(
                    context,
                    getTranslatedValue(
                      context,
                      enterValidAmountLabel,
                    ).toString(),
                    MessageType.warning,
                  );
                }
              },
              otherWidgets:
                  (context
                      .read<WalletRechargeProvider>()
                      .isPaymentUnderProcessing)
                  ? Container(
                      alignment: Alignment.center,
                      padding: EdgeInsetsDirectional.all(4),
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : context
                        .read<WalletRechargeProvider>()
                        .isPaymentUnderProcessing
                  ? Container(
                      alignment: Alignment.center,
                      padding: EdgeInsetsDirectional.all(4),
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : Container(
                      alignment: Alignment.center,
                      child: CustomTextLabel(
                        jsonKey: rechargeLabel,
                        style: Theme.of(context).textTheme.titleMedium!.merge(
                          AppTypography.bodyLarge.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}

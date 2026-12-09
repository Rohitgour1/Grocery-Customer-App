import 'package:project/helper/utils/generalImports.dart';

class WalletRechargeProvider extends ChangeNotifier {
  String message = "";

  bool isPaymentUnderProcessing = false;

  //Place order variables
  String placedOrderId = "";
  String razorpayOrderId = "";
  String transactionId = "";
  String payStackReference = "";

  Future setWalletPaymentProcessState(bool value) async {
    isPaymentUnderProcessing = value;
    notifyListeners();
  }

  /// Copy for the shopper; the Dart error goes to the log instead of on screen.
  Future initiateWalletRazorpayTransaction({
    required BuildContext context,
    required String rechargeAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.walletAmount] = rechargeAmount;
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> getInitiatedTransactionResponse =
          (await getInitiatedTransactionApi(context: context, params: params));

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        InitiateTransaction initiateTransaction = InitiateTransaction.fromJson(
          getInitiatedTransactionResponse,
        );
        razorpayOrderId = initiateTransaction.data.transactionId;
        notifyListeners();
      } else {
        showMessage(
          context,
          getInitiatedTransactionResponse["message"],
          MessageType.warning,
        );
        notifyListeners();
      }
      return getInitiatedTransactionResponse;
    } catch (e) {
      message = userMessageFor(context, e);
      showMessage(context, message, MessageType.warning);
      notifyListeners();
    }
  }

  Future initiateWalletPaypalTransaction({
    required BuildContext context,
    required String rechargeAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.walletAmount] = rechargeAmount;
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> getInitiatedTransactionResponse =
          await getInitiatedTransactionApi(context: context, params: params);

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        Map<String, dynamic> data =
            getInitiatedTransactionResponse[ApiAndParams.data];
        Navigator.pushNamed(
          context,
          paypalPaymentScreen,
          arguments: data["paypal_redirect_url"],
        ).then((value) async {
          // Own try: the route has popped, so the method's catch cannot reach.
          try {
            if (value == "success" || value == "pending") {
              _finishRecharge(
                context,
                labelKey: value == "pending" ? walletPaypalPendingLabel : null,
              );
              await _refreshUserBalance(context);
            } else {
              _finishRecharge(
                context,
                labelKey: paymentCancelledByUserLabel,
                popResult: false,
              );
            }
          } catch (e) {
            _finishRecharge(context, message: userMessageFor(context, e));
          }
        });
        notifyListeners();
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        return false;
      }
    } catch (e) {
      message = userMessageFor(context, e);
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      return false;
    }
  }

  Future initiateWalletMidtransTransaction({
    required BuildContext context,
    required String rechargeAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.walletAmount] = rechargeAmount;
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> getInitiatedTransactionResponse =
          await getInitiatedTransactionApi(context: context, params: params);

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        Map<String, dynamic> data =
            getInitiatedTransactionResponse[ApiAndParams.data];

        if (data.containsKey("snapUrl") && data["snapUrl"].toString() != "") {
          Navigator.pushNamed(
            context,
            midtransPaymentScreen,
            arguments: data["snapUrl"],
          ).then((status_code) async {
            // Own try: the route has popped, so the method's catch cannot reach.
            try {
              if (status_code == "200" || status_code == "201") {
                _finishRecharge(
                  context,
                  labelKey: status_code == "201"
                      ? walletMidtransPendingLabel
                      : null,
                );
                await _refreshUserBalance(context);
              } else {
                _finishRecharge(
                  context,
                  labelKey: paymentCancelledByUserLabel,
                  popResult: false,
                );
              }
            } catch (e) {
              _finishRecharge(context, message: userMessageFor(context, e));
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = userMessageFor(context, e);
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      Navigator.pop(context, false);
    }
  }

  Future orderStatusPhonePe({
    required BuildContext context,
    required String transactionId,
    required String token,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.transactionId] = transactionId.toString();
      params[ApiAndParams.token] = token;

      Map<String, dynamic> getOrderStatusPhonePeResponse =
          await getOrderStatusPhonepeApi(context: context, params: params);

      if (getOrderStatusPhonePeResponse[ApiAndParams.status].toString() !=
          "1") {
        _finishRecharge(
          context,
          message: getOrderStatusPhonePeResponse[ApiAndParams.message]
              .toString(),
        );
        return;
      }

      final String verified =
          getOrderStatusPhonePeResponse[ApiAndParams.data][ApiAndParams.status]
              .toString();

      _finishRecharge(
        context,
        labelKey: switch (verified) {
          "SUCCESS" || "COMPLETED" => null,
          "PAYMENT_DECLINED" => orderPhonePeDeclinedLabel,
          "PAYMENT_CANCELLED" => orderPhonePeCancelledLabel,
          _ => orderPhonePeErrorLabel,
        },
      );
    } catch (e) {
      message = userMessageFor(context, e);
      _finishRecharge(context, message: message);
    }
  }

  /// Cosmetic: the payment is already settled, so failures here are swallowed.
  Future<void> _refreshUserBalance(BuildContext context) async {
    try {
      final BuildContext? active = context.mounted
          ? context
          : navigatorKey.currentContext;
      if (active == null) return;

      final Map<String, dynamic> value = await getUserDetail(context: active);
      if (value[ApiAndParams.status].toString() != "1") return;
      if (!active.mounted) return;
      await active.read<UserProfileProvider>().updateUserDataInSession(
        value,
        active,
      );
    } catch (_) {}
  }

  /// The single exit for every gateway: flag down, message, then pop.
  /// [popResult] `true` makes the wallet history reload, `false` leaves it.
  void _finishRecharge(
    BuildContext context, {
    String? labelKey,
    String? message,
    bool popResult = true,
  }) {
    isPaymentUnderProcessing = false;
    notifyListeners();

    final BuildContext? active = context.mounted
        ? context
        : navigatorKey.currentContext;
    if (active == null) return;

    final String? text = labelKey != null
        ? getTranslatedValue(active, labelKey)
        : message;
    if (text != null && text.isNotEmpty) {
      showMessage(active, text, MessageType.warning);
    }

    // Pop, not a named route: Add Fund must land back on checkout.
    final NavigatorState? navigator = navigatorKey.currentState;
    if (navigator != null && navigator.canPop()) navigator.pop(popResult);
  }

  Future initiateWalletPhonePeTransaction({
    required BuildContext context,
    required String rechargeAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.walletAmount] = rechargeAmount;
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> getInitiatedTransactionResponse =
          await getInitiatedTransactionApi(context: context, params: params);

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        Map<String, dynamic> data =
            getInitiatedTransactionResponse[ApiAndParams.data];

        if (data.containsKey("redirectUrl") &&
            data["redirectUrl"].toString() != "") {
          Navigator.pushNamed(
            context,
            phonePePaymentScreen,
            arguments: data["redirectUrl"],
          ).then((status_code) async {
            // Own try: the route has popped, so the method's catch cannot reach.
            try {
              if (status_code is! String) {
                _finishRecharge(
                  context,
                  labelKey: orderPhonePeErrorLabel,
                  popResult: false,
                );
                return;
              }

              if (status_code == "SUCCESS") {
                final String orderId = (data['merchantOrderId'] ?? "")
                    .toString();
                final String token = (data['token'] ?? "").toString();
                if (orderId.isEmpty || token.isEmpty) {
                  _finishRecharge(context, labelKey: orderPhonePeErrorLabel);
                } else {
                  await orderStatusPhonePe(
                    context: context,
                    transactionId: orderId,
                    token: token,
                  );
                }
              } else if (status_code == "PENDING") {
                _finishRecharge(context, labelKey: orderPhonePePendingLabel);
              } else if (status_code == "DECLINED") {
                _finishRecharge(
                  context,
                  labelKey: orderPhonePeDeclinedLabel,
                  popResult: false,
                );
                return;
              } else if (status_code == "CANCELLED") {
                _finishRecharge(
                  context,
                  labelKey: orderPhonePeCancelledLabel,
                  popResult: false,
                );
                return;
              } else {
                _finishRecharge(
                  context,
                  labelKey: orderPhonePeErrorLabel,
                  popResult: false,
                );
                return;
              }

              // Balance last: a cosmetic failure must not strand a real payment.
              await _refreshUserBalance(context);
            } catch (e) {
              _finishRecharge(context, message: userMessageFor(context, e));
            }
          });
        }
      } else {
        _finishRecharge(context, message: message, popResult: false);
      }
    } catch (e) {
      message = userMessageFor(context, e);
      _finishRecharge(context, message: message, popResult: false);
    }
  }

  Future initiateWalletCashfreeTransaction({
    required BuildContext context,
    required String rechargeAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.walletAmount] = rechargeAmount;
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> getInitiatedTransactionResponse =
          await getInitiatedTransactionApi(context: context, params: params);

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        Map<String, dynamic> data =
            getInitiatedTransactionResponse[ApiAndParams.data];

        if (data.containsKey("redirectUrl") &&
            data["redirectUrl"].toString() != "") {
          Navigator.pushNamed(
            context,
            cashfreePaymentScreen,
            arguments: data["redirectUrl"],
          ).then((status_code) async {
            // Own try: the route has popped, so the method's catch cannot reach.
            try {
              if (status_code == "success" || status_code == "pending") {
                _finishRecharge(
                  context,
                  labelKey: status_code == "pending"
                      ? walletCashfreeConfirmedLabel
                      : null,
                );
                await _refreshUserBalance(context);
              } else {
                _finishRecharge(
                  context,
                  labelKey: status_code == "user_dropped"
                      ? walletCashfreeCancelledLabel
                      : walletCashfreeErrorLabel,
                  popResult: false,
                );
              }
            } catch (e) {
              _finishRecharge(context, message: userMessageFor(context, e));
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = userMessageFor(context, e);
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      Navigator.pop(context, false);
    }
  }

  Future initiateWalletDPOTransaction({
    required BuildContext context,
    required String rechargeAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.walletAmount] = rechargeAmount;
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> getInitiatedTransactionResponse =
          await getInitiatedTransactionApi(context: context, params: params);

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        Map<String, dynamic> data =
            getInitiatedTransactionResponse[ApiAndParams.data];

        if (data.containsKey("redirectUrl") &&
            data["redirectUrl"].toString() != "") {
          Navigator.pushNamed(
            context,
            dpoPaymentScreen,
            arguments: data["redirectUrl"],
          ).then((status_code) async {
            // Own try: the route has popped, so the method's catch cannot reach.
            try {
              if (status_code == "success" || status_code == "pending") {
                _finishRecharge(
                  context,
                  labelKey: status_code == "pending"
                      ? walletDpoConfirmedLabel
                      : null,
                );
                await _refreshUserBalance(context);
              } else {
                _finishRecharge(
                  context,
                  labelKey: status_code == "user_dropped"
                      ? walletDpoCancelledLabel
                      : walletDpoErrorLabel,
                  popResult: false,
                );
              }
            } catch (e) {
              _finishRecharge(context, message: userMessageFor(context, e));
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = userMessageFor(context, e);
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      Navigator.pop(context, false);
    }
  }

  Future initiateWalletPaytabsTransaction({
    required BuildContext context,
    required String rechargeAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.walletAmount] = rechargeAmount;
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> getInitiatedTransactionResponse =
          await getInitiatedTransactionApi(context: context, params: params);

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        Map<String, dynamic> data =
            getInitiatedTransactionResponse[ApiAndParams.data];

        if (data.containsKey("redirectUrl") &&
            data["redirectUrl"].toString() != "") {
          Navigator.pushNamed(
            context,
            cashfreePaymentScreen,
            arguments: data["redirectUrl"],
          ).then((status_code) async {
            // Own try: the route has popped, so the method's catch cannot reach.
            try {
              if (status_code == "success" || status_code == "pending") {
                _finishRecharge(
                  context,
                  labelKey: status_code == "pending"
                      ? walletCashfreeConfirmedLabel
                      : null,
                );
                await _refreshUserBalance(context);
              } else {
                _finishRecharge(
                  context,
                  labelKey: status_code == "user_dropped"
                      ? walletCashfreeCancelledLabel
                      : walletCashfreeErrorLabel,
                  popResult: false,
                );
              }
            } catch (e) {
              _finishRecharge(context, message: userMessageFor(context, e));
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = userMessageFor(context, e);
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      Navigator.pop(context, false);
    }
  }

  Future addWalletTransaction({
    required BuildContext context,
    required String walletRechargeAmount,
  }) async {
    try {
      PackageInfo packageInfo;
      packageInfo = await PackageInfo.fromPlatform();

      Map<String, String> params = {};

      params[ApiAndParams.walletAmount] = walletRechargeAmount;
      params[ApiAndParams.deviceType] = setFirstLetterUppercase(
        Platform.operatingSystem,
      );
      params[ApiAndParams.appVersion] = packageInfo.version;
      params[ApiAndParams.transactionId] = transactionId;
      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.type] = ApiAndParams.walletType;

      Map<String, dynamic> addedTransaction = (await getAddTransactionApi(
        context: context,
        params: params,
      ));
      if (addedTransaction[ApiAndParams.status].toString() == "1") {
        Map<String, dynamic> transactionData =
            addedTransaction[ApiAndParams.data];

        Constant.session.setData(
          SessionManager.keyWalletBalance,
          transactionData[ApiAndParams.userBalance].toString(),
          true,
        );

        isPaymentUnderProcessing = false;
        notifyListeners();
        Navigator.pop(context, true);
      } else {
        showMessage(
          context,
          addedTransaction[ApiAndParams.message],
          MessageType.warning,
        );
        isPaymentUnderProcessing = false;
        notifyListeners();
      }
    } catch (e) {
      message = userMessageFor(context, e);
      showMessage(context, message, MessageType.warning);
      isPaymentUnderProcessing = false;
      notifyListeners();
    }
  }
}

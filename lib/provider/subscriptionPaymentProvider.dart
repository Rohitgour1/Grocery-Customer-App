import 'package:project/helper/utils/generalImports.dart';

class SubscriptionPaymentProvider extends ChangeNotifier {
  String message = "";

  bool isPaymentUnderProcessing = false;

  // Subscription payment variables
  String subscriptionOrderId = "";
  String razorpayOrderId = "";
  String transactionId = "";
  String payStackReference = "";

  // Wallet variables for subscription
  bool useWallet = false;
  double walletUsedAmount = 0.0;
  double availableWalletAmount = 0.0;
  double totalSubscriptionAmount = 0.0;

  Future setSubscriptionPaymentProcessState(bool value) async {
    isPaymentUnderProcessing = value;
    notifyListeners();
  }

  void updateWalletUsage({
    required bool useWalletValue,
    required double walletBalance,
    required double subscriptionAmount,
  }) {
    useWallet = useWalletValue;
    if (useWalletValue && walletBalance >= subscriptionAmount) {
      // Wallet pays full amount - no partial payment
      walletUsedAmount = subscriptionAmount;
      availableWalletAmount = walletBalance - subscriptionAmount;
      totalSubscriptionAmount = 0.0;
    } else {
      // No wallet usage - payment gateway pays full amount
      useWallet = false;
      availableWalletAmount = walletBalance;
      totalSubscriptionAmount = subscriptionAmount;
      walletUsedAmount = 0.0;
    }
    notifyListeners();
  }

  Future initiateSubscriptionRazorpayTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = ApiAndParams.subscriptionType;
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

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
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      notifyListeners();
    }
  }

  Future initiateSubscriptionPaypalTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = "subscription";
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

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
          if (value == "success" || value == "pending") {
            await getUserDetail(context: context).then((value) {
              if (value[ApiAndParams.status].toString() == "1") {
                context.read<UserProfileProvider>().updateUserDataInSession(
                  value,
                  context,
                );
              }
            });
            if (value == "pending") {
              showMessage(
                context,
                getTranslatedValue(context, "Subscription payment is pending"),
                MessageType.warning,
              );
            }
            Navigator.pop(context);
            Navigator.pushNamed(context, subscriptionSuccessScreen);
            return true;
          } else if (value == "fail") {
            showMessage(
              context,
              getTranslatedValue(context, paymentCancelledByUserLabel),
              MessageType.warning,
            );
            return false;
          }
        });
        notifyListeners();
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        return false;
      }
    } catch (e) {
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      return false;
    }
  }

  Future initiateSubscriptionMidtransTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = "subscription";
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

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
            if (status_code is String) {
              if (status_code == "200" || status_code == "201") {
                await getUserDetail(context: context).then((value) {
                  if (value[ApiAndParams.status].toString() == "1") {
                    context.read<UserProfileProvider>().updateUserDataInSession(
                      value,
                      context,
                    );
                  }
                });
                if (status_code == "201") {
                  showMessage(
                    context,
                    getTranslatedValue(
                      context,
                      "Subscription payment is pending",
                    ),
                    MessageType.warning,
                  );
                }
                notifyListeners();
                Navigator.pop(context);
                Navigator.pushNamed(context, subscriptionSuccessScreen);
              } else if (status_code == "202") {
                showMessage(
                  context,
                  getTranslatedValue(context, paymentCancelledByUserLabel),
                  MessageType.warning,
                );
                notifyListeners();
                Navigator.pop(context, false);
              }
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = e.toString();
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
        _finishPhonePe(
          context,
          message: getOrderStatusPhonePeResponse[ApiAndParams.message]
              .toString(),
        );
        return;
      }

      final String verified =
          getOrderStatusPhonePeResponse[ApiAndParams.data][ApiAndParams.status]
              .toString();

      if (verified == "SUCCESS" || verified == "COMPLETED") {
        _finishPhonePe(context, goToSuccessScreen: true);
        return;
      }

      // An unrecognised status used to match no branch at all, leaving the
      // button spinning with nothing to press.
      _finishPhonePe(
        context,
        labelKey: switch (verified) {
          "PAYMENT_DECLINED" => orderPhonePeDeclinedLabel,
          "PAYMENT_CANCELLED" => orderPhonePeCancelledLabel,
          _ => orderPhonePeErrorLabel,
        },
      );
    } catch (e) {
      message = e.toString();
      _finishPhonePe(context, message: message);
    }
  }

  /// Ends a PhonePe subscription payment: stops the spinner, reports, leaves.
  ///
  /// The flag comes down first and unconditionally — no branch here used to
  /// lower it, so any exit could leave the button spinning.
  ///
  /// Navigation goes through the app navigator rather than the caller's
  /// context, because the status call outlives the widget that started it and
  /// popping an unmounted context throws. The old `catch` answered that throw
  /// by calling the very same `Navigator.pop` again.
  void _finishPhonePe(
    BuildContext context, {
    String? labelKey,
    String? message,
    bool goToSuccessScreen = false,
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

    final NavigatorState? navigator = navigatorKey.currentState;
    if (navigator == null) return;

    if (navigator.canPop()) navigator.pop(popResult);
    if (goToSuccessScreen) navigator.pushNamed(subscriptionSuccessScreen);
  }

  Future initiateSubscriptionPhonePeTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = "subscription";
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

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
            if (status_code is String) {
              if (status_code == "SUCCESS" || status_code == "PENDING") {
                await getUserDetail(context: context).then((value) {
                  if (value[ApiAndParams.status].toString() == "1") {
                    context.read<UserProfileProvider>().updateUserDataInSession(
                      value,
                      context,
                    );
                  }
                });
                if (status_code == "PENDING") {
                  _finishPhonePe(
                    context,
                    labelKey: orderPhonePePendingLabel,
                    goToSuccessScreen: true,
                  );
                } else if (status_code == "SUCCESS") {
                  // Not awaited, as before: this callback belongs to the
                  // payment route that has already popped. The status call
                  // lowers the spinner itself when it lands.
                  orderStatusPhonePe(
                    context: context,
                    transactionId: data['merchantOrderId'],
                    token: data['token'],
                  );
                }
              } else if (status_code == "FAILED" || status_code == "ERROR") {
                _finishPhonePe(
                  context,
                  labelKey: orderPhonePeErrorLabel,
                  popResult: false,
                );
                return false;
              } else if (status_code == "DECLINED") {
                _finishPhonePe(
                  context,
                  labelKey: orderPhonePeDeclinedLabel,
                  popResult: false,
                );
                return false;
              } else if (status_code == "CANCELLED") {
                _finishPhonePe(
                  context,
                  labelKey: orderPhonePeCancelledLabel,
                  popResult: false,
                );
                return false;
              }
            }
          });
        }
      } else {
        _finishPhonePe(context, message: message, popResult: false);
      }
    } catch (e) {
      message = e.toString();
      _finishPhonePe(context, message: message, popResult: false);
    }
  }

  Future initiateSubscriptionCashfreeTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = "subscription";
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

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
            if (status_code is String) {
              if (status_code == "success" || status_code == "pending") {
                await getUserDetail(context: context).then((value) {
                  if (value[ApiAndParams.status].toString() == "1") {
                    context.read<UserProfileProvider>().updateUserDataInSession(
                      value,
                      context,
                    );
                  }
                });
                if (status_code == "pending") {
                  showMessage(
                    context,
                    getTranslatedValue(
                      context,
                      "Subscription payment confirmed",
                    ),
                    MessageType.warning,
                  );
                }
                Navigator.pop(context);
                Navigator.pushNamed(context, subscriptionSuccessScreen);
              } else if (status_code == "failed") {
                Navigator.pop(context, false);
                showMessage(
                  context,
                  getTranslatedValue(context, "Subscription payment failed"),
                  MessageType.warning,
                );
                return false;
              } else if (status_code == "user_dropped") {
                Navigator.pop(context, false);
                showMessage(
                  context,
                  getTranslatedValue(context, paymentCancelledByUserLabel),
                  MessageType.warning,
                );
                return false;
              }
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      Navigator.pop(context, false);
    }
  }

  Future initiateSubscriptionDpoTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = "subscription";
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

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
            if (status_code is String) {
              if (status_code == "success" || status_code == "pending") {
                await getUserDetail(context: context).then((value) {
                  if (value[ApiAndParams.status].toString() == "1") {
                    context.read<UserProfileProvider>().updateUserDataInSession(
                      value,
                      context,
                    );
                  }
                });
                if (status_code == "pending") {
                  showMessage(
                    context,
                    getTranslatedValue(
                      context,
                      "Subscription payment confirmed",
                    ),
                    MessageType.warning,
                  );
                }
                Navigator.pop(context);
                Navigator.pushNamed(context, subscriptionSuccessScreen);
              } else if (status_code == "failed") {
                Navigator.pop(context, false);
                showMessage(
                  context,
                  getTranslatedValue(context, "Subscription payment failed"),
                  MessageType.warning,
                );
                return false;
              } else if (status_code == "user_dropped") {
                Navigator.pop(context, false);
                showMessage(
                  context,
                  getTranslatedValue(context, paymentCancelledByUserLabel),
                  MessageType.warning,
                );
                return false;
              }
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      Navigator.pop(context, false);
    }
  }

  Future initiateSubscriptionPaytabsTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = "subscription";
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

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
            if (status_code is String) {
              if (status_code == "success" || status_code == "pending") {
                await getUserDetail(context: context).then((value) {
                  if (value[ApiAndParams.status].toString() == "1") {
                    context.read<UserProfileProvider>().updateUserDataInSession(
                      value,
                      context,
                    );
                  }
                });
                if (status_code == "pending") {
                  showMessage(
                    context,
                    getTranslatedValue(
                      context,
                      "Subscription payment confirmed",
                    ),
                    MessageType.warning,
                  );
                }
                Navigator.pop(context);
                Navigator.pushNamed(context, subscriptionSuccessScreen);
              } else if (status_code == "failed") {
                Navigator.pop(context, false);
                showMessage(
                  context,
                  getTranslatedValue(context, "Subscription payment failed"),
                  MessageType.warning,
                );
                return false;
              } else if (status_code == "user_dropped") {
                Navigator.pop(context, false);
                showMessage(
                  context,
                  getTranslatedValue(context, paymentCancelledByUserLabel),
                  MessageType.warning,
                );
                return false;
              }
            }
          });
        }
      } else {
        showMessage(context, message, MessageType.warning);
        notifyListeners();
        Navigator.pop(context, false);
      }
    } catch (e) {
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      notifyListeners();
      Navigator.pop(context, false);
    }
  }

  Future initiateSubscriptionWalletTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      Map<String, String> params = {};

      params[ApiAndParams.paymentMethod] = "Wallet";
      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.type] = "subscription";
      params[ApiAndParams.requestFrom] = "app";

      var response = await sendApiRequest(
        apiName: ApiAndParams.apiInitiateTransaction,
        params: params,
        isPost: true,
        context: context,
      );
      Map<String, dynamic> getInitiatedTransactionResponse = json.decode(
        response,
      );

      if (getInitiatedTransactionResponse[ApiAndParams.status].toString() ==
          "1") {
        /* 
        await getUserDetail(context: context).then(
          (value) {
            if (value[ApiAndParams.status].toString() == "1") {
              context
                  .read<UserProfileProvider>()
                  .updateUserDataInSession(value, context);
            }
          },
        ); */
        isPaymentUnderProcessing = false;
        notifyListeners();
        Navigator.pop(context);
        Navigator.pushNamed(context, subscriptionSuccessScreen);
      } else {
        showMessage(
          context,
          getInitiatedTransactionResponse[ApiAndParams.message] ?? message,
          MessageType.warning,
        );
        isPaymentUnderProcessing = false;
        notifyListeners();
      }
    } catch (e) {
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      setSubscriptionPaymentProcessState(false);
      notifyListeners();
    }
  }

  Future addSubscriptionTransaction({
    required BuildContext context,
    required String subscriptionPlanId,
    required String subscriptionAmount,
  }) async {
    try {
      PackageInfo packageInfo;
      packageInfo = await PackageInfo.fromPlatform();

      Map<String, String> params = {};

      params[ApiAndParams.subscriptionPlanId] = subscriptionPlanId;
      params[ApiAndParams.amount] = subscriptionAmount;
      params[ApiAndParams.deviceType] = setFirstLetterUppercase(
        Platform.operatingSystem,
      );
      params[ApiAndParams.appVersion] = packageInfo.version;
      params[ApiAndParams.transactionId] = transactionId;
      params[ApiAndParams.paymentMethod] = context
          .read<PaymentMethodsProvider>()
          .selectedPaymentMethod
          .toString();
      params[ApiAndParams.type] = "subscription";
      if (useWallet) {
        params[ApiAndParams.walletUsed] = "1";
        params[ApiAndParams.walletBalance] = walletUsedAmount.toString();
      }

      Map<String, dynamic> addedTransaction = (await getAddTransactionApi(
        context: context,
        params: params,
      ));
      if (addedTransaction[ApiAndParams.status].toString() == "1") {
        // Update wallet balance if wallet was used
        /* if (useWallet) {
          Constant.session.setData(
              SessionManager.keyWalletBalance,
              transactionData[ApiAndParams.userBalance].toString(),
              true);
        } */

        isPaymentUnderProcessing = false;
        notifyListeners();
        Navigator.pop(context);
        Navigator.pushNamed(context, subscriptionSuccessScreen);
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
      message = e.toString();
      showMessage(context, message, MessageType.warning);
      isPaymentUnderProcessing = false;
      notifyListeners();
    }
  }
}

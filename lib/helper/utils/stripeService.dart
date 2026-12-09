import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:project/helper/utils/generalImports.dart';

class StripeService {
  static String? from = '';

  static Future<void> init({String? stripeId}) async {
    Stripe.publishableKey = stripeId ?? '';
  }

  static ({String id, String clientSecret})? intentFrom(
    Map<String, dynamic> response,
  ) {
    if (response[ApiAndParams.status].toString() != "1") return null;
    final Object? data = response[ApiAndParams.data];
    if (data is! Map) return null;
    final String id = data['id']?.toString() ?? '';
    final String clientSecret = data['client_secret']?.toString() ?? '';
    if (id.isEmpty || clientSecret.isEmpty) return null;
    return (id: id, clientSecret: clientSecret);
  }

  static Future<StripeTransactionResponse> payWithPaymentSheet({
    required BuildContext context,
    required Map<String, String> initiateParams,
    String? from,
    bool recordTransaction = true,
  }) async {
    try {
      final Map<String, dynamic> initiated = await getInitiatedTransactionApi(
        context: context,
        params: initiateParams,
      );
      final intent = intentFrom(initiated);
      if (intent == null) {
        final String message =
            initiated[ApiAndParams.message]?.toString() ?? '';
        if (context.mounted) {
          showMessage(
            context,
            message.isNotEmpty
                ? message
                : getTranslatedValue(context, Constant.somethingWentWrong),
            MessageType.warning,
          );
        }
        return StripeTransactionResponse(
          message: message,
          success: false,
          status: 'fail',
        );
      }
      if (!context.mounted) {
        return StripeTransactionResponse(success: false, status: 'fail');
      }

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: intent.clientSecret,
          style: Constant.session.isDark == true
              ? ThemeMode.dark
              : ThemeMode.light,
          appearance: PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              componentBackground: Theme.of(context).cardColor,
              icon: context.colors.brandBackgroundDefault,
              secondaryText: context.colors.foregroundPrimary,
              primaryText: context.colors.foregroundPrimary,
              background: Theme.of(context).scaffoldBackgroundColor,
              primary: context.colors.brandBackgroundDefault,
            ),
            primaryButton: PaymentSheetPrimaryButtonAppearance(
              colors: PaymentSheetPrimaryButtonTheme(
                dark: PaymentSheetPrimaryButtonThemeColors(
                  background: context.colors.brandBackgroundDefault,
                ),
              ),
            ),
            shapes: PaymentSheetShape(borderRadius: 10),
          ),
          merchantDisplayName: getTranslatedValue(context, appNameLabel),
        ),
      );

      await Stripe.instance.presentPaymentSheet();

      final PaymentIntent paid = await Stripe.instance.retrievePaymentIntent(
        intent.clientSecret,
      );

      if (paid.status == PaymentIntentsStatus.Succeeded ||
          paid.status == PaymentIntentsStatus.Processing ||
          paid.status == PaymentIntentsStatus.RequiresCapture) {
        if (recordTransaction && from == "wallet") {
          context.read<WalletRechargeProvider>().transactionId = intent.id;
          context.read<WalletRechargeProvider>().addWalletTransaction(
            context: context,
            walletRechargeAmount:
                initiateParams[ApiAndParams.walletAmount] ?? "",
          );
        } else if (recordTransaction && from == "subscription") {
          context.read<SubscriptionPaymentProvider>().transactionId = intent.id;
          context
              .read<SubscriptionPaymentProvider>()
              .addSubscriptionTransaction(
                context: context,
                subscriptionPlanId:
                    initiateParams[ApiAndParams.subscriptionPlanId] ?? "",
                subscriptionAmount: initiateParams[ApiAndParams.amount] ?? "",
              );
        }
        return StripeTransactionResponse(
          message: 'Transaction successful',
          success: true,
          status: paid.status.name,
          transactionId: intent.id,
        );
      }

      showMessage(
        context,
        getTranslatedValue(context, paymentCancelledByUserLabel),
        MessageType.warning,
      );
      return StripeTransactionResponse(
        message: 'Transaction failed',
        success: false,
        status: paid.status.name,
      );
    } catch (error) {
      showMessage(
        context,
        getTranslatedValue(context, paymentCancelledByUserLabel),
        MessageType.warning,
      );

      return StripeTransactionResponse(
        message: 'Transaction failed: ${error.toString()}',
        success: false,
        status: 'fail',
      );
    }
  }

  static getPlatformExceptionErrorResult(err) {
    String message = 'Something went wrong';
    if (err.code == 'cancelled') {
      message = 'Transaction cancelled';
    }

    return StripeTransactionResponse(
      message: message,
      success: false,
      status: 'cancelled',
    );
  }
}

class StripeTransactionResponse {
  final String? message, status;
  bool? success;

  /// Stripe's payment intent id, on the paths that reached one.
  ///
  /// Returned so a caller can record the transaction itself instead of relying
  /// on [StripeService] to reach into a provider and do it.
  final String? transactionId;

  StripeTransactionResponse({
    this.message,
    this.success,
    this.status,
    this.transactionId,
  });
}

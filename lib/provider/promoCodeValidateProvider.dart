import 'package:project/helper/utils/generalImports.dart';

enum PromoCodeValidateState { initial, loading, loaded, error }

class PromoCodeValidateProvider extends ChangeNotifier {
  PromoCodeValidateState promoCodeValidateState =
      PromoCodeValidateState.initial;
  String message = '';
  PromoCodeData? validatedPromoCode;

  Future<void> validatePromoCodeProvider({
    required BuildContext context,
    required String promoCode,
    required String total,
  }) async {
    promoCodeValidateState = PromoCodeValidateState.loading;
    notifyListeners();

    try {
      final Map<String, dynamic> params = {
        ApiAndParams.promoCode: promoCode,
        ApiAndParams.total: total,
      };

      final Map<String, dynamic> getData = await validatePromoCodeApi(
        context: context,
        params: params,
      );

      if (getData[ApiAndParams.status].toString() == "1") {
        validatedPromoCode = PromoCodeData.fromJson(getData['data']);
        promoCodeValidateState = PromoCodeValidateState.loaded;
      } else {
        message = getData[ApiAndParams.message].toString();
        promoCodeValidateState = PromoCodeValidateState.error;
        showMessage(context, message, MessageType.warning);
      }

      notifyListeners();
    } catch (e) {
      message = e.toString();
      promoCodeValidateState = PromoCodeValidateState.error;
      showMessage(context, message, MessageType.warning);
      notifyListeners();
    }
  }

  Future<void> revalidateAppliedPromoCode({
    required BuildContext context,
    required double total,
  }) async {
    if (total <= 0) {
      removePromoCode();
      return;
    }
    await validatePromoCodeProvider(
      context: context,
      promoCode: Constant.selectedCoupon,
      total: total.toString(),
    );
    if (promoCodeValidateState == PromoCodeValidateState.loaded) {
      applyPromoCode();
    } else {
      removePromoCode();
    }
  }

  void reset() {
    promoCodeValidateState = PromoCodeValidateState.initial;
    validatedPromoCode = null;
    message = '';
    notifyListeners();
  }

  void applyPromoCode() {
    if (validatedPromoCode == null) return;
    Constant.isPromoCodeApplied = true;
    Constant.selectedCoupon = validatedPromoCode!.promoCode;
    Constant.discountedAmount = double.parse(
      validatedPromoCode!.discountedAmount,
    );
    Constant.discount = double.parse(validatedPromoCode!.discount);
    Constant.selectedPromoCodeId = validatedPromoCode!.id.toString();
    notifyListeners();
  }

  void removePromoCode() {
    Constant.isPromoCodeApplied = false;
    Constant.selectedCoupon = "";
    Constant.discountedAmount = 0.0;
    Constant.discount = 0.0;
    Constant.selectedPromoCodeId = "0";
    validatedPromoCode = null;
    promoCodeValidateState = PromoCodeValidateState.initial;
    notifyListeners();
  }
}

import 'package:project/helper/utils/generalImports.dart';

class PaymentCancelDialog extends StatelessWidget {
  const PaymentCancelDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      elevation: 0.0,
      backgroundColor: Colors.transparent,
      child: _dialogContent(context),
    );
  }

  Widget _dialogContent(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      padding: EdgeInsets.all(screenWidth * 0.05),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10.0,
            offset: const Offset(0.0, 10.0),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: .min,
        children: <Widget>[
          // Icon
          Icon(
            Icons.cancel_outlined,
            color: context.colors.brandBackgroundDefault,
            size: screenWidth * 0.15,
          ),
          getSizedBox(height: screenHeight * 0.02),
          // Title
          CustomTextLabel(
            jsonKey: purchaseCanceledLabel,
            style: AppTypography.titleLarge.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
          getSizedBox(height: screenHeight * 0.015),
          // Message
          CustomTextLabel(
            jsonKey: purchaseHasBeenCanceledLabel,
            textAlign: TextAlign.center,
            style: AppTypography.bodyLarge.copyWith(
              color: context.colors.foregroundTertiary,
            ),
          ),
          getSizedBox(height: screenHeight * 0.025),
          // OK Button
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop();
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: screenHeight * 0.015),
              decoration: BoxDecoration(
                color: context.colors.brandBackgroundDefault,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Center(
                child: CustomTextLabel(
                  jsonKey: okLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentErrorDialog extends StatelessWidget {
  final String? errorMessage;

  const PaymentErrorDialog({Key? key, this.errorMessage}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      elevation: 0.0,
      backgroundColor: Colors.transparent,
      child: _dialogContent(context),
    );
  }

  Widget _dialogContent(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      padding: EdgeInsets.all(screenWidth * 0.05),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10.0,
            offset: const Offset(0.0, 10.0),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: .min,
        children: <Widget>[
          // Icon
          Icon(
            Icons.error_outline,
            color: Colors.red,
            size: screenWidth * 0.15,
          ),
          getSizedBox(height: screenHeight * 0.02),
          // Title
          CustomTextLabel(
            jsonKey: purchaseErrorLabel,
            style: AppTypography.titleLarge.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
          getSizedBox(height: screenHeight * 0.015),
          // Error Message
          Text(
            errorMessage ?? "An error occurred during purchase",
            textAlign: TextAlign.center,
            style: AppTypography.bodyLarge.copyWith(
              color: context.colors.foregroundTertiary,
            ),
          ),
          getSizedBox(height: screenHeight * 0.025),
          // OK Button
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop();
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: screenHeight * 0.015),
              decoration: BoxDecoration(
                color: context.colors.brandBackgroundDefault,
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Center(
                child: CustomTextLabel(
                  jsonKey: okLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

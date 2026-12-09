import 'package:project/helper/utils/generalImports.dart';

class ConfirmButtonWidget extends StatelessWidget {
  final VoidCallback voidCallback;

  const ConfirmButtonWidget({Key? key, required this.voidCallback})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      // No top inset: the address row above already carries a bottom one, and
      // stacking both left a double gap over the button.
      padding: EdgeInsetsDirectional.only(
        start: Constant.size15,
        end: Constant.size15,
        bottom: Constant.size15,
      ),
      child: gradientBtnWidget(
        context,
        10,
        title: getTranslatedValue(context, confirmLocationLabel),
        callback: voidCallback,
      ),
    );
  }
}

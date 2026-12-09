import 'package:project/helper/utils/generalImports.dart';

class QuickUseWidget extends StatelessWidget {
  const QuickUseWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Constant.session.isUserLoggedIn()
        ? Padding(
            padding: const EdgeInsetsDirectional.all(10),
            child: Row(
              children: [
                Expanded(
                  child: QuickActionButtonWidget(
                    icon: Container(
                      padding: EdgeInsetsDirectional.all(6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: defaultImg(
                        image: AppAssets.ordersIcon,
                        iconColor: context.colors.foregroundPrimary,
                        height: 23,
                        width: 23,
                      ),
                    ),
                    label: allOrdersLabel,
                    onClickAction: () {
                      Navigator.pushNamed(context, orderHistoryScreen);
                    },
                    padding: const EdgeInsetsDirectional.only(end: 5),
                    context: context,
                  ),
                ),
                // No cart tile here: the bottom bar's third slot is the cart
                // (Figma 93:2435), so this one duplicated it — and the badge
                // was the only reason this widget watched CartProvider.
                Expanded(
                  child: QuickActionButtonWidget(
                    icon: Container(
                      padding: EdgeInsetsDirectional.all(6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: defaultImg(
                        image: AppAssets.addressIcon,
                        iconColor: context.colors.foregroundPrimary,
                        height: 23,
                        width: 23,
                      ),
                    ),
                    label: addressLabel,
                    onClickAction: () => Navigator.pushNamed(
                      context,
                      addressListScreen,
                      arguments: "quick_widget",
                    ),
                    padding: const EdgeInsetsDirectional.only(start: 5),
                    context: context,
                  ),
                ),
              ],
            ),
          )
        : Container();
  }
}

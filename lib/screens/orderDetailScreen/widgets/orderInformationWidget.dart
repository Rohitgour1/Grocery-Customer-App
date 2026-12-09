import 'package:project/helper/utils/generalImports.dart';

class OrderInformationWidget extends StatelessWidget {
  final Order order;

  OrderInformationWidget({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    /* final DateTime estimatedDeliveryDate =
        DateTime.parse(order.createdAt.toString());

    estimatedDeliveryDate.add(Duration(days: Constant.estimateDeliveryDays)); */

    return Column(
      crossAxisAlignment: .start,
      mainAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        CustomTextLabel(
          jsonKey: orderInformationLabel,
          style: AppTypography.titleMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        getSizedBox(height: 10),
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.only(bottom: 10, top: 10),
          width: context.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: Theme.of(context).cardColor,
          ),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    CustomTextLabel(
                      jsonKey: orderIdLabel,
                      softWrap: true,
                      style: AppTypography.bodyLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: context.appPalette.brandSplashTint,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      padding: EdgeInsetsDirectional.only(
                        start: 10,
                        end: 10,
                        top: 5,
                        bottom: 5,
                      ),
                      child: CustomTextLabel(
                        text: "#${order.id}",
                        style: AppTypography.titleSmall.copyWith(
                          color: context.colors.brandBackgroundDefault,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (order.otp.toString() != "0" && order.otp.toString() != "null")
                getSizedBox(height: 10),
              if (order.otp.toString() != "0" &&
                  order.otp.toString() != "null" &&
                  order.orderType != "selfpickup")
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      CustomTextLabel(
                        jsonKey: orderOtpLabel,
                        softWrap: true,
                        style: AppTypography.bodyLarge.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        decoration: BoxDecoration(
                          color: context.appPalette.brandSplashTint,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        padding: EdgeInsetsDirectional.only(
                          start: 10,
                          end: 10,
                          top: 5,
                          bottom: 5,
                        ),
                        child: CustomTextLabel(
                          text: "${order.otp}",
                          style: AppTypography.titleSmall.copyWith(
                            color: context.colors.brandBackgroundDefault,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              getDivider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Row(
                      children: [
                        CustomTextLabel(jsonKey: orderPlacedOnLabel),
                        const Spacer(),
                        CustomTextLabel(
                          text: " ${order.date.toString() /* .formatDate() */}",
                          style: AppTypography.titleSmall.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        CustomTextLabel(jsonKey: estimateDeliveryDateLabel),
                        const Spacer(),
                        CustomTextLabel(
                          text:
                              " ${order.estimateDate ?? "" /* estimatedDeliveryDate.toString().formatEstimateDate() */}",
                          style: AppTypography.titleSmall.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (order.activeStatus.toString() != "1") getDivider(),
              if (order.activeStatus.toString() != "1")
                TrackMyOrderButton(status: order.status ?? []),
            ],
          ),
        ),
      ],
    );
  }
}

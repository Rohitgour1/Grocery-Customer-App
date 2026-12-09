import 'package:project/helper/utils/generalImports.dart';

class OrderBillingDetailsWidget extends StatefulWidget {
  final Order order;

  const OrderBillingDetailsWidget({super.key, required this.order});

  @override
  State<OrderBillingDetailsWidget> createState() =>
      _OrderBillingDetailsWidgetState();
}

class _OrderBillingDetailsWidgetState extends State<OrderBillingDetailsWidget> {
  bool _additionalExpanded = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    return Column(
      crossAxisAlignment: .start,
      mainAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        CustomTextLabel(
          jsonKey: billingDetailsLabel,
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                Row(
                  children: [
                    CustomTextLabel(
                      jsonKey: paymentMethodLabel,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                    const Spacer(),
                    CustomTextLabel(text: order.paymentMethod),
                  ],
                ),
                SizedBox(height: Constant.size10),
                order.transactionId!.isEmpty ||
                        order.transactionId.toString() == "0"
                    ? const SizedBox()
                    : Column(
                        children: [
                          Row(
                            children: [
                              CustomTextLabel(
                                jsonKey: transactionIdLabel,
                                style: AppTypography.labelLarge.copyWith(
                                  color: context.colors.foregroundPrimary,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  Clipboard.setData(
                                    ClipboardData(
                                      text: order.transactionId.toString(),
                                    ),
                                  );
                                  showMessage(
                                    context,
                                    getTranslatedValue(
                                      context,
                                      transactionIdCopiedLabel,
                                    ),
                                    MessageType.success,
                                  );
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CustomTextLabel(text: order.transactionId),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.copy_rounded,
                                      size: 14,
                                      color: context.colors.foregroundSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: Constant.size10),
                        ],
                      ),
                Row(
                  children: [
                    CustomTextLabel(
                      jsonKey: subtotalLabel,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                    const Spacer(),
                    CustomTextLabel(
                      text: order
                          .remainingTotal
                          ?.currency, //order.total?.currency,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: Constant.size10),
                if (order.additionalCharges!.isNotEmpty) ...[
                  GestureDetector(
                    onTap: () => setState(
                      () => _additionalExpanded = !_additionalExpanded,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              getTranslatedValue(
                                context,
                                additionalChargesLabel,
                              ),
                              style: AppTypography.labelLarge.copyWith(
                                color: context.colors.foregroundPrimary,
                                decoration: TextDecoration.underline,
                                decorationStyle: TextDecorationStyle.dotted,
                                decorationColor:
                                    context.colors.foregroundPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              _additionalExpanded
                                  ? Icons.arrow_drop_up
                                  : Icons.arrow_drop_down,
                              size: 18,
                              color: context.colors.foregroundPrimary,
                            ),
                          ],
                        ),
                        Text(
                          order.additionalCharges!
                              .fold<double>(
                                0.0,
                                (sum, c) =>
                                    sum +
                                    (double.tryParse(c.amount ?? "0") ?? 0.0),
                              )
                              .toString()
                              .currency,
                          style: AppTypography.labelLarge.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_additionalExpanded)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          order.additionalCharges!.length,
                          (index) => Padding(
                            padding: EdgeInsets.only(
                              bottom:
                                  index < order.additionalCharges!.length - 1
                                  ? 8
                                  : 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      CustomTextLabel(
                                        jsonKey: order
                                            .additionalCharges![index]
                                            .title,
                                        softWrap: true,
                                        style: AppTypography.bodyMedium
                                            .copyWith(
                                              color: context
                                                  .colors
                                                  .foregroundPrimary,
                                            ),
                                      ),
                                      GestureDetector(
                                        onTapDown: (details) async {
                                          await showMenu(
                                            color: Theme.of(
                                              context,
                                            ).scaffoldBackgroundColor,
                                            surfaceTintColor:
                                                Colors.transparent,
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: BorderRadius.all(
                                                Radius.circular(10.0),
                                              ),
                                            ),
                                            context: context,
                                            position: RelativeRect.fromLTRB(
                                              details.globalPosition.dx,
                                              details.globalPosition.dy - 60,
                                              details.globalPosition.dx,
                                              details.globalPosition.dy,
                                            ),
                                            items: [
                                              PopupMenuItem(
                                                child: CustomTextLabel(
                                                  text:
                                                      order
                                                          .additionalCharges![index]
                                                          .isRefundable!
                                                      ? getTranslatedValue(
                                                          context,
                                                          refundableLabel,
                                                        )
                                                      : getTranslatedValue(
                                                          context,
                                                          notRefundableLabel,
                                                        ),
                                                  softWrap: true,
                                                  style: AppTypography
                                                      .bodyMedium
                                                      .copyWith(
                                                        color: context
                                                            .colors
                                                            .foregroundPrimary,
                                                      ),
                                                ),
                                              ),
                                            ],
                                            elevation: 8.0,
                                          );
                                        },
                                        child: const Padding(
                                          padding: EdgeInsetsDirectional.only(
                                            start: 2,
                                          ),
                                          child: Icon(
                                            Icons.info_outline_rounded,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  order.additionalCharges![index].amount
                                      .toString()
                                      .currency,
                                  style: AppTypography.labelLarge.copyWith(
                                    color: context.colors.foregroundPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  SizedBox(height: Constant.size10),
                ],
                Row(
                  children: [
                    CustomTextLabel(
                      jsonKey: deliveryChargeLabel,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTapDown: (details) async {
                        await showMenu(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          surfaceTintColor: Colors.transparent,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(10.0),
                            ),
                          ),
                          context: context,
                          position: RelativeRect.fromLTRB(
                            details.globalPosition.dx,
                            details.globalPosition.dy - 60,
                            details.globalPosition.dx,
                            details.globalPosition.dy,
                          ),
                          items: [
                            PopupMenuItem(
                              child: CustomTextLabel(
                                text: order.isDeliveryChargeRefundable == "1"
                                    ? getTranslatedValue(
                                        context,
                                        refundableLabel,
                                      )
                                    : getTranslatedValue(
                                        context,
                                        notRefundableLabel,
                                      ),
                                softWrap: true,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: context.colors.foregroundPrimary,
                                ),
                              ),
                            ),
                          ],
                          elevation: 8.0,
                        );
                      },
                      child: const Padding(
                        padding: EdgeInsetsDirectional.only(start: 2),
                        child: Icon(Icons.info_outline_rounded, size: 18),
                      ),
                    ),
                    const Spacer(),
                    CustomTextLabel(
                      text: order.deliveryCharge?.currency,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                  ],
                ),
                if (double.parse(order.promoDiscount ?? "0.0") > 0.0)
                  SizedBox(height: Constant.size10),
                if (double.parse(order.promoDiscount ?? "0.0") > 0.0)
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextLabel(
                          textAlign: TextAlign.start,
                          text:
                              "${getTranslatedValue(context, discountLabel)}(${order.promoCode})",
                          style: AppTypography.labelLarge.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ),
                      Spacer(),
                      Expanded(
                        child: CustomTextLabel(
                          textAlign: TextAlign.end,
                          text: "-${order.promoDiscount?.currency}",
                          style: AppTypography.labelLarge.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (double.parse(order.walletBalance ?? "0.0") > 0.0)
                  SizedBox(height: Constant.size10),
                if (double.parse(order.walletBalance ?? "0.0") > 0.0)
                  Row(
                    children: [
                      CustomTextLabel(
                        text: "${getTranslatedValue(context, walletLabel)}",
                        style: AppTypography.labelLarge.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                      const Spacer(),
                      CustomTextLabel(
                        text: "-${order.walletBalance?.currency}",
                        style: AppTypography.labelLarge.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ],
                  ),
                SizedBox(height: Constant.size10),
                Row(
                  children: [
                    CustomTextLabel(
                      jsonKey: totalLabel,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                    const Spacer(),
                    CustomTextLabel(
                      text: order
                          .remainingFinal
                          ?.currency, //order.finalTotal?.currency,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.brandBackgroundDefault,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

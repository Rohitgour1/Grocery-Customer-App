import 'package:project/helper/utils/generalImports.dart';

class OrderProductsWidget extends StatelessWidget {
  final Order order;
  final VoidCallback voidCallback;
  final String from;

  const OrderProductsWidget({
    super.key,
    required this.order,
    required this.voidCallback,
    required this.from,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        CustomTextLabel(
          jsonKey: productsLabel,
          style: AppTypography.titleMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        getSizedBox(height: 10),
        Consumer<CurrentOrderProvider>(
          builder: (context, currentOrderProvider, child) {
            return Column(
              children: List.generate(order.items?.length ?? 0, (index) {
                OrderItem? orderItem = order.items?[index];
                return Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  padding: EdgeInsetsDirectional.all(10),
                  margin: EdgeInsetsDirectional.only(bottom: 10),
                  child: Column(
                    mainAxisSize: .min,
                    children: [
                      Row(
                        crossAxisAlignment: .start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: setNetworkImg(
                              boxFit: BoxFit.cover,
                              image: orderItem?.imageUrl ?? "",
                              width: 90,
                              height: 90,
                            ),
                          ),
                          getSizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: .start,
                              mainAxisAlignment: .start,
                              children: [
                                CustomTextLabel(
                                  text: orderItem?.productName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelLarge.copyWith(
                                    color: context.colors.foregroundPrimary,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                CustomTextLabel(
                                  text: "x ${orderItem?.quantity}",
                                ),
                                const SizedBox(height: 5),
                                CustomTextLabel(
                                  text: orderItem?.measurementLabel ?? "",
                                  style: TextStyle(
                                    color: context.colors.foregroundTertiary,
                                  ),
                                ),
                                // What was actually ordered — two lines of the
                                // same product differ only by their add-ons, so
                                // naming them is what makes the order readable.
                                if ((orderItem?.selectedAddons ?? []).isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  CustomTextLabel(
                                    text: orderItem!.selectedAddons!
                                        .map((AddonOption a) => a.name)
                                        .join(", "),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSmall.copyWith(
                                      color: context.colors.foregroundSecondary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 5),
                                CustomTextLabel(
                                  // Add-ons were charged per unit on top of the
                                  // product price, so the line prints the sum.
                                  text:
                                      "${(((double.tryParse(orderItem?.discountedPrice ?? '0') ?? 0) > 0 ? (double.tryParse(orderItem?.discountedPrice ?? '0') ?? 0) : (double.tryParse(orderItem?.price ?? '0') ?? 0)) + (orderItem?.addonPrice ?? 0)).toString().currency}",
                                  style: AppTypography.labelLarge.copyWith(
                                    color:
                                        context.colors.brandBackgroundDefault,
                                  ),
                                ),
                                if (from == "previousOrders")
                                  Row(
                                    mainAxisAlignment: .spaceBetween,
                                    crossAxisAlignment: .center,
                                    children: [
                                      Flexible(
                                        child: Builder(
                                          builder: (context) {
                                            return Column(
                                              children: [
                                                if (orderItem
                                                            ?.cancelableStatus ==
                                                        "1" &&
                                                    orderItem?.activeStatus !=
                                                        "7")
                                                  CancelProductButton(
                                                    context: context,
                                                    order: order,
                                                    orderItem: orderItem!,
                                                    voidCallback: voidCallback,
                                                  ),
                                                /* if (orderItem?.returnStatus == "1" &&
                                                  orderItem?.activeStatus != "8" &&
                                                  orderItem?.activeStatus != "7" &&
                                                  orderItem?.returnRequested != "1" &&
                                                  orderItem?.returnRequested != "3") */
                                                ((int.tryParse(
                                                              orderItem
                                                                      ?.activeStatus
                                                                      .toString() ??
                                                                  '0',
                                                            ) ==
                                                            6) &&
                                                        (int.tryParse(
                                                              orderItem
                                                                      ?.returnStatus
                                                                      .toString() ??
                                                                  '0',
                                                            ) ==
                                                            1) &&
                                                        (orderItem?.returnRequested ==
                                                                null ||
                                                            orderItem
                                                                    ?.returnRequested ==
                                                                "null" ||
                                                            orderItem
                                                                    ?.returnRequested
                                                                    .toString() ==
                                                                "0" ||
                                                            (orderItem
                                                                    ?.returnRequested
                                                                    ?.toString()
                                                                    .trim()
                                                                    .isEmpty ??
                                                                true)))
                                                    ? ReturnProductButton(
                                                        orderItemId: orderItem!
                                                            .id
                                                            .toString(),
                                                        context: context,
                                                        order: order,
                                                        voidCallback:
                                                            voidCallback,
                                                      )
                                                    : const SizedBox.shrink(),
                                                if (orderItem?.activeStatus ==
                                                    "7")
                                                  Align(
                                                    alignment:
                                                        Alignment.topLeft,
                                                    child: CustomTextLabel(
                                                      jsonKey:
                                                          orderStatusCancelledLabel,
                                                      style: TextStyle(
                                                        color: context
                                                            .colors
                                                            .statusErrorDefault,
                                                      ),
                                                    ),
                                                  ),
                                                if (orderItem?.activeStatus ==
                                                    "7")
                                                  Align(
                                                    alignment:
                                                        Alignment.topLeft,
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            top: 4.0,
                                                          ),
                                                      child: RichText(
                                                        text: TextSpan(
                                                          children: [
                                                            TextSpan(
                                                              text:
                                                                  "${getTranslatedValue(context, cancellationReasonLabel)}: ",
                                                              style: AppTypography
                                                                  .titleSmall
                                                                  .copyWith(
                                                                    color: context
                                                                        .colors
                                                                        .statusErrorDefault,
                                                                  ),
                                                            ),
                                                            TextSpan(
                                                              text:
                                                                  "${orderItem!.cancellationReason ?? ""}",
                                                              style: AppTypography
                                                                  .bodyMedium
                                                                  .copyWith(
                                                                    color: context
                                                                        .colors
                                                                        .statusErrorDefault,
                                                                  ),
                                                            ),
                                                          ],
                                                        ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  ),
                                                returnStatusWidget(
                                                  context,
                                                  orderItem,
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                      !order.productRating!
                                          ? const SizedBox.shrink()
                                          : (orderItem!.itemRating!.isNotEmpty)
                                          ? (orderItem.itemRating?.first.rate
                                                        .toString() !=
                                                    "0")
                                                ? GestureDetector(
                                                    onTap: () {
                                                      openRatingDialog(
                                                        order: order,
                                                        index: index,
                                                        context: context,
                                                      ).then((value) {
                                                        voidCallback.call();
                                                      });
                                                    },
                                                    child: Row(
                                                      mainAxisSize: .min,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .star_rate_rounded,
                                                          color: Colors.amber,
                                                        ),
                                                        getSizedBox(width: 5),
                                                        CustomTextLabel(
                                                          text:
                                                              orderItem
                                                                  .itemRating!
                                                                  .isNotEmpty
                                                              ? orderItem
                                                                    .itemRating
                                                                    ?.first
                                                                    .rate
                                                              : "0",
                                                          style: AppTypography
                                                              .titleSmall
                                                              .copyWith(
                                                                color: context
                                                                    .colors
                                                                    .foregroundTertiary,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  )
                                                : !order.productRating!
                                                ? const SizedBox.shrink()
                                                : (orderItem.activeStatus !=
                                                          "7" &&
                                                      orderItem.activeStatus !=
                                                          "8")
                                                ? gradientBtnWidget(
                                                    context,
                                                    5,
                                                    callback: () {
                                                      openRatingDialog(
                                                        order: order,
                                                        index: index,
                                                        context: context,
                                                      ).then((value) {
                                                        voidCallback.call();
                                                      });
                                                    },
                                                    otherWidgets:
                                                        CustomTextLabel(
                                                          jsonKey:
                                                              writeAReviewLabel,
                                                          style: AppTypography
                                                              .titleSmall
                                                              .copyWith(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                        ),
                                                    height: 30,
                                                    width: context.width * 0.30,
                                                  )
                                                : const SizedBox.shrink()
                                          : !order.productRating!
                                          ? const SizedBox.shrink()
                                          : (orderItem.activeStatus != "7" &&
                                                orderItem.activeStatus != "8")
                                          ? gradientBtnWidget(
                                              context,
                                              5,
                                              callback: () {
                                                openRatingDialog(
                                                  order: order,
                                                  index: index,
                                                  context: context,
                                                ).then((value) {
                                                  voidCallback.call();
                                                });
                                              },
                                              otherWidgets: CustomTextLabel(
                                                jsonKey: writeAReviewLabel,
                                                style: AppTypography.titleSmall
                                                    .copyWith(
                                                      color: Colors.white,
                                                    ),
                                              ),
                                              height: 30,
                                              width: context.width * 0.30,
                                            )
                                          : const SizedBox.shrink(),
                                    ],
                                  ),
                                if (from != "previousOrders")
                                  Builder(
                                    builder: (context) {
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (orderItem?.cancelableStatus ==
                                                  "1" &&
                                              orderItem?.activeStatus != "7")
                                            CancelProductButton(
                                              context: context,
                                              order: order,
                                              orderItem: orderItem!,
                                              voidCallback: voidCallback,
                                            ),
                                          /* if (orderItem?.returnStatus == "1" &&
                                              orderItem?.activeStatus != "8" &&
                                              orderItem?.activeStatus != "7" &&
                                              orderItem?.returnRequested != "1" &&
                                              orderItem?.returnRequested != "3") */
                                          ((int.tryParse(
                                                        orderItem?.activeStatus
                                                                .toString() ??
                                                            '0',
                                                      ) ==
                                                      6) &&
                                                  (int.tryParse(
                                                        orderItem?.returnStatus
                                                                .toString() ??
                                                            '0',
                                                      ) ==
                                                      1) &&
                                                  (orderItem?.returnRequested ==
                                                          null ||
                                                      orderItem
                                                              ?.returnRequested ==
                                                          "null" ||
                                                      orderItem?.returnRequested
                                                              .toString() ==
                                                          "0" ||
                                                      (orderItem
                                                              ?.returnRequested
                                                              ?.toString()
                                                              .trim()
                                                              .isEmpty ??
                                                          true)))
                                              ? ReturnProductButton(
                                                  orderItemId: orderItem!.id
                                                      .toString(),
                                                  context: context,
                                                  order: order,
                                                  voidCallback: voidCallback,
                                                )
                                              : const SizedBox.shrink(),
                                          if (orderItem?.activeStatus == "7")
                                            CustomTextLabel(
                                              jsonKey:
                                                  orderStatusCancelledLabel,
                                              style: TextStyle(
                                                color: context
                                                    .colors
                                                    .statusErrorDefault,
                                              ),
                                            ),
                                          if (orderItem?.activeStatus == "7")
                                            Align(
                                              alignment: Alignment.topLeft,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 4.0,
                                                ),
                                                child: RichText(
                                                  text: TextSpan(
                                                    children: [
                                                      TextSpan(
                                                        text:
                                                            "${getTranslatedValue(context, cancellationReasonLabel)}: ",
                                                        style: AppTypography
                                                            .titleSmall
                                                            .copyWith(
                                                              color: context
                                                                  .colors
                                                                  .statusErrorDefault,
                                                            ),
                                                      ),
                                                      TextSpan(
                                                        text:
                                                            "${orderItem!.cancellationReason ?? ""}",
                                                        style: AppTypography
                                                            .bodyMedium
                                                            .copyWith(
                                                              color: context
                                                                  .colors
                                                                  .statusErrorDefault,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                          returnStatusWidget(
                                            context,
                                            orderItem,
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      orderItem?.activeStatus == "8"
                          ? getDivider()
                          : const SizedBox(),
                      orderItem?.activeStatus == "8"
                          ? Row(
                              children: [
                                CustomTextLabel(
                                  text: getTranslatedValue(
                                    context,
                                    totalRefundedLabel,
                                  ),
                                  style: AppTypography.titleSmall.copyWith(
                                    color: context.colors.foregroundPrimary,
                                  ),
                                ),
                                const Spacer(),
                                CustomTextLabel(
                                  text: orderItem
                                      ?.refundAmount!
                                      .currency, //orderItem?.subTotal!.currency,
                                  style: AppTypography.titleSmall.copyWith(
                                    color:
                                        context.colors.brandBackgroundDefault,
                                  ),
                                ),
                              ],
                            )
                          : const SizedBox(),
                    ],
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }
}

/// Which of the order pill's four tones a return state reads.
///
/// The return flow has no design of its own, so it borrows the tones from
/// `OrderStatusChip` (Figma `1826:5285`) on the same reasoning: awaiting a
/// decision is warning, in progress is information, a terminal good outcome is
/// success, a terminal bad one is error. No new colours — every one of these
/// already exists as a Kigen status token.
///
/// Replaces the seven literal hexes that used to sit in `AppPalette`, which
/// followed neither the admin palette nor dark mode. Exhaustive by
/// construction, unlike the map it replaces: that was keyed 1, 3–8 and every
/// read was a `!` on a possible miss.
OrderStatusTone _returnStatusTone(int code) => switch (code) {
  3 => OrderStatusTone.error, // rejected by seller
  7 => OrderStatusTone.error, // cancelled by delivery boy
  4 => OrderStatusTone.information, // delivery boy assigned
  5 => OrderStatusTone.information, // out for pickup
  6 => OrderStatusTone.success, // item received
  8 => OrderStatusTone.success, // returned to seller
  _ => OrderStatusTone.warning, // 1 — requested, waiting on the seller
};

Widget returnStatusWidget(BuildContext context, OrderItem? product) {
  final int code = int.tryParse(product?.returnRequested ?? "0") ?? 0;
  final Color statusColor = _returnStatusTone(code).foreground(context.colors);

  switch (code) {
    case 1:
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          statusText(returnRequestedLabel, statusColor),
          CustomTextLabel(
            text:
                "${getTranslatedValue(context, returnReasonLabel)}: ${product?.returnReason}",
            style: AppTypography.labelSmall.copyWith(color: statusColor),
          ),
        ],
      );
    case 3:
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          statusText(returnRejectedLabel, statusColor),
          Text(
            "Seller Note: ${product?.returnRemarks}",
            style: AppTypography.labelSmall,
          ),
        ],
      );
    case 4:
      return statusText(deliveryBoyAssignedLabel, statusColor);
    case 5:
      return statusText(outForPickupLabel, statusColor);
    case 6:
      return statusText(itemReceivedLabel, statusColor);
    case 7:
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          statusText(cancelledByDeliveryBoyLabel, statusColor),
          Text(
            "Seller Note: ${product?.cancellationReason}",
            style: AppTypography.labelSmall,
          ),
        ],
      );
    case 8:
      return statusText(itemReturnedToSellerLabel, statusColor);
    default:
      return SizedBox();
  }
}

Widget statusText(String text, Color color) {
  return CustomTextLabel(
    jsonKey: text,
    style: TextStyle(color: color),
  );
}

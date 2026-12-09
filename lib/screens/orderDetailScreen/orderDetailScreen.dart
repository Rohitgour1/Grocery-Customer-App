import 'package:project/helper/utils/generalImports.dart';

import 'package:project/screens/orderDetailScreen/widgets/orderBillingDetailsWidget.dart';
import 'package:project/screens/orderDetailScreen/widgets/orderDeliveryAddressWidget.dart';
import 'package:project/screens/orderDetailScreen/widgets/orderInformationWidget.dart';
import 'package:project/screens/orderDetailScreen/widgets/orderInvoiceWidget.dart';
import 'package:project/screens/orderDetailScreen/widgets/orderPrescriptionWidget.dart';
import 'package:project/screens/orderDetailScreen/widgets/orderProductsWidget.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  final String from;
  final Order? initialOrder;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    required this.from,
    this.initialOrder,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? order;

  @override
  void initState() {
    super.initState();
    order = widget.initialOrder;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        callApi();
      }
    });
  }

  Future callApi() async {
    if (!mounted) return;
    try {
      final value = await context.read<CurrentOrderProvider>().getCurrentOrder(
        params: {ApiAndParams.orderId: widget.orderId},
        context: context,
      );
      if (mounted && value is Order) {
        setState(() {
          order = value;
        });
      }
    } catch (_) {
      // Handled in provider
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        } else {
          Navigator.pop(context, order);
        }
      },
      child: Scaffold(
        appBar: getAppBar(
          context: context,
          title: CustomTextLabel(
            jsonKey: orderSummaryLabel,
            style: TextStyle(color: context.colors.foregroundPrimary),
          ),
        ),
        body: Consumer<CurrentOrderProvider>(
          builder: (context, currentOrderProvider, child) {
            final currentOrder = order;
            if ((currentOrderProvider.currentOrderState ==
                        CurrentOrderState.loaded ||
                    currentOrderProvider.currentOrderState ==
                        CurrentOrderState.silentLoading) &&
                currentOrder != null) {
              return RefreshIndicator(
                onRefresh: () async => callApi(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // Order details container
                        OrderInformationWidget(order: currentOrder),
                        // Order Note
                        if (currentOrder.orderNote.toString() != "" &&
                            currentOrder.orderNote.toString() != "null")
                          Container(
                            width: context.width,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: 10.0,
                                    top: 10.0,
                                  ),
                                  child: CustomTextLabel(
                                    jsonKey: orderNoteTitleLabel,
                                    softWrap: true,
                                    style: AppTypography.titleMedium.copyWith(
                                      color: context.colors.foregroundPrimary,
                                    ),
                                  ),
                                ),
                                getDivider(),
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: 10.0,
                                    bottom: 10.0,
                                  ),
                                  child: CustomTextLabel(
                                    text: "${currentOrder.orderNote}",
                                    style: AppTypography.labelLarge.copyWith(
                                      color: context.colors.foregroundPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        // Download invoice button
                        OrderInvoiceWidget(order: currentOrder),
                        // Order details container
                        OrderProductsWidget(
                          order: currentOrder,
                          voidCallback: () {
                            callApi();
                          },
                          from: widget.from,
                        ),
                        OrderPrescriptionWidget(order: currentOrder),
                        // Delivery address container
                        OrderDeliveryAddressWidget(
                          order: currentOrder,
                          from: widget.from,
                        ),
                        // Billing details container
                        OrderBillingDetailsWidget(order: currentOrder),
                      ],
                    ),
                  ),
                ),
              );
            } else if (currentOrderProvider.currentOrderState ==
                CurrentOrderState.loading) {
              return ListView(
                children: List.generate(20, (index) {
                  return CustomShimmer(
                    height: 120,
                    width: context.width,
                    borderRadius: 10,
                    margin: EdgeInsetsDirectional.only(
                      top: 10,
                      start: 10,
                      end: 10,
                    ),
                  );
                }),
              );
            } else {
              // Wrapped in a RefreshIndicator (DefaultBlank self-scrolls) so the
              // error screen can also be pulled to refresh.
              return setRefreshIndicator(
                refreshCallback: () async => callApi(),
                child: DefaultBlankItemMessageScreen(
                  image: AppAssets.somethingWentWrongIcon,
                  title: getTranslatedValue(
                    context,
                    somethingWentWrongTitleLabel,
                  ),
                  description: getTranslatedValue(
                    context,
                    somethingWentWrongDescriptionLabel,
                  ),
                  buttonTitle: getTranslatedValue(context, tryAgainLabel),
                  callback: () async {
                    callApi();
                  },
                ),
              );
            }
          },
        ),
      ),
    );
  }
}

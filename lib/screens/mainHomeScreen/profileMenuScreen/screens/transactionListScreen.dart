import 'package:project/helper/utils/generalImports.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({Key? key}) : super(key: key);

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  ScrollController scrollController = ScrollController();
  bool _isLoadingMore = false;

  scrollListener() {
    // nextPageTrigger will have a value equivalent to 70% of the list size.
    var nextPageTrigger = 0.7 * scrollController.position.maxScrollExtent;

    // _scrollController fetches the next paginated data when the current position of the user on the screen has surpassed
    if (scrollController.position.pixels > nextPageTrigger) {
      if (mounted) {
        final provider = context.read<TransactionProvider>();
        // Only load more if there's more data and not currently loading
        if (provider.hasMoreData && !_isLoadingMore) {
          loadMoreData();
        }
      }
    }
  }

  Future<void> loadMoreData() async {
    if (_isLoadingMore) return;

    _isLoadingMore = true;
    try {
      await context.read<TransactionProvider>().getTransactionProvider(
        params: {},
        context: context,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      } else {
        _isLoadingMore = false;
      }
    }
  }

  @override
  void dispose() {
    scrollController.removeListener(scrollListener);
    scrollController.dispose();
    Constant.resetTempFilters();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _isLoadingMore = false;

    Future.delayed(Duration.zero).then((value) {
      context.read<TransactionProvider>().getTransactionProvider(
        params: {},
        context: context,
      );
    });

    scrollController.addListener(scrollListener);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(
        context: context,
        title: CustomTextLabel(
          jsonKey: transactionsLabel,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
      ),
      body: setRefreshIndicator(
        refreshCallback: () {
          context.read<CartListProvider>().getAllCartItems(context: context);
          context.read<TransactionProvider>().offset = 0;
          context.read<TransactionProvider>().transactions = [];
          _isLoadingMore = false;
          return context.read<TransactionProvider>().getTransactionProvider(
            params: {},
            context: context,
          );
        },
        child: SingleChildScrollView(
          // Always overscrollable so pull-to-refresh works on an empty list.
          physics: const AlwaysScrollableScrollPhysics(),
          controller: scrollController,
          padding: EdgeInsets.zero,
          child: Consumer<TransactionProvider>(
            builder: (context, transactionProvider, _) {
              if (transactionProvider.itemsState == TransactionState.loading) {
                return getTransactionListShimmer();
              } else if (transactionProvider.itemsState ==
                      TransactionState.loaded ||
                  transactionProvider.itemsState ==
                      TransactionState.loadingMore) {
                List<TransactionData> transactions =
                    transactionProvider.transactions;
                return Column(
                  children: [
                    ...List.generate(transactions.length, (index) {
                      return getTransactionItemWidget(transactions[index]);
                    }),
                    if (transactionProvider.itemsState ==
                        TransactionState.loadingMore)
                      Container(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(),
                      ),
                  ],
                );
              } else {
                return DefaultBlankItemMessageScreen(
                  scrollable: false,
                  image: AppAssets.noTransactionIcon,
                  title: emptyTransactionListLabel,
                  description: emptyTransactionDescriptionLabel,
                );
              }
            },
          ),
        ),
      ),
    );
  }

  void _copyTransactionId(String txnId) {
    if (txnId.isEmpty || txnId == "null") return;
    Clipboard.setData(ClipboardData(text: txnId));
    showMessage(
      context,
      getTranslatedValue(context, transactionIdCopiedLabel),
      MessageType.success,
    );
  }

  getTransactionItemWidget(TransactionData transaction) {
    return Container(
      padding: EdgeInsets.all(Constant.size10),
      margin: EdgeInsets.symmetric(
        vertical: Constant.size5,
        horizontal: Constant.size10,
      ),
      decoration: DesignConfig.boxDecoration(Theme.of(context).cardColor, 10),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisAlignment: .start,
        children: [
          Row(
            mainAxisAlignment: .spaceBetween,
            crossAxisAlignment: .center,
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _copyTransactionId(transaction.txnId),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: CustomTextLabel(
                          text:
                              "${getTranslatedValue(context, idLabel)} #${transaction.txnId}",
                          softWrap: true,
                          style: AppTypography.labelLarge.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: context.colors.foregroundSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              getSizedBox(width: Constant.size5),
              Container(
                padding: EdgeInsets.symmetric(
                  vertical: Constant.size5,
                  horizontal: Constant.size7,
                ),
                decoration: DesignConfig.boxDecoration(
                  transaction.status.toLowerCase() == "success"
                      ? Colors.green.withValues(alpha: 0.1)
                      : context.colors.statusErrorDefault.withValues(
                          alpha: 0.1,
                        ),
                  5,
                  bordercolor: transaction.status.toLowerCase() == "success"
                      ? Colors.green
                      : context.colors.statusErrorDefault,
                  isboarder: true,
                  borderwidth: 1,
                ),
                child: CustomTextLabel(
                  text: getTranslatedValue(
                    context,
                    transaction.status.toLowerCase(),
                  ),
                  style: TextStyle(
                    color: transaction.status.toLowerCase() == "success"
                        ? Colors.green
                        : context.colors.statusErrorDefault,
                  ),
                ),
              ),
            ],
          ),
          getSizedBox(height: Constant.size5),
          getDivider(
            height: 1,
            color: context.colors.borderDefault,
            thickness: 0,
          ),
          getSizedBox(height: Constant.size5),
          CustomTextLabel(
            jsonKey: paymentMethodLabel,
            style: TextStyle(color: context.colors.foregroundTertiary),
            softWrap: true,
          ),
          getSizedBox(height: Constant.size2),
          CustomTextLabel(
            text: getTranslatedValue(context, transaction.type.toLowerCase()),
            style: AppTypography.labelLarge.copyWith(
              color: context.colors.foregroundPrimary,
            ),
            softWrap: true,
          ),
          getSizedBox(height: Constant.size20),
          CustomTextLabel(
            jsonKey: dateAndTimeLabel,
            style: TextStyle(color: context.colors.foregroundTertiary),
            softWrap: true,
          ),
          getSizedBox(height: Constant.size2),
          CustomTextLabel(
            text: transaction.createdAt.toString() /* .formatDate() */,
            style: AppTypography.labelLarge.copyWith(
              color: context.colors.foregroundPrimary,
            ),
            softWrap: true,
          ),
          getSizedBox(height: Constant.size5),
          getDivider(
            height: 1,
            color: context.colors.borderDefault,
            thickness: 0,
          ),
          getSizedBox(height: Constant.size5),
          Row(
            mainAxisAlignment: .spaceBetween,
            crossAxisAlignment: .center,
            children: [
              CustomTextLabel(
                jsonKey: amountLabel,
                style: AppTypography.labelLarge.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
                softWrap: true,
              ),
              CustomTextLabel(
                text: transaction.amount.currency,
                style: AppTypography.titleSmall.copyWith(
                  color: context.colors.brandBackgroundDefault,
                ),
                softWrap: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  getTransactionListShimmer() {
    return Column(
      children: List.generate(20, (index) => transactionItemShimmer()),
    );
  }

  transactionItemShimmer() {
    return CustomShimmer(
      margin: EdgeInsets.symmetric(
        vertical: Constant.size10,
        horizontal: Constant.size10,
      ),
      height: 180,
      width: context.width,
    );
  }
}

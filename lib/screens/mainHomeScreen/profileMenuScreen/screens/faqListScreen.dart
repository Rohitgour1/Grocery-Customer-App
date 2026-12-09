import 'package:project/helper/utils/generalImports.dart';

class FaqListScreen extends StatefulWidget {
  const FaqListScreen({Key? key}) : super(key: key);

  @override
  State<FaqListScreen> createState() => _FaqListScreenState();
}

class _FaqListScreenState extends State<FaqListScreen> {
  ScrollController scrollController = ScrollController();
  bool _isLoadingMore = false;

  scrollListener() {
    // nextPageTrigger will have a value equivalent to 70% of the list size.
    var nextPageTrigger = 0.7 * scrollController.position.maxScrollExtent;

    // _scrollController fetches the next paginated data when the current position of the user on the screen has surpassed
    if (scrollController.position.pixels > nextPageTrigger) {
      if (mounted) {
        final provider = context.read<FaqProvider>();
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
      await context.read<FaqProvider>().getFaqProvider(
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
  void initState() {
    super.initState();
    _isLoadingMore = false;

    Future.delayed(Duration.zero).then((value) {
      context.read<FaqProvider>().getFaqProvider(params: {}, context: context);
    });

    scrollController.addListener(scrollListener);
  }

  @override
  void dispose() {
    scrollController.removeListener(scrollListener);
    scrollController.dispose();
    Constant.resetTempFilters();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(
        context: context,
        title: CustomTextLabel(
          jsonKey: faqLabel,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
      ),
      body: setRefreshIndicator(
        refreshCallback: () {
          context.read<CartListProvider>().getAllCartItems(context: context);
          context.read<FaqProvider>().offset = 0;
          context.read<FaqProvider>().faqs = [];
          _isLoadingMore = false;
          return context.read<FaqProvider>().getFaqProvider(
            params: {},
            context: context,
          );
        },
        child: SingleChildScrollView(
          // Always overscrollable so pull-to-refresh works on an empty FAQ list.
          physics: const AlwaysScrollableScrollPhysics(),
          controller: scrollController,
          padding: EdgeInsets.zero,
          child: Consumer<FaqProvider>(
            builder: (context, faqProvider, _) {
              List<FAQ> faqs = faqProvider.faqs;
              if (faqProvider.itemsState == FaqState.initial ||
                  faqProvider.itemsState == FaqState.loading) {
                return getFaqListShimmer();
              } else if (faqProvider.itemsState == FaqState.loaded ||
                  faqProvider.itemsState == FaqState.loadingMore) {
                return Column(
                  children: [
                    ...List.generate(faqs.length, (index) {
                      return getFaqExpandableItem(faqs[index]);
                    }),
                    if (faqProvider.itemsState == FaqState.loadingMore)
                      Container(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(),
                      ),
                  ],
                );
              } else {
                return DefaultBlankItemMessageScreen(
                  scrollable: false,
                  image: AppAssets.noFaqIcon,
                  title: noFaqFoundTitleLabel,
                  description: noFaqFoundMessageLabel,
                );
              }
            },
          ),
        ),
      ),
    );
  }

  getFaqExpandableItem(FAQ faq) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      decoration: DesignConfig.boxDecoration(Theme.of(context).cardColor, 10),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent, // Remove top & bottom lines
        ),
        child: ExpansionTile(
          initiallyExpanded: faq.isExpanded,
          onExpansionChanged: (bool expanded) {
            setState(() => faq.isExpanded = expanded);
          },
          title: CustomTextLabel(
            text: faq.translations?.question ?? "",
            style: TextStyle(color: context.colors.foregroundPrimary),
          ),
          trailing: Icon(
            faq.isExpanded ? Icons.remove : Icons.add,
            color: context.colors.foregroundPrimary,
          ),
          children: [
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: Constant.size30,
                top: Constant.size5,
                bottom: Constant.size10,
                end: Constant.size10,
              ),
              child: Align(
                alignment: Alignment.topLeft,
                child: CustomTextLabel(text: faq.translations?.answer ?? ""),
              ),
            ),
          ],
        ),
      ),
    );
  }

  getFaqListShimmer() {
    return Column(children: List.generate(20, (index) => faqItemShimmer()));
  }

  faqItemShimmer() {
    return CustomShimmer(
      margin: EdgeInsets.symmetric(
        vertical: Constant.size5,
        horizontal: Constant.size10,
      ),
      height: 50,
      width: context.width,
    );
  }
}

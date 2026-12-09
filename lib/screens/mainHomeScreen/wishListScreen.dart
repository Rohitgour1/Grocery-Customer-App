import 'package:project/helper/utils/generalImports.dart';

class WishListScreen extends StatefulWidget {
  /// Supplied when this screen is hosted by a tab that owns the controller.
  /// Null when pushed as its own route, in which case the state creates and
  /// disposes one itself.
  final ScrollController? scrollController;

  const WishListScreen({Key? key, this.scrollController}) : super(key: key);

  @override
  State<WishListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<WishListScreen> {
  // Active module id this screen last loaded for. The wishlist tab is kept
  // alive in IndexedStack, so initState runs only once; this lets build()
  // detect a module switch and refetch the wishlist for the new module.
  String _loadedModuleId = "";

  late final ScrollController _scrollController;

  /// Only a controller this state created may be disposed here — a host-owned
  /// one outlives the screen and is reused after a refresh.
  bool get _ownsController => widget.scrollController == null;

  scrollListener() {
    // nextPageTrigger will have a value equivalent to 70% of the list size.
    var nextPageTrigger = 0.7 * _scrollController.position.maxScrollExtent;

    // _scrollController fetches the next paginated data when the current position of the user on the screen has surpassed
    if (_scrollController.position.pixels > nextPageTrigger) {
      if (mounted) {
        if (context.read<ProductWishListProvider>().hasMoreData) {
          callApi(isReset: false);
        }
      }
    }
  }

  @override
  void dispose() {
    try {
      _scrollController.removeListener(scrollListener);
      // A host-owned controller is reused when the tab is refreshed (key regen
      // recreates the widget), so only dispose one this state created.
      if (_ownsController) _scrollController.dispose();
      Constant.resetTempFilters();
    } catch (_) {}
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadedModuleId = Constant.session.getModuleId();
    _scrollController = widget.scrollController ?? ScrollController();

    Future.delayed(Duration.zero).then((value) async {
      try {
        if (mounted) {
          //fetch productList from api
          _scrollController.addListener(scrollListener);

          callApi(isReset: true);
        }
      } catch (_) {}
    });
  }

  callApi({required isReset}) async {
    if (Constant.session.isUserLoggedIn()) {
      if (isReset) {
        context.read<ProductWishListProvider>().offset = 0;
        context.read<ProductWishListProvider>().wishlistProducts = [];
      }
      Map<String, String> params = await Constant.getProductsDefaultParams();

      await context.read<ProductWishListProvider>().getProductWishListProvider(
        context: context,
        params: params,
      );
    } else {
      setState(() {
        context.read<ProductWishListProvider>().productWishListState =
            ProductWishListState.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // The wishlist tab is kept alive in IndexedStack, so initState won't re-run
    // on a module switch. Watch the active module and refetch when it changes
    // so we never show another module's wishlist.
    final String activeModuleId = context
        .watch<ModuleProvider>()
        .activeModuleId;
    if (activeModuleId != _loadedModuleId) {
      _loadedModuleId = activeModuleId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) callApi(isReset: true);
      });
    }
    return Scaffold(
      appBar: getAppBar(
        context: context,
        centerTitle: true,
        title: CustomTextLabel(
          jsonKey: wishListLabel,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
        actions: [setNotificationIcon(context: context)],
        // Shown only when pushed as its own route; as a tab there is nothing
        // to go back to.
        showBackButton: _ownsController,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              getSearchWidget(context: context),
              getSizedBox(height: Constant.size10),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: Constant.size10),
                child: GestureDetector(
                  onTap: () {
                    context
                        .read<ProductChangeListingTypeProvider>()
                        .changeListingType();
                  },
                  child:
                      context
                          .watch<ProductWishListProvider>()
                          .wishlistProducts
                          .isNotEmpty
                      ? Card(
                          margin: EdgeInsets.zero,
                          color: Theme.of(context).cardColor,
                          surfaceTintColor: Theme.of(context).cardColor,
                          elevation: 0,
                          child: Row(
                            mainAxisAlignment: .center,
                            children: [
                              defaultImg(
                                image:
                                    context
                                            .watch<
                                              ProductChangeListingTypeProvider
                                            >()
                                            .getListingType() ==
                                        false
                                    ? AppAssets.gridViewIcon
                                    : AppAssets.listViewIcon,
                                height: 17,
                                width: 17,
                                padding: const EdgeInsetsDirectional.only(
                                  top: 7,
                                  bottom: 7,
                                  end: 7,
                                ),
                                iconColor: Theme.of(context).primaryColor,
                              ),
                              CustomTextLabel(
                                text:
                                    context
                                            .watch<
                                              ProductChangeListingTypeProvider
                                            >()
                                            .getListingType() ==
                                        false
                                    ? getTranslatedValue(context, gridViewLabel)
                                    : getTranslatedValue(
                                        context,
                                        listViewLabel,
                                      ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              // Breathing room between the grid/list toggle and the first
              // product so the list doesn't sit flush against the toggle.
              getSizedBox(height: Constant.size10),
              Expanded(
                child: setRefreshIndicator(
                  refreshCallback: () async {
                    context.read<CartListProvider>().getAllCartItems(
                      context: context,
                    );
                    callApi(isReset: true);
                  },
                  // Fill the whole viewport with the content surface so a short
                  // wishlist doesn't leave a grey scaffold gap under the last
                  // item — the list reads as one full-height panel. minHeight
                  // keeps pull-to-refresh overscroll working when content is
                  // shorter than the screen.
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        controller: _scrollController,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Container(
                            color: Theme.of(context).cardColor,
                            child: productWidget(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          if (context.watch<CartProvider>().totalItemsCount > 0)
            PositionedDirectional(
              bottom: 0,
              start: 0,
              end: 0,
              child: CartOverlay(scrollController: _scrollController),
            ),
        ],
      ),
    );
  }

  productWidget() {
    return Consumer<ProductWishListProvider>(
      builder: (context, productWishlistProvider, _) {
        List<ProductListItem> wishlistProducts =
            productWishlistProvider.wishlistProducts;
        if (productWishlistProvider.productWishListState ==
            ProductWishListState.initial) {
          return getProductListShimmer(
            context: context,
            isGrid: context
                .read<ProductChangeListingTypeProvider>()
                .getListingType(),
          );
        } else if (productWishlistProvider.productWishListState ==
            ProductWishListState.loading) {
          return getProductListShimmer(
            context: context,
            isGrid: context
                .read<ProductChangeListingTypeProvider>()
                .getListingType(),
          );
        } else if (productWishlistProvider.productWishListState ==
                ProductWishListState.loaded ||
            productWishlistProvider.productWishListState ==
                ProductWishListState.loadingMore) {
          return Column(
            children: [
              context
                          .read<ProductChangeListingTypeProvider>()
                          .getListingType() ==
                      true
                  ? /* GRID VIEW UI */ GridView.builder(
                      itemCount: wishlistProducts.length,
                      padding: EdgeInsets.symmetric(
                        horizontal: Constant.size10,
                        vertical: Constant.size10,
                      ),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemBuilder: (BuildContext context, int index) {
                        return HomeScreenProductListItem(
                          product: wishlistProducts[index],
                          position: index,
                          isGrid: true,
                          heroTagPrefix: 'wishlist-grid',
                        );
                      },
                      // Square image via a derived cell height — see
                      // [productGridDelegate]; the old 0.46 ratio stretched it
                      // into a portrait rectangle.
                      gridDelegate: productGridDelegate(
                        context,
                        MediaQuery.sizeOf(context).width,
                      ),
                    )
                  : /* LIST VIEW UI */ ProductListViewListingWidget(
                      products: wishlistProducts,
                      heroTagPrefix: 'wishlist-list',
                    ),
              if (productWishlistProvider.productWishListState ==
                  ProductWishListState.loadingMore)
                getProductItemShimmer(
                  context: context,
                  isGrid: context
                      .read<ProductChangeListingTypeProvider>()
                      .getListingType(),
                ),
              if (context.watch<CartProvider>().totalItemsCount > 0)
                getSizedBox(height: 65),
            ],
          );
        } else {
          return DefaultBlankItemMessageScreen(
            // Nested inside the outer SingleChildScrollView -> let the parent own
            // scrolling/refresh (avoids two same-axis scrollables).
            scrollable: false,
            height: context.height * 0.65,
            title: emptyWishListMessageLabel,
            description: emptyWishListDescriptionLabel,
            image: AppAssets.noWishlistIcon,
          );
        }
      },
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

class HomeScreen extends StatefulWidget {
  final ScrollController scrollController;

  const HomeScreen({Key? key, required this.scrollController})
    : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, List<OfferImages>> map = {};
  bool _imagesPreCached = false;

  @override
  void initState() {
    super.initState();
    // Attach scroll listener for pagination
    widget.scrollController.addListener(scrollListener);
    //fetch productList from api
    Future.delayed(Duration.zero).then((value) async {
      if (!mounted) return;
      await context.read<ModuleProvider>().getModulesProvider(context);

      if (!mounted) return;
      Map<String, String> params = await Constant.getProductsDefaultParams();
      if (!mounted) return;
      await context.read<HomeScreenProvider>().getHomeScreenApiProvider(
        context: context,
        params: params,
      );

      // await context.read<ProductListProvider>().getProductListProvider(context: context, params: params);

      if (!mounted) return;
      if (Constant.session.isUserLoggedIn()) {
        // Fetch user detail concurrently (not gated behind the cart calls) so
        // subscription state / the Pro badge updates as early as possible.
        getUserDetail(context: context)
            .then((value) {
              if (!mounted) return;
              if (value[ApiAndParams.status].toString() == "1") {
                context.read<UserProfileProvider>().updateUserDataInSession(
                  value,
                  context,
                );
              }
            })
            .catchError((_) {});

        await context.read<CartProvider>().getCartListProvider(
          context: context,
        );

        if (!mounted) return;
        await context.read<CartListProvider>().getAllCartItems(
          context: context,
        );
      } else {
        context.read<CartListProvider>().setGuestCartItems();
        if (context.read<CartListProvider>().cartList.isNotEmpty) {
          await context.read<CartProvider>().getGuestCartListProvider(
            context: context,
          );
        }
      }
    });
  }

  scrollListener() async {
    // nextPageTrigger will have a value equivalent to 70% of the list size.
    // var nextPageTrigger = 0.7 * widget.scrollController.position.maxScrollExtent;

    // _scrollController fetches the next paginated data when the current position of the user on the screen has surpassed
    // if (widget.scrollController.position.pixels > nextPageTrigger) {
    //   if (mounted) {
    //     if (context.read<ProductListProvider>().hasMoreData && context.read<ProductListProvider>().productState != ProductState.loadingMore) {
    //       Map<String, String> params = await Constant.getProductsDefaultParams();

    //       await context.read<ProductListProvider>().getProductListProvider(context: context, params: params);
    //     }
    //   }
    // }
  }

  @override
  dispose() {
    widget.scrollController.removeListener(scrollListener);
    super.dispose();
  }

  refreshList() async {
    // Re-fetch modules first so a module the admin enabled/disabled is reflected
    // on manual pull-to-refresh (previously it only updated on a fresh app
    // launch). If the currently active module was disabled, ModuleProvider
    // resets the active id to the first available module, so the home/cart
    // fetches below re-scope to it via the X-Module-Id header.
    final String previousModuleId = context
        .read<ModuleProvider>()
        .activeModuleId;
    await context.read<ModuleProvider>().getModulesProvider(context);
    if (!mounted) return;
    final moduleProvider = context.read<ModuleProvider>();
    final bool moduleChanged =
        previousModuleId != moduleProvider.activeModuleId;

    // Cart is per-module. Drop the old module's cart from memory when the active
    // module switched (old one disabled -> auto-moved to another module) OR when
    // every module is now disabled. Otherwise the floating cart bar keeps the
    // old count, because an empty new-module cart returns a non-"1" status that
    // does NOT reset totalItemsCount.
    if (moduleChanged || moduleProvider.modules.isEmpty) {
      context.read<CartListProvider>().cartList.clear();
      context.read<CartProvider>().resetCartList();
      // Drop any prescription groups from the previous module's cart.
      context.read<PrescriptionProvider>().clear();
    }

    if (!mounted) return;

    Map<String, String> params = await Constant.getProductsDefaultParams();
    if (!mounted) return;
    await context.read<HomeScreenProvider>().getHomeScreenApiProvider(
      context: context,
      params: params,
    );
    if (!mounted) return;

    // await context.read<ProductListProvider>().getProductListProvider(context: context, params: params);

    if (Constant.session.isUserLoggedIn()) {
      await context.read<CartProvider>().getCartListProvider(context: context);

      await context.read<CartListProvider>().getAllCartItems(context: context);

      await getUserDetail(context: context).then((value) {
        if (value[ApiAndParams.status].toString() == "1") {
          context.read<UserProfileProvider>().updateUserDataInSession(
            value,
            context,
          );
        }
      });
    } else {
      context.read<CartListProvider>().setGuestCartItems();
      if (context.read<CartListProvider>().cartList.isNotEmpty) {
        await context.read<CartProvider>().getGuestCartListProvider(
          context: context,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          Column(
            children: [
              HomeTopSection(scrollController: widget.scrollController),
              Expanded(
                child: setRefreshIndicator(
                  refreshCallback: () async {
                    // Await so the refresh spinner stays until modules + home
                    // have reloaded (and the module tabs rebuild).
                    await refreshList();
                    /* context
                        .read<CartListProvider>()
                        .getAllCartItems(context: context);
                    Map<String, String> params =
                        await Constant.getProductsDefaultParams();
                    return await context
                        .read<HomeScreenProvider>()
                        .getHomeScreenApiProvider(
                            context: context, params: params); */
                  },
                  child: Consumer<HomeScreenProvider>(
                    builder: (context, homeScreenProvider, _) {
                      map = homeScreenProvider.homeOfferImagesMap;
                      if (homeScreenProvider.homeScreenState ==
                          HomeScreenState.loaded) {
                        // Precache images only once using post frame callback
                        if (!_imagesPreCached &&
                            homeScreenProvider.homeScreenData.sliders != null) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            for (
                              int i = 0;
                              i <
                                  homeScreenProvider
                                      .homeScreenData
                                      .sliders!
                                      .length;
                              i++
                            ) {
                              if (homeScreenProvider
                                      .homeScreenData
                                      .sliders?[i]
                                      .imageUrl
                                      ?.isNotEmpty ==
                                  true) {
                                precacheImage(
                                  NetworkImage(
                                    homeScreenProvider
                                        .homeScreenData
                                        .sliders![i]
                                        .imageUrl!,
                                  ),
                                  context,
                                );
                              }
                            }
                            _imagesPreCached = true;
                          });
                        }
                        return CustomScrollView(
                          controller: widget.scrollController,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          cacheExtent: 500, // Improve scroll performance
                          slivers: [
                            // Top Section
                            SliverToBoxAdapter(
                              child: RepaintBoundary(
                                child: SectionWidget(position: 'top'),
                              ),
                            ),
                            // Top Offer Images
                            if (map.containsKey("top"))
                              SliverToBoxAdapter(
                                child: RepaintBoundary(
                                  child: OfferImagesWidget(
                                    offerImages: map["top"]!.toList(),
                                  ),
                                ),
                              ),
                            // Slider
                            SliverToBoxAdapter(
                              child: RepaintBoundary(
                                child:
                                    ChangeNotifierProvider<
                                      SliderImagesProvider
                                    >(
                                      create: (context) =>
                                          SliderImagesProvider(),
                                      child: SliderImageWidget(
                                        sliders:
                                            homeScreenProvider
                                                .homeScreenData
                                                .sliders ??
                                            [],
                                      ),
                                    ),
                              ),
                            ),
                            // Main content sheet — owns the rounded top corners.
                            // Every dynamic section is rendered inside this one
                            // container, so whichever section happens to be first
                            // (API-driven order) naturally inherits the rounded
                            // top. No section applies its own top radius.
                            SliverToBoxAdapter(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                                child: Container(
                                  color: Theme.of(context).cardColor,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // Below Slider Offer Images
                                      if (map.containsKey("below_slider"))
                                        RepaintBoundary(
                                          child: OfferImagesWidget(
                                            offerImages: map["below_slider"]!
                                                .toList(),
                                          ),
                                        ),
                                      // Below Slider Section
                                      RepaintBoundary(
                                        child: SectionWidget(
                                          position: 'below_slider',
                                        ),
                                      ),
                                      // Categories
                                      if (homeScreenProvider
                                                  .homeScreenData
                                                  .categories !=
                                              null &&
                                          homeScreenProvider
                                              .homeScreenData
                                              .categories!
                                              .isNotEmpty)
                                        RepaintBoundary(
                                          child: CategoryWidget(
                                            categories: homeScreenProvider
                                                .homeScreenData
                                                .categories,
                                          ),
                                        ),
                                      // Below Category Offer Images
                                      if (map.containsKey("below_category"))
                                        RepaintBoundary(
                                          child: OfferImagesWidget(
                                            offerImages: map["below_category"]!
                                                .toList(),
                                          ),
                                        ),
                                      // Below Category Section
                                      RepaintBoundary(
                                        child: SectionWidget(
                                          position: 'below_category',
                                        ),
                                      ),
                                      // Brands
                                      RepaintBoundary(child: BrandWidget()),
                                      // Below Brands Section
                                      RepaintBoundary(
                                        child: SectionWidget(
                                          position:
                                              'custom_below_shop_by_brands',
                                        ),
                                      ),
                                      // Sellers
                                      RepaintBoundary(child: SellerWidget()),
                                      // Below Sellers Section
                                      RepaintBoundary(
                                        child: SectionWidget(
                                          position: 'below_shop_by_seller',
                                        ),
                                      ),
                                      // Country of Origin
                                      RepaintBoundary(
                                        child: CountryOfOriginWidget(),
                                      ),
                                      // Below Country Section
                                      RepaintBoundary(
                                        child: SectionWidget(
                                          position:
                                              'below_shop_by_country_of_origin',
                                        ),
                                      ),
                                      // Footer tagline — Figma display/small
                                      // (36px ExtraBold, onSurface @ 20% opacity):
                                      // a faded watermark shown at the end of the
                                      // home scroll.
                                      Padding(
                                        padding:
                                            const EdgeInsetsDirectional.fromSTEB(
                                              16,
                                              24,
                                              16,
                                              28,
                                            ),
                                        child: CustomTextLabel(
                                          jsonKey: easyOrderQuickDeliveryLabel,
                                          style: AppTypography.displaySmall
                                              .copyWith(
                                                color: context
                                                    .colors
                                                    .foregroundPrimary
                                                    .withValues(alpha: 0.2),
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // // Products Header
                            // SliverToBoxAdapter(
                            //   child: Column(
                            //     children: [
                            //       getSizedBox(height: 10),
                            //       RepaintBoundary(
                            //         child: TitleHeaderWithViewAllOption(
                            //           title: getTranslatedValue(context, allProductsLabel),
                            //           onTap: () {
                            //             Navigator.pushNamed(
                            //               context,
                            //               productListScreen,
                            //               arguments: ["home", "0", "all_products"],
                            //             );
                            //           },
                            //         ),
                            //       ),
                            //       getSizedBox(height: 10),
                            //     ],
                            //   ),
                            // ),
                            // // Products List
                            // Consumer<ProductListProvider>(
                            //   builder: (context, productListProvider, _) {
                            //     List<ProductListItem> products = productListProvider.products;
                            //     // Limit to maximum 10 products
                            //     List<ProductListItem> displayProducts = products.length > 10
                            //         ? products.sublist(0, 10)
                            //         : products;
                            //     if (productListProvider.productState == ProductState.loaded ||
                            //         productListProvider.productState == ProductState.loadingMore) {
                            //       return SliverList(
                            //         delegate: SliverChildBuilderDelegate(
                            //           (context, index) {
                            //             if (index < displayProducts.length) {
                            //               return RepaintBoundary(
                            //                 child: ProductListItemContainer(product: displayProducts[index]),
                            //               );
                            //             }
                            //             return null;
                            //           },
                            //           childCount: displayProducts.length,
                            //         ),
                            //       );
                            //     } else if (productListProvider.productState == ProductState.loading) {
                            //       return SliverToBoxAdapter(
                            //         child: getProductListShimmer(context: context, isGrid: false),
                            //       );
                            //     } else {
                            //       return const SliverToBoxAdapter(
                            //         child: SizedBox.shrink(),
                            //       );
                            //     }
                            //   },
                            // ),
                            // Clears the floating bottom nav card. Was a 65pt
                            // spacer shown only when the cart had items, for
                            // the CartOverlay this tab no longer carries; the
                            // card floats over every state, so it is now
                            // unconditional and sized to the card.
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: bottomNavContentInset(context),
                              ),
                            ),
                          ],
                        );
                      } else if (homeScreenProvider.homeScreenState ==
                              HomeScreenState.loading ||
                          homeScreenProvider.homeScreenState ==
                              HomeScreenState.initial) {
                        return CustomScrollView(
                          controller: widget.scrollController,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          slivers: [
                            SliverToBoxAdapter(
                              child: getHomeScreenShimmer(context),
                            ),
                          ],
                        );
                      } else {
                        return CustomScrollView(
                          controller: widget.scrollController,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          slivers: [
                            SliverToBoxAdapter(
                              child: NoInternetConnectionScreen(
                                // Inside a SliverToBoxAdapter (unbounded height)
                                // -> fixed box; the CustomScrollView owns refresh.
                                scrollable: false,
                                height: context.height * 0.65,
                                message: homeScreenProvider.message,
                                callback: () async {
                                  Map<String, String> params =
                                      await Constant.getProductsDefaultParams();
                                  await context
                                      .read<HomeScreenProvider>()
                                      .getHomeScreenApiProvider(
                                        context: context,
                                        params: params,
                                      );
                                },
                              ),
                            ),
                          ],
                        );
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          // No CartOverlay: this is a bottom-nav tab, so the cart is one tap
          // away in the bar. The overlay is only for screens pushed over it.
          // Scroll-to-top: appears after the user scrolls down a screen. Sits
          // clear of the floating nav card, which overlaps this page rather
          // than reserving a strip under it. The safe-area inset is added
          // because the card sits inside a SafeArea and this body does not.
          _ScrollToTopButton(
            controller: widget.scrollController,
            bottomInset: bottomNavContentInset(context) + 16,
          ),
        ],
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }
}

/// Circular scroll-to-top button. Watches the page controller and fades/scales
/// in once the user is roughly a screen down; a tap animates back to the top.
class _ScrollToTopButton extends StatefulWidget {
  final ScrollController controller;
  final double bottomInset;

  const _ScrollToTopButton({
    required this.controller,
    required this.bottomInset,
  });

  @override
  State<_ScrollToTopButton> createState() => _ScrollToTopButtonState();
}

class _ScrollToTopButtonState extends State<_ScrollToTopButton> {
  // Reveal after ~one screen of scroll so it stays out of the way near the top.
  static const double _showOffset = 400;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (!widget.controller.hasClients) return;
    final bool shouldShow = widget.controller.offset > _showOffset;
    if (shouldShow != _visible) setState(() => _visible = shouldShow);
  }

  void _scrollToTop() {
    widget.controller.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      end: 16,
      bottom: widget.bottomInset,
      child: IgnorePointer(
        ignoring: !_visible,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          scale: _visible ? 1 : 0,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _visible ? 1 : 0,
            child: GestureDetector(
              onTap: _scrollToTop,
              child: Container(
                // Figma node 721:8762 — inverse rounded-square chip (14px
                // radius, 14px padding around an 18px line arrow-up). Uses the
                // inverse surface/foreground tokens so it flips with the theme.
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.colors.surfaceInverse,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: defaultImg(
                  image: AppAssets.arrowUpIcon,
                  height: 18,
                  width: 18,
                  iconColor: context.colors.foregroundInverse,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

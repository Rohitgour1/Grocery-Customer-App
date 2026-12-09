import 'package:project/helper/utils/generalImports.dart';

class ProductListScreen extends StatefulWidget {
  final String? title;
  final String from;
  final String id;

  const ProductListScreen({
    Key? key,
    this.title,
    required this.from,
    required this.id,
  }) : super(key: key);

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen>
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  final ScrollController scrollController = ScrollController();

  /// Bottom action bar auto-hides while scrolling down, shows on scroll up.
  bool _isBottomBarVisible = true;

  /// Drives the smooth collapse/expand of the bottom bar (1 = shown, 0 = hidden).
  late final AnimationController _barController;
  late final Animation<double> _barAnimation;

  @override
  bool get wantKeepAlive => true;

  void _setBarVisible(bool visible) {
    if (_isBottomBarVisible == visible) return;
    _isBottomBarVisible = visible;
    visible ? _barController.forward() : _barController.reverse();
  }

  scrollListener() {
    if (!mounted) return;

    // Hide the bottom bar when scrolling down, reveal it when scrolling up
    // (always visible at the very top).
    final ScrollDirection dir = scrollController.position.userScrollDirection;
    if (scrollController.position.pixels <= 0) {
      _setBarVisible(true);
    } else if (dir == ScrollDirection.reverse) {
      _setBarVisible(false);
    } else if (dir == ScrollDirection.forward) {
      _setBarVisible(true);
    }

    if (scrollController.position.extentAfter <
        MediaQuery.of(context).size.height) {
      final provider = context.read<ProductListProvider>();
      if (provider.hasMoreData && !provider.isLoading) {
        callApi(isReset: false);
      }
    }
  }

  Future<void> callApi({required bool isReset}) async {
    try {
      final provider = context.read<ProductListProvider>();

      if (isReset) {
        provider.offset = 0;
      }

      Map<String, String> params = await Constant.getProductsDefaultParams();
      params[ApiAndParams.sort] =
          ApiAndParams.productListSortTypes[Constant.selectedSortIndex];

      // A deep link carries whatever the website's URL carries, which for
      // category and seller is a slug, not an id. The API takes either through
      // separate parameters, so the choice is made on the shape of the value -
      // the same numeric test the product detail screen uses.
      final bool isNumericId = RegExp(r'^\d+$').hasMatch(widget.id);

      if (widget.from == "category") {
        params[isNumericId
                ? ApiAndParams.categoryIds
                : ApiAndParams.categorySlug] =
            widget.id;
      } else if (widget.from == "brand") {
        // Brands have no slug anywhere in the schema, so this is always an id.
        params[ApiAndParams.brandId] = widget.id;
      } else if (widget.from == "seller") {
        params[isNumericId ? ApiAndParams.sellerId : ApiAndParams.sellerSlug] =
            widget.id;
      } else if (widget.from == "country") {
        params[ApiAndParams.countryId] = widget.id;
      } else if (widget.from == "sections") {
        params[ApiAndParams.sectionId] = widget.id;
      } else if (widget.from == "barcode") {
        // A scan lands here rather than on the product detail screen: a barcode
        // is no longer unique across the catalogue. Popular items — a Coca-Cola
        // tin, Balaji Wafers — are stocked by many sellers, and each seller
        // carries its own product row with the same printed barcode, so one
        // code legitimately resolves to several products.
        //
        // The API matches this exactly, not as a LIKE, so a partial code
        // returns nothing rather than a wrong product.
        params[ApiAndParams.barcode] = widget.id;
      }

      params = await setFilterParams(params);
      await provider.getProductListProvider(context: context, params: params);
    } catch (e) {
      debugPrint("API error: $e");
    }
  }

  @override
  void initState() {
    super.initState();
    _barController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: 1.0,
    );
    _barAnimation = CurvedAnimation(
      parent: _barController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    scrollController.addListener(scrollListener);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      callApi(isReset: true);
    });
  }

  @override
  void dispose() {
    scrollController.removeListener(scrollListener);
    scrollController.dispose();
    _barController.dispose();
    Constant.resetTempFilters();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final bool isGrid = context
        .watch<ProductChangeListingTypeProvider>()
        .getListingType();

    return Scaffold(
      // Background/Subtle, per Figma 1164:8167 / 1225:7947. The theme's
      // scaffold colour is Background/Default — pure white — which put the
      // white search-filter-sort bar and the white app bar on a white page:
      // three surfaces the design separates, rendered as one. The product
      // tiles are Surface/Subtle, the same token as this page, so they blend
      // into it exactly as drawn and only the bar reads as raised.
      backgroundColor: context.colors.backgroundSubtle,
      appBar: _buildAppBar(context, isGrid),
      body: Stack(
        children: [
          Column(
            children: [
              /// Product list / grid with pull-to-refresh
              Expanded(
                child: Stack(
                  children: [
                    Consumer<ProductListProvider>(
                      builder: (context, provider, _) {
                        return setRefreshIndicator(
                          refreshCallback: () async {
                            await callApi(isReset: true);
                          },
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child:
                                provider.productState == ProductState.loading &&
                                    provider.products.isEmpty
                                ? getProductListShimmer(
                                    context: context,
                                    isGrid: isGrid,
                                  )
                                : LayoutBuilder(
                                    builder: (context, constraints) {
                                      final double bottomInset =
                                          MediaQuery.viewPaddingOf(
                                            context,
                                          ).bottom +
                                          16;
                                      return SingleChildScrollView(
                                        controller: scrollController,
                                        // Always overscrollable so pull-to-refresh
                                        // works even when the result set is short.
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        // Bottom inset clears the system nav bar so
                                        // the last row isn't hidden behind it when
                                        // the bottom action bar is collapsed.
                                        padding: EdgeInsets.only(
                                          top: 8,
                                          bottom: bottomInset,
                                        ),
                                        // Pin content to at least the viewport height
                                        // so few products stay at the top with spare
                                        // room below. Pull-to-refresh then eats that
                                        // spare space instead of pushing the last row
                                        // past the fold and clipping its 2nd name
                                        // line (only reproduced with few products).
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight:
                                                constraints.maxHeight -
                                                bottomInset -
                                                8,
                                          ),
                                          child: ProductWidget(
                                            voidCallBack: () {
                                              callApi(isReset: false);
                                            },
                                            from: "product_listing",
                                            heroTagPrefix: "product_list",
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        );
                      },
                    ),

                    /// Cart overlay floats over the list rather than taking a
                    /// row of its own — as a column child it sat in a
                    /// full-width band of scaffold background, and any gap
                    /// under it just made that band taller.
                    if (context.watch<CartProvider>().totalItemsCount > 0)
                      CartOverlay(scrollController: scrollController),
                  ],
                ),
              ),

              /// Bottom action bar: search + filter + sort. Collapses away while
              /// scrolling down (so the cart card drops to the bottom) and
              /// expands back on scroll up. SizeTransition clips (no squish) for
              /// a smooth slide-down/up.
              SizeTransition(
                sizeFactor: _barAnimation,
                alignment: Alignment.bottomCenter,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(_barAnimation),
                  child: _buildBottomActionBar(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top App Bar — circular back button, title, list/grid toggle pill.
  // ---------------------------------------------------------------------------
  PreferredSizeWidget _buildAppBar(BuildContext context, bool isGrid) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(64),
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.surfaceDefault,
          // Hairline only. Figma 1225:7939 closes the bar with Border/Subtle and
          // no elevation — the shadow it used to cast belongs to the switcher's
          // own chip, and having both read as two stacked surfaces.
          border: Border(
            bottom: BorderSide(color: context.colors.borderSubtle),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            // 16 across, 8 down: the back chip is 48 tall, which is the bar's
            // 64 less those two 8s.
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              spacing: 16,
              children: [
                const RoundBackButton(),
                Expanded(
                  child: CustomTextLabel(
                    text:
                        widget.title ??
                        getTranslatedValue(context, productsLabel),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                ),
                _buildListingToggle(context, isGrid),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Segmented list/grid pill. The white chip slides between the two segments
  /// and the icon colors cross-fade. Tapping the inactive segment flips layout.
  Widget _buildListingToggle(BuildContext context, bool isGrid) {
    // Figma 63:1082: an 18pt glyph padded 8 all round, so each tab is 34
    // square; the track adds its own 4.
    const double tabWidth = 34;
    const double tabHeight = 34;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(100),
      ),
      child: SizedBox(
        width: tabWidth * 2,
        height: tabHeight,
        child: Stack(
          children: [
            // Sliding white chip behind the active icon.
            AnimatedAlign(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              alignment: isGrid ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: tabWidth,
                height: tabHeight,
                decoration: BoxDecoration(
                  color: context.colors.surfaceDefault,
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0a000000),
                      blurRadius: 12,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                _toggleTab(
                  context,
                  icon: AppAssets.listViewIcon,
                  active: !isGrid,
                  width: tabWidth,
                  height: tabHeight,
                ),
                _toggleTab(
                  context,
                  icon: AppAssets.gridViewIcon,
                  active: isGrid,
                  width: tabWidth,
                  height: tabHeight,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleTab(
    BuildContext context, {
    required String icon,
    required bool active,
    required double width,
    required double height,
  }) {
    return GestureDetector(
      onTap: () {
        if (!active) {
          context.read<ProductChangeListingTypeProvider>().changeListingType();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        height: height,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: active ? 1 : 0),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            // Both glyphs are Foreground/Primary in the design — the white chip
            // is what marks the active tab. The fade is kept, from Secondary
            // rather than Tertiary: at Tertiary the inactive icon read as
            // disabled, and there is nothing disabled about it.
            builder: (context, t, _) => defaultImg(
              image: icon,
              height: 18,
              width: 18,
              iconColor: Color.lerp(
                context.colors.foregroundSecondary,
                context.colors.foregroundPrimary,
                t,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Bottom Action Bar — tappable search pill + Filter button.
  // ---------------------------------------------------------------------------
  Widget _buildBottomActionBar(BuildContext context) {
    final KigenComponentColors form = context.colors.component;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        // Upward 4%, per Figma 1225:7947 — it lifts the bar off the grid
        // scrolling under it without reading as a second surface.
        boxShadow: const [
          BoxShadow(
            color: Color(0x0a000000),
            blurRadius: 16,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      Navigator.pushNamed(context, productSearchScreen),
                  behavior: HitTestBehavior.opaque,
                  // A real field's tokens on something that only looks like one
                  // (Figma 1225:7948): tapping it opens the search screen. It
                  // has to read as a field or nobody taps it.
                  child: Container(
                    height: 47,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: form.formDefaultBackground,
                      border: Border.all(color: form.formDefaultBorder),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      spacing: 16,
                      children: [
                        // Foreground/Primary, not the placeholder grey: the
                        // design draws the glyph at #0D0D0D and only the hint
                        // text at #9E9E9E. The icon is the affordance — greyed
                        // out, the whole pill read as a disabled field.
                        defaultImg(
                          image: AppAssets.searchIcon,
                          height: 24,
                          width: 24,
                          iconColor: context.colors.foregroundPrimary,
                        ),
                        Expanded(
                          child: CustomTextLabel(
                            jsonKey: productSearchHintLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelLarge.copyWith(
                              color: form.formDefaultPlaceholder,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Filter button → filter bottom sheet (Figma 1225:7949).
              GestureDetector(
                onTap: () => _openFilter(context),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0a000000),
                        blurRadius: 12,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      defaultImg(
                        image: AppAssets.filterSettingIcon,
                        height: 18,
                        width: 18,
                        iconColor: context.colors.foregroundPrimary,
                      ),
                      CustomTextLabel(
                        jsonKey: filterLabel,
                        style: AppTypography.labelLarge.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Sort button → sort bottom sheet, with an active badge.
              //
              // Hidden once the list is settled and empty: there is nothing to
              // order, and picking an order only re-ran the same request for
              // the same zero results. Filter stays — it is how you get back
              // from a filter that matched nothing. Still shown while loading,
              // so it does not pop in and out around every fetch.
              if (_showSortButton(context)) _buildSortButton(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Whether Sort is worth offering: there are products, or there may still be.
  bool _showSortButton(BuildContext context) {
    final ProductListProvider provider = context.watch<ProductListProvider>();
    return provider.products.isNotEmpty ||
        provider.productState == ProductState.loading;
  }

  Widget _buildSortButton(BuildContext context) {
    final bool active = Constant.selectedSortIndex != 0;
    return GestureDetector(
      onTap: () => showSortBottomSheet(
        context,
        onApply: () {
          callApi(isReset: true);
          setState(() {}); // refresh the active badge
        },
      ),
      behavior: HitTestBehavior.opaque,
      child: Container(
        // Figma 1225:7950 — 14 leading against 12 trailing. The glyph's own
        // weight sits to its right, so equal padding read as off-centre.
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
        decoration: BoxDecoration(
          // Same Surface/Subtle as the Filter button beside it, but no shadow:
          // the design lifts only the labelled one.
          color: context.colors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            defaultImg(
              image: AppAssets.sortIcon,
              height: 18,
              width: 18,
              iconColor: context.colors.foregroundPrimary,
            ),
            if (active)
              // Offsets are negative because the Stack is now sized by the
              // 18pt glyph rather than a 47pt box — the dot hangs off its
              // corner, inside the button's padding.
              PositionedDirectional(
                top: -3,
                end: -3,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.colors.brandBackgroundDefault,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openFilter(BuildContext context) {
    final provider = context.read<ProductListProvider>();
    showProductFilterSheet(
      context,
      sizes: provider.productList.sizes ?? <Sizes>[],
      totalMaxPrice: double.tryParse(provider.productList.totalMaxPrice) ?? 0,
      totalMinPrice: double.tryParse(provider.productList.totalMinPrice) ?? 0,
      selectedCategoryId: Constant.selectedCategories,
      fromScreen: widget.from,
      fromId: widget.id,
    ).then((applied) {
      if (applied == true) callApi(isReset: true);
    });
  }
}

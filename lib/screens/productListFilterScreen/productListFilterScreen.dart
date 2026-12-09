import 'package:project/helper/utils/generalImports.dart';

/// Opens the redesigned Filter as a modal bottom sheet (Figma node 92:2436).
/// Returns `true` when the user taps "Apply Filters".
Future<bool?> showProductFilterSheet(
  BuildContext context, {
  required List<Sizes> sizes,
  required double totalMaxPrice,
  required double totalMinPrice,
  required List<String> selectedCategoryId,
  // The screen the filter was opened from ("category" / "brand" / ...) and its
  // id. Used to drop redundant tabs (Brand on a brand screen) and scope the
  // Category drill-down to the current category.
  String? fromScreen,
  String? fromId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    // ProductFilterProvider is route-scoped (the route supplies it), so the
    // modal — inserted at the Navigator level — must provide its own.
    builder: (_) => ChangeNotifierProvider<ProductFilterProvider>(
      create: (_) => ProductFilterProvider(),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: _ProductFilterSheet(
          sizes: sizes,
          totalMaxPrice: totalMaxPrice,
          totalMinPrice: totalMinPrice,
          selectedCategoryId: selectedCategoryId,
          fromScreen: fromScreen,
          fromId: fromId,
        ),
      ),
    ),
  );
}

/// Route-based fallback wrapper (kept for the registered `productListFilterScreen`
/// route). The Filter is normally shown via [showProductFilterSheet].
class ProductListFilterScreen extends StatelessWidget {
  final List<Sizes> sizes;
  final double totalMaxPrice;
  final double totalMinPrice;
  final List<String> selectedCategoryId;
  final String? fromScreen;
  final String? fromId;

  const ProductListFilterScreen({
    Key? key,
    required this.sizes,
    required this.totalMaxPrice,
    required this.totalMinPrice,
    required this.selectedCategoryId,
    this.fromScreen,
    this.fromId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).cardColor,
      body: SafeArea(
        child: _ProductFilterSheet(
          sizes: sizes,
          totalMaxPrice: totalMaxPrice,
          totalMinPrice: totalMinPrice,
          selectedCategoryId: selectedCategoryId,
          fromScreen: fromScreen,
          fromId: fromId,
        ),
      ),
    );
  }
}

/// Filter content — Figma two-pane layout (left tab rail + right value pane +
/// Clear All / Apply Filters footer). Sort is NOT here anymore; it lives in its
/// own [showSortBottomSheet].
class _ProductFilterSheet extends StatefulWidget {
  final List<Sizes> sizes;
  final double totalMaxPrice;
  final double totalMinPrice;
  final List<String> selectedCategoryId;
  final String? fromScreen;
  final String? fromId;

  const _ProductFilterSheet({
    required this.sizes,
    required this.totalMaxPrice,
    required this.totalMinPrice,
    required this.selectedCategoryId,
    this.fromScreen,
    this.fromId,
  });

  @override
  State<_ProductFilterSheet> createState() => _ProductFilterSheetState();
}

enum _FilterTab { category, price, brand, seller, other }

class _ProductFilterSheetState extends State<_ProductFilterSheet> {
  _FilterTab _selectedTab = _FilterTab.category;

  /// Brands and sellers are fetched by the sheet rather than by their panes,
  /// because whether each tab exists at all depends on the list coming back
  /// non-empty — the sheet has to know before it can draw the tab row.
  final BrandListProvider _brands = BrandListProvider();
  final SellerListProvider _sellers = SellerListProvider();

  /// True until both facet fetches have settled, whichever way they settle.
  ///
  /// Kept here rather than read off the two providers' own states: neither
  /// leaves `initial` until its request is actually issued, so a throw while
  /// building the request params would have left the sheet reading "not loading"
  /// before it had ever loaded — the same wrong answer, one step earlier.
  bool _loadingFacets = true;

  @override
  void initState() {
    super.initState();
    _brands.addListener(_onFacetsChanged);
    _sellers.addListener(_onFacetsChanged);
    Future.delayed(Duration.zero).then((value) async {
      await setTempValues();
      if (!mounted) return;
      final provider = context.read<ProductFilterProvider>();
      // Keep the saved price range so it stays selected on reopen. Only fall
      // back to the full bounds when nothing was picked yet (sentinel 0,0),
      // otherwise setTempValues' restored range would be clobbered.
      if (Constant.currentRangeValues.start == 0 &&
          Constant.currentRangeValues.end == 0) {
        provider.currentRangeValues = RangeValues(
          widget.totalMinPrice,
          widget.totalMaxPrice,
        );
      }
      provider.setCurrentIndex(0);
      provider.setMinMaxPriceRange(widget.totalMinPrice, widget.totalMaxPrice);
      provider.setCategories(widget.selectedCategoryId);

      // Awaited, so the sheet knows when there is genuinely nothing to filter
      // by. Fired together — the two facets are independent, and the sheet is
      // waiting on the slower of them either way.
      await Future.wait([_loadBrands(), _loadSellers()]);
      if (mounted) setState(() => _loadingFacets = false);
    });
  }

  @override
  void dispose() {
    _brands.removeListener(_onFacetsChanged);
    _sellers.removeListener(_onFacetsChanged);
    _brands.dispose();
    _sellers.dispose();
    super.dispose();
  }

  /// A facet list arriving can add or remove a whole tab, so the tab row has
  /// to rebuild — the panes' own [ListenableBuilder]s do not cover that.
  void _onFacetsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadBrands({bool reset = true}) async {
    if (reset) _brands.resetOffset();
    // Both providers rethrow, and neither list is essential — a failed fetch
    // just means the tab does not appear. Swallowing here keeps a dropped
    // connection from raising an unhandled async error behind the sheet.
    try {
      await _brands.getBrandApiProvider(
        context: context,
        params: await Constant.getProductsDefaultParams(),
      );
    } catch (_) {}
  }

  /// Next page of brands — same call without the offset reset.
  Future<void> _loadMoreBrands() => _loadBrands(reset: false);

  Future<void> _loadSellers() async {
    try {
      await _sellers.getSellerApiProvider(
        context: context,
        params: await Constant.getProductsDefaultParams(),
      );
    } catch (_) {}
  }

  /// Seeds the sheet from the filters currently in force.
  ///
  /// The lists are copied, not aliased. [ProductFilterProvider] writes every
  /// change to its own list *and* to the [Constant] one to keep them in step;
  /// when both names pointed at the same list that ran twice, so each id was
  /// appended twice while selected.
  Future<bool> setTempValues() async {
    final ProductFilterProvider provider = context
        .read<ProductFilterProvider>();
    provider.currentRangeValues = Constant.currentRangeValues;
    provider.selectedBrands = List<String>.from(Constant.selectedBrands);
    provider.selectedSizes = List<String>.from(Constant.selectedSizes);
    provider.selectedCategories = List<String>.from(
      Constant.selectedCategories,
    );
    provider.selectedSeller = Constant.selectedSellerId;
    return true;
  }

  bool get _hasPriceRange => widget.totalMinPrice != widget.totalMaxPrice;

  /// Tabs shown in the rail (only the ones that have content).
  /// - Category is hidden on a category screen (`from=="category"`, incl. the
  ///   offer / notification / slider deep-links that also pass "category"): the
  ///   result is already locked to that category (`category_ids`), so the tab is
  ///   redundant, and letting the user switch category left the page title
  ///   showing the original category — both reported by testers.
  /// - Brand is hidden on a brand screen — results are already locked to that
  ///   one brand (`brand_id`), so filtering by brand again is redundant — and
  ///   when the area has no brands at all, which is what the `brands` API
  ///   answers with.
  /// - Seller likewise on a seller screen, and on a single-seller store, where
  ///   picking the only seller filters nothing.
  List<_FilterTab> get _tabs => [
    if (widget.fromScreen != "category") _FilterTab.category,
    if (_hasPriceRange) _FilterTab.price,
    if (_brands.brands.isNotEmpty && widget.fromScreen != "brand")
      _FilterTab.brand,
    if (_sellers.sellers.length > 1 && widget.fromScreen != "seller")
      _FilterTab.seller,
    if (widget.sizes.isNotEmpty) _FilterTab.other,
  ];

  String _tabLabel(_FilterTab tab) {
    switch (tab) {
      case _FilterTab.category:
        return filterTypeCategoryLabel;
      case _FilterTab.price:
        return filterTypePriceLabel;
      case _FilterTab.brand:
        return filterTypeBrandLabel;
      case _FilterTab.seller:
        return sellersLabel;
      case _FilterTab.other:
        return filterTypePackSizeLabel;
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<_FilterTab> tabs = _tabs;
    // No tabs to show (e.g. a category screen whose results have no price range,
    // brands or sizes). Render an empty state instead of crashing on .first.
    //
    // Only once the facets are in, though. Which tabs exist depends on the
    // brands and sellers responses, so on a category screen — where the
    // Category tab is hidden — this list is empty on the first frame of every
    // open, and the sheet flashed "Sorry!" before its own data arrived. It was
    // answering a question it could not answer yet.
    if (tabs.isEmpty) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.pop(context, false);
        },
        child: Column(
          children: [
            _buildHeader(context),
            if (_loadingFacets) ...[
              _buildTabsShimmer(context),
              Expanded(child: filterPaneShimmer()),
              _buildFooter(context),
            ] else
              Expanded(
                child: Center(
                  child: CustomTextLabel(
                    jsonKey: emptyProductListMessageLabel,
                    style: AppTypography.titleSmall.copyWith(
                      color: context.colors.foregroundTertiary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // Keep the selected tab valid if the available tabs change.
    if (!tabs.contains(_selectedTab)) _selectedTab = tabs.first;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, false);
      },
      child: Column(
        children: [
          _buildHeader(context),
          _buildTabs(context),
          Expanded(child: _buildContent(context)),
          _buildFooter(context),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Header: "Filters" + close button.
  // ---------------------------------------------------------------------------
  Widget _buildHeader(BuildContext context) {
    return BottomSheetTopBar(
      jsonKey: filterLabel,
      onClose: () => Navigator.pop(context, false),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab row (Figma node 837:5802).
  // ---------------------------------------------------------------------------
  Widget _buildTabs(BuildContext context) {
    // A row, not the old left rail: the Category tab now owns a two-pane
    // browser of its own, and two nested rails side by side was unreadable.
    // Scrollable because the tab set is data-driven (up to four) and long
    // translations overflow 390pt otherwise.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      physics: const ClampingScrollPhysics(),
      child: Row(
        spacing: 12,
        children: _tabs.map((_FilterTab tab) {
          final bool active = tab == _selectedTab;
          return GestureDetector(
            onTap: () => setState(() => _selectedTab = tab),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: active
                    ? context.colors.brandBackgroundSubtle
                    : context.colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                // The active chip carries no outline in the design — its wash
                // is the whole signal — so the border only exists to keep the
                // inactive chips off the sheet's own white.
                border: Border.all(
                  color: active
                      ? Colors.transparent
                      : context.colors.borderSubtle,
                ),
              ),
              child: CustomTextLabel(
                jsonKey: _tabLabel(tab),
                style: AppTypography.labelLarge.copyWith(
                  color: active
                      ? context.colors.brandForegroundDefault
                      : context.colors.foregroundPrimary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Tab row stand-in, drawn while the facets decide how many tabs there are.
  ///
  /// Same padding, height and radius as the real chips, so the row does not
  /// shift when they replace it. Three is the common case (Price, Brand,
  /// Seller); the widths differ because equal blocks read as a progress bar.
  Widget _buildTabsShimmer(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          CustomShimmer(width: 84, height: 36, borderRadius: 8),
          CustomShimmer(width: 68, height: 36, borderRadius: 8),
          CustomShimmer(width: 76, height: 36, borderRadius: 8),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Value pane for the selected tab.
  // ---------------------------------------------------------------------------
  Widget _buildContent(BuildContext context) {
    return ColoredBox(
      color: context.colors.backgroundDefault,
      child: Builder(
        builder: (context) {
          switch (_selectedTab) {
            case _FilterTab.category:
              // Only reachable when NOT on a category screen (the tab is hidden
              // there), so the full category tree from the root is correct here.
              return const FilterCategoryPane();
            case _FilterTab.brand:
              return FilterBrandPane(
                provider: _brands,
                onLoadMore: _loadMoreBrands,
              );
            case _FilterTab.seller:
              return FilterSellerPane(provider: _sellers);
            case _FilterTab.price:
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  getPriceRangeWidget(
                    widget.totalMinPrice,
                    widget.totalMaxPrice,
                    context,
                  ),
                ],
              );
            case _FilterTab.other:
              return getSizeWidget(widget.sizes, context);
          }
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Footer: Clear All (outlined) + Apply Filters (filled).
  // ---------------------------------------------------------------------------
  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                context.read<ProductFilterProvider>().resetAllFilters();
                setState(() {});
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.backgroundDefault,
                  border: Border.all(
                    color: context.colors.component.buttonOutlineBorderDefault,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: CustomTextLabel(
                  jsonKey: cleanAllLabel,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.colors.component.buttonOutlineForegroundDefault,
                  ),
                ),
              ),
            ),
          ),
          getSizedBox(width: 16),
          Expanded(
            child: GestureDetector(
              onTap: () => Navigator.pop(context, true),
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // Brand, not the near-black it used to be: the design's
                  // primary button is the palette's own colour, so it follows
                  // an admin theme change instead of staying black under it.
                  color: context.colors.component.buttonPrimaryBackgroundDefault,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: CustomTextLabel(
                  jsonKey: applyFiltersLabel,
                  style: AppTypography.labelLarge.copyWith(
                    color:
                        context.colors.component.buttonPrimaryForegroundDefault,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

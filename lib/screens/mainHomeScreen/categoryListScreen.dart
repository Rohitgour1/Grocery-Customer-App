import 'package:project/helper/utils/generalImports.dart';

class CategoryListScreen extends StatefulWidget {
  final ScrollController scrollController;
  final String? categoryName;
  final String? categoryId;

  /// Artwork for this category, carried from the screen that pushed it — the
  /// API has no way to return a category's own record, only its children.
  final String? categoryImage;

  /// True when shown as a bottom-navigation tab rather than pushed. The
  /// floating nav card overlaps the tab copy, so its lists reserve room for it.
  final bool isEmbedded;

  const CategoryListScreen({
    Key? key,
    required this.scrollController,
    this.categoryName,
    this.categoryId,
    this.categoryImage,
    this.isEmbedded = false,
    a,
  }) : super(key: key);

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

/// Rail geometry from Figma 2078:7365 — 97 wide with 16 all round, which leaves
/// the 64pt tile the design dimensions.
const double _railWidth = 97;
const double _railPadding = 16;

/// Both grids in the two designs: 12 between cells, and the panes are padded 16.
const double _gridSpacing = 12;
const double _panePadding = 16;

/// Columns in the subcategory grid (Figma 2078:7379). Fixed, not derived from
/// the width: the pane is already narrowed by the rail, so the shared
/// [categoryGridColumnsForWidth] breakpoints — which describe a full-width
/// grid — would read this pane as a phone and give it four.
const int _subCategoryColumns = 3;

class _CategoryListScreenState extends State<CategoryListScreen> {
  ScrollController scrollController = ScrollController();
  ScrollController productScrollController = ScrollController();
  ScrollController subCategoryScrollController = ScrollController();
  bool hasProducts = false;

  /// Room under the last row for the floating nav card. Zero when pushed, since
  /// there is no bar over that copy.
  double get _navInset =>
      widget.isEmbedded ? bottomNavContentInset(context) : 0;

  // Split-view state
  int selectedParentIndex = 0;

  /// The left panel's own entry for products sitting directly on this category
  /// rather than on any child. Only offered when there are some.
  bool _ownProductsSelected = false;

  /// Set once the shopper taps the rail, so a later reload cannot move the
  /// selection out from under them.
  bool _railTapped = false;

  /// True once the own-products request has answered. The rail's first item
  /// depends on it, so painting before then pops "Main" in and shifts the list.
  bool _ownProductsResolved = false;

  /// "Main", not the category's own name: the screen title already carries
  /// that, and "All" would promise the children's products too.
  CategoryItem get _ownProductsEntry {
    final String label = getTranslatedValue(context, mainLabel);
    return CategoryItem(
      id: widget.categoryId,
      name: label,
      imageUrl: widget.categoryImage,
      hasChild: false,
      translations: CategoryTranslations(name: label),
    );
  }

  bool get _hasOwnProducts =>
      widget.categoryId != null &&
      widget.categoryId != "0" &&
      _parentProductProvider.products.isNotEmpty;
  int selectedSubCategoryIndex = -1; // -1 means no subcategory selected
  List<CategoryItem> subCategories = [];
  bool isLoadingSubCategories = false;
  bool isLoadingMoreSubCategories = false;
  bool _isRightPanelLoading = false;

  /// Right panel is fetching, from any of the three requests that feed it.
  ///
  /// [_isRightPanelLoading] alone only covers a left-rail tap. A sort — and
  /// pull-to-refresh — clears both product lists before its request goes out,
  /// which left `products.isEmpty` true and the panel showing the "Sorry, we
  /// couldn't find what you're looking for" blank state for the length of the
  /// call. Nothing was missing; the answer had simply not come back yet.
  bool get _isRightPanelBusy =>
      _isRightPanelLoading ||
      isLoadingSubCategories ||
      _parentProductProvider.productState == ProductState.loading ||
      _rightPanelProductProvider.productState == ProductState.loading;

  // Active module id this screen last loaded for. The categories tab is kept
  // alive inside IndexedStack, so initState runs only once; this lets build()
  // detect a module switch and refetch the tree for the new module.
  String _loadedModuleId = "";

  // Separate provider for right panel subcategories
  final CategoryListProvider _subCategoryProvider = CategoryListProvider();

  // Section 1: products of widget.categoryId (main/parent category)
  final ProductListProvider _parentProductProvider = ProductListProvider();
  bool _isLoadingMoreParentProducts = false;

  // Section 2: products of left-panel selected category
  final ProductListProvider _rightPanelProductProvider = ProductListProvider();
  String _currentProductCategoryId = "";
  bool isLoadingMoreProducts = false;

  /// A next page is in flight. Mirrors [isLoadingMoreSubCategories] and the two
  /// product equivalents, which the other three paginated lists here already
  /// had. Without them [scrollListener] re-fires on every scroll frame while
  /// sitting at the extent — and since `offset` only advances once a response
  /// lands, each concurrent request re-sent the same offset and re-appended the
  /// same page.
  bool isLoadingMoreCategories = false;
  bool isLoadingMoreListProducts = false;

  scrollListener() {
    if (!mounted) return;
    if (scrollController.position.maxScrollExtent != scrollController.offset) {
      return;
    }
    if (hasProducts) {
      _loadMoreListProducts();
    } else {
      _loadMoreCategories();
    }
  }

  Future<void> _loadMoreCategories() async {
    if (isLoadingMoreCategories) return;
    if (!context.read<CategoryListProvider>().hasMoreData) return;
    isLoadingMoreCategories = true;
    try {
      await callApi(false);
    } finally {
      isLoadingMoreCategories = false;
    }
  }

  Future<void> _loadMoreListProducts() async {
    if (isLoadingMoreListProducts) return;
    if (!context.read<ProductListProvider>().hasMoreData) return;
    isLoadingMoreListProducts = true;
    try {
      await callProductApi(false);
    } finally {
      isLoadingMoreListProducts = false;
    }
  }

  /// Keeps pulling category pages while the loaded ones leave the screen short.
  ///
  /// Pagination is driven by [scrollListener], which only runs on a scroll
  /// notification. A page of 15 tiles is four rows — shorter than the viewport
  /// — so the list has nothing to scroll, no notification fires, and page 2 is
  /// never requested: the tab sat on 15 of 21 until the user happened to drag
  /// the grid hard enough to overscroll.
  void _fillViewportIfNeeded() {
    // Post-frame: the extent is only known once the new rows have been laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || hasProducts) return;
      if (!scrollController.hasClients) return;
      if (scrollController.position.maxScrollExtent > 0) return;

      final CategoryListProvider provider = context
          .read<CategoryListProvider>();
      if (!provider.hasMoreData) return;

      final int before = provider.categories.length;
      await _loadMoreCategories();
      // A page that fails leaves `hasMoreData` set and `offset` where it was,
      // so without this the loop would re-request the same offset forever.
      if (!mounted || provider.categories.length == before) return;
      _fillViewportIfNeeded();
    });
  }

  @override
  void initState() {
    scrollController.addListener(scrollListener);
    super.initState();
    _loadedModuleId = Constant.session.getModuleId();

    Future.delayed(Duration.zero).then((value) async {
      await callApi(true);
      _fillViewportIfNeeded();
      // If top-level (no categoryId), load subcategories for first parent
      if (_isTopLevel) {
        if (mounted) setState(() => _isRightPanelLoading = true);
        await Future.wait([
          _loadSubCategoriesForSelected(),
          _loadParentCategoryProducts(),
        ]);
        if (mounted) setState(() => _isRightPanelLoading = false);
      } else {
        await checkAndLoadProducts();
      }
    });
  }

  bool get _isTopLevel => widget.categoryId != null && widget.categoryId != "0";

  // Refetch the whole category tree for the active module and reset the
  // split-view selection. Called when the active module changes. Mirrors the
  // initState load + pull-to-refresh logic.
  Future<void> _reloadForModule() async {
    if (mounted) {
      setState(() {
        selectedParentIndex = 0;
        selectedSubCategoryIndex = -1;
        subCategories = [];
        hasProducts = false;
      });
    }
    context.read<CategoryListProvider>().resetPagination();
    await callApi(true);
    if (!mounted) return;
    _fillViewportIfNeeded();
    if (_isTopLevel) {
      setState(() => _isRightPanelLoading = true);
      await Future.wait([
        _loadSubCategoriesForSelected(),
        _loadParentCategoryProducts(),
      ]);
      if (mounted) setState(() => _isRightPanelLoading = false);
    } else {
      await checkAndLoadProducts();
    }
  }

  callApi(bool isReset) {
    if (isReset == true) {
      context.read<CategoryListProvider>().offset = 0;
      context.read<CategoryListProvider>().categories.clear();
      context.read<CategoryListProvider>().categories = [];
    }
    return context.read<CategoryListProvider>().getCategoryApiProvider(
      context: context,
      params: {
        ApiAndParams.categoryId: widget.categoryId == null
            ? "0"
            : widget.categoryId.toString(),
      },
    );
  }

  Future<void> _loadSubCategoriesForSelected() async {
    final categories = context.read<CategoryListProvider>().categories;
    if (categories.isEmpty) return;

    final selectedCategory = categories[selectedParentIndex];
    setState(() {
      isLoadingSubCategories = true;
      subCategories = [];
      selectedSubCategoryIndex = -1;
    });
    // Reset right panel products provider
    _rightPanelProductProvider.offset = 0;
    _rightPanelProductProvider.products.clear();

    try {
      // Reset and fetch using the separate provider
      _subCategoryProvider.offset = 0;
      _subCategoryProvider.categories.clear();
      await _subCategoryProvider.getCategoryApiProvider(
        context: context,
        params: {ApiAndParams.categoryId: selectedCategory.id.toString()},
      );

      if (_subCategoryProvider.categoryState == CategoryState.loaded &&
          _subCategoryProvider.categories.isNotEmpty) {
        if (mounted) {
          setState(() {
            subCategories = _subCategoryProvider.categories;
            isLoadingSubCategories = false;
          });
          // Also load products for this parent category
          await _loadProductsForSelectedCategory(
            selectedCategory.id.toString(),
          );
        }
      } else {
        // No subcategories found — load products for this category
        if (mounted) {
          setState(() {
            subCategories = [];
            isLoadingSubCategories = false;
          });
          await _loadProductsForSelectedCategory(
            selectedCategory.id.toString(),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          subCategories = [];
          isLoadingSubCategories = false;
        });
      }
    }
  }

  Future<void> _loadMoreSubCategories() async {
    if (!_subCategoryProvider.hasMoreData || isLoadingMoreSubCategories) return;

    setState(() {
      isLoadingMoreSubCategories = true;
    });

    try {
      final categories = context.read<CategoryListProvider>().categories;
      final selectedCategory = categories[selectedParentIndex];

      await _subCategoryProvider.getCategoryApiProvider(
        context: context,
        params: {ApiAndParams.categoryId: selectedCategory.id.toString()},
      );

      if (mounted) {
        setState(() {
          subCategories = _subCategoryProvider.categories;
          isLoadingMoreSubCategories = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          isLoadingMoreSubCategories = false;
        });
      }
    }
  }

  Future<void> _loadParentCategoryProducts() async {
    if (widget.categoryId == null || widget.categoryId == "0") {
      _ownProductsResolved = true;
      return;
    }
    // No products.clear() here: getProductListProvider clears at offset 0
    // itself, and clearing early leaves the list empty across the awaits
    // below — long enough for an unrelated notify to paint a blank grid.
    _parentProductProvider.offset = 0;
    Map<String, String> params = await Constant.getProductsDefaultParams();
    params[ApiAndParams.categoryIds] = widget.categoryId!;
    params[ApiAndParams.sort] = ApiAndParams
        .productListSortTypes[_parentProductProvider.currentSortByOrderIndex];
    await _parentProductProvider.getProductListProvider(
      context: context,
      params: params,
    );
    // Selection is decided here, not after the sibling fetch: the rail paints
    // as soon as this resolves, and deciding later shows a child selected for
    // one frame and then jumps.
    _ownProductsResolved = true;
    if (!_railTapped) {
      _ownProductsSelected = _parentProductProvider.products.isNotEmpty;
    }
    if (mounted) setState(() {});
  }

  Future<void> _loadMoreParentCategoryProducts() async {
    if (!_parentProductProvider.hasMoreData ||
        _isLoadingMoreParentProducts ||
        _parentProductProvider.isLoading)
      return;
    setState(() => _isLoadingMoreParentProducts = true);
    try {
      Map<String, String> params = await Constant.getProductsDefaultParams();
      params[ApiAndParams.categoryIds] = widget.categoryId!;
      params[ApiAndParams.sort] = ApiAndParams
          .productListSortTypes[_parentProductProvider.currentSortByOrderIndex];
      await _parentProductProvider.getProductListProvider(
        context: context,
        params: params,
      );
    } catch (_) {}
    if (mounted) setState(() => _isLoadingMoreParentProducts = false);
  }

  Future<void> _loadMoreProductsForSelectedCategory() async {
    if (!_rightPanelProductProvider.hasMoreData ||
        isLoadingMoreProducts ||
        _rightPanelProductProvider.isLoading)
      return;

    setState(() {
      isLoadingMoreProducts = true;
    });

    try {
      Map<String, String> params = await Constant.getProductsDefaultParams();
      params[ApiAndParams.categoryIds] = _currentProductCategoryId;
      params[ApiAndParams.sort] =
          ApiAndParams.productListSortTypes[_rightPanelProductProvider
              .currentSortByOrderIndex];
      await _rightPanelProductProvider.getProductListProvider(
        context: context,
        params: params,
      );
    } catch (_) {}

    if (mounted) {
      setState(() {
        isLoadingMoreProducts = false;
      });
    }
  }

  Future<void> _loadProductsForSelectedCategory(String categoryId) async {
    _currentProductCategoryId = categoryId;

    // Reset main category products — offset only, see
    // [_loadParentCategoryProducts] for why the list is not cleared here.
    _rightPanelProductProvider.offset = 0;

    Map<String, String> params = await Constant.getProductsDefaultParams();
    params[ApiAndParams.categoryIds] = categoryId;
    params[ApiAndParams.sort] =
        ApiAndParams.productListSortTypes[_rightPanelProductProvider
            .currentSortByOrderIndex];

    await _rightPanelProductProvider.getProductListProvider(
      context: context,
      params: params,
    );

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> checkAndLoadProducts() async {
    if (widget.categoryId != null && widget.categoryId != "0") {
      await callProductApi(true);
      setState(() {
        hasProducts = context.read<ProductListProvider>().products.isNotEmpty;
      });
    }
  }

  Future<void> callProductApi(
    bool isReset, {
    String? additionalCategoryId,
  }) async {
    try {
      if (isReset) {
        // Offset only — see [_loadParentCategoryProducts].
        context.read<ProductListProvider>().offset = 0;
      }

      Map<String, String> params = await Constant.getProductsDefaultParams();

      // Build the full category path: parents + current + additional (if provided)
      List<String> allCategoryIds = [];

      // Add current category ID
      if (widget.categoryId != null) {
        allCategoryIds.add(widget.categoryId!);
      }

      print("After adding current, Category IDs: $allCategoryIds");

      // Add additional category ID if provided and different
      if (additionalCategoryId != null &&
          !allCategoryIds.contains(additionalCategoryId)) {
        allCategoryIds.add(additionalCategoryId);
      }

      print("After adding additional, Category IDs: $allCategoryIds");

      params[ApiAndParams.categoryIds] = allCategoryIds.join(',');

      params[ApiAndParams.sort] =
          ApiAndParams.productListSortTypes[context
              .read<ProductListProvider>()
              .currentSortByOrderIndex];

      await context.read<ProductListProvider>().getProductListProvider(
        context: context,
        params: params,
      );
    } catch (_) {}
  }

  @override
  dispose() {
    productScrollController.dispose();
    subCategoryScrollController.dispose();
    _subCategoryProvider.dispose();
    _parentProductProvider.dispose();
    _rightPanelProductProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The categories tab is kept alive in IndexedStack, so initState won't
    // re-run on a module switch. Watch the active module and refetch the tree
    // when it changes so we never show another module's categories.
    final String activeModuleId = context
        .watch<ModuleProvider>()
        .activeModuleId;
    if (activeModuleId != _loadedModuleId) {
      _loadedModuleId = activeModuleId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reloadForModule();
      });
    }
    return Scaffold(
      // Background/Subtle, per both category frames (2078:6993 / 2078:7247).
      // The tiles are Surface/Subtle, which is this same token — that is what
      // makes the artwork read as sitting on the page.
      backgroundColor: context.colors.backgroundSubtle,
      appBar: getAppBar(
        context: context,
        // Left-aligned, and closed with the design's hairline rather than an
        // elevation shadow (Figma 2078:6994 / 2078:7248).
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: context.colors.borderSubtle)),
        backgroundColor: context.colors.surfaceDefault,
        // 8 above and below a 48pt row: the chip is the tallest thing in the
        // bar, and the title's line box is shorter than it.
        toolbarHeight: 64,
        // The drill copy is pushed, so it gets the redesign's round back chip;
        // the tab copy has nothing to go back to and starts at the 16 inset.
        leading: widget.categoryId == null ? null : const RoundBackButton(),
        // 48pt chip centred in 80 puts it 16 from the edge and 16 from the
        // title — the design's padding and its gap, from one number.
        leadingWidth: widget.categoryId == null ? null : 80,
        titleGap: 16,
        title: Consumer<LanguageProvider>(
          builder: (context, provider, child) {
            return CustomTextLabel(
              text: widget.categoryName == null
                  ? getTranslatedValue(context, categoriesLabel)
                  : widget.categoryName.toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleMedium.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            );
          },
        ),
        actions: [
          // Sort button - show only if products are available
          if ((_isTopLevel && _rightPanelProductProvider.products.isNotEmpty) ||
              (!_isTopLevel &&
                  hasProducts &&
                  context.watch<ProductListProvider>().products.isNotEmpty))
            Container(
              margin: const EdgeInsetsDirectional.only(start: 10, end: 10),
              padding: EdgeInsets.zero,
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: context.colors.borderDefault,
                  width: 1,
                ),
              ),
              child: TextButton.icon(
                style: ButtonStyle(
                  visualDensity: VisualDensity(horizontal: -4, vertical: -4),
                ),
                onPressed: () =>
                    _openSortSheet(context, isForRightPanel: _isTopLevel),
                icon: defaultImg(
                  image: AppAssets.sortingIcon,
                  height: 17,
                  width: 17,
                  padding: const EdgeInsetsDirectional.all(5),
                  iconColor: Theme.of(context).primaryColor,
                ),
                label: CustomTextLabel(
                  text: getTranslatedValue(context, sortByLabel),
                ),
              ),
            ),
        ],
        // False on the tab copy, which is a root route — and it also gates the
        // leading slot entirely, so the drill copy must pass true or its chip
        // is dropped before it is ever built.
        showBackButton: widget.categoryId != null,
      ),
      body: setRefreshIndicator(
        refreshCallback: () async {
          context.read<CartListProvider>().getAllCartItems(context: context);
          context.read<CategoryListProvider>().resetPagination();
          await callApi(true);
          _fillViewportIfNeeded();
          if (_isTopLevel) {
            _loadSubCategoriesForSelected();
          } else {
            await checkAndLoadProducts();
          }
        },
        // No CartOverlay: as a bottom-nav tab the cart is one tap away in the
        // bar, and the overlay is only for screens pushed over it. The lists
        // still reserve [_navInset] at their end, for the nav card itself.
        child: Column(
          children: [
            Expanded(
              child: _isTopLevel ? _buildSplitView() : _buildNonTopLevelView(),
            ),
          ],
        ),
      ),
    );
  }

  /// Shown when the module genuinely has no categories — the server replies
  /// `status: 0, "No Category Found!"`. Deliberately has no Try Again: nothing
  /// failed, so retrying returns the same answer. Pull-to-refresh still works,
  /// which is why [scrollable] is false only when a parent list already owns
  /// the gesture.
  Widget _noCategoriesScreen({bool scrollable = true}) {
    return DefaultBlankItemMessageScreen(
      scrollable: scrollable,
      height: context.height * 0.65,
      image: AppAssets.noProductIcon,
      title: emptyCategoryListMessageLabel,
      description: emptyCategoryListDescriptionLabel,
    );
  }

  /// Split-view: left parent categories, right subcategories grid
  Widget _buildSplitView() {
    return Consumer<CategoryListProvider>(
      builder: (context, categoryListProvider, _) {
        if (categoryListProvider.categoryState == CategoryState.loading ||
            !_ownProductsResolved) {
          return getCategoryShimmer(context: context, count: 9);
        }
        // Only a failed request gets the error screen. `empty` is the server
        // answering "no categories" — a valid answer, not a failure, so it gets
        // its own copy and no Try Again. Both are gated on the list being
        // empty: a page-2 response of either kind must not wipe the rows
        // already on screen.
        if (categoryListProvider.categoryState == CategoryState.error &&
            categoryListProvider.categories.isEmpty) {
          return NoInternetConnectionScreen(
            height: context.height * 0.65,
            message: categoryListProvider.message,
            callback: () {
              callApi(true);
            },
          );
        }
        if (categoryListProvider.categories.isEmpty) {
          return _noCategoriesScreen();
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left rail — sibling categories (Figma 2078:7365). Fixed 97 wide,
            // as drawn: a percentage of the screen made the 64pt tile inside it
            // a different size on every phone, and the tile is the thing the
            // design dimensions. No divider of its own — the right pane draws
            // the single hairline between them.
            SizedBox(
              width: _railWidth,
              child: Builder(
                builder: (BuildContext context) {
                  // Bounded height per card: CategoryCard lays its label out
                  // with Expanded, which a ListView's unbounded main axis
                  // cannot satisfy.
                  final double cardHeight = CategoryCard.heightForWidth(
                    _railWidth - _railPadding * 2,
                    MediaQuery.textScalerOf(context),
                  );
                  return ListView.separated(
                    controller: scrollController,
                    // Always overscrollable so pull-to-refresh works with few
                    // parent categories.
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      _railPadding,
                      _railPadding,
                      _railPadding,
                      _railPadding + _navInset,
                    ),
                    itemCount:
                        categoryListProvider.categories.length +
                        (_hasOwnProducts ? 1 : 0),
                    separatorBuilder: (BuildContext context, int index) =>
                        getSizedBox(height: 12),
                    itemBuilder: (BuildContext context, int index) {
                      if (_hasOwnProducts && index == 0) {
                        return SizedBox(
                          height: cardHeight,
                          child: CategoryCard(
                            category: _ownProductsEntry,
                            selected: _ownProductsSelected,
                            onTap: () {
                              if (_ownProductsSelected) return;
                              setState(() {
                                _railTapped = true;
                                _ownProductsSelected = true;
                              });
                            },
                          ),
                        );
                      }

                      final int categoryIndex =
                          index - (_hasOwnProducts ? 1 : 0);
                      final CategoryItem category =
                          categoryListProvider.categories[categoryIndex];
                      return SizedBox(
                        height: cardHeight,
                        child: CategoryCard(
                          category: category,
                          selected:
                              !_ownProductsSelected &&
                              categoryIndex == selectedParentIndex,
                          onTap: () async {
                            if (!_ownProductsSelected &&
                                selectedParentIndex == categoryIndex) {
                              return;
                            }
                            setState(() {
                              _railTapped = true;
                              _ownProductsSelected = false;
                              selectedParentIndex = categoryIndex;
                              _isRightPanelLoading = true;
                            });
                            await _loadSubCategoriesForSelected();
                            if (mounted) {
                              setState(() => _isRightPanelLoading = false);
                            }
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Right panel - subcategories
            Expanded(child: _buildRightPanel(categoryListProvider)),
          ],
        );
      },
    );
  }

  /// 3 columns, 12 apart, cell height owned by [CategoryCard] (Figma 2078:7379).
  SliverGridDelegate _subCategoryGridDelegate(BuildContext context) {
    // The pane's own width, less the rail and both paddings — the width the
    // cells actually divide.
    final double gridWidth =
        MediaQuery.sizeOf(context).width - _railWidth - _panePadding * 2;
    final double cellWidth =
        (gridWidth - (_subCategoryColumns - 1) * _gridSpacing) /
        _subCategoryColumns;

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: _subCategoryColumns,
      crossAxisSpacing: _gridSpacing,
      mainAxisSpacing: _gridSpacing,
      mainAxisExtent: CategoryCard.heightForWidth(
        cellWidth,
        MediaQuery.textScalerOf(context),
      ),
    );
  }

  /// Product grid for the right panel, sized from the panel's own width.
  ///
  /// [paneWidth] must come from a [LayoutBuilder] on the panel, never from
  /// `MediaQuery.sizeOf(context).width * 0.80`. The rail is a fixed
  /// [_railWidth], so the panel's share of the screen is not a constant — it is
  /// 73% at 360dp, 76% at 411dp and 80% at 480dp. A flat 0.80 is only correct on
  /// a large phone; anywhere narrower it overstates the cell width.
  ///
  /// That overstatement shows up as height, not width. [productGridDelegate]
  /// returns `mainAxisExtent: cellWidth + gridInfoHeight`, the card pins its
  /// info block to exactly `gridInfoHeight`, and the image is an [Expanded] that
  /// takes the rest — so the image ends up as tall as the *estimated* cell width
  /// while being only as wide as the *real* one. Overestimate the width and the
  /// square becomes a portrait rectangle, worse the smaller the screen. Measuring
  /// makes it exactly square at every width, which is the whole point of the
  /// derived-height delegate.
  SliverGridDelegate _panelProductGridDelegate(
    BuildContext context,
    double paneWidth,
  ) {
    return productGridDelegate(
      context,
      paneWidth,
      columns: productGridColumnsForWidth(paneWidth),
      mainAxisSpacing: 8,
    );
  }

  Widget _buildRightPanel(CategoryListProvider categoryListProvider) {
    final selectedCategory =
        categoryListProvider.categories[selectedParentIndex];

    return Container(
      // No fill of its own — the page's Background/Subtle shows through, as in
      // Figma 2078:7374, and the hairline between rail and content lives here
      // rather than on the rail so there is exactly one of them.
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: context.colors.borderSubtle),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category header with arrow (only if subcategories actually exist)
          if (!_ownProductsSelected && subCategories.isNotEmpty)
            GestureDetector(
              onTap: () {
                // Build parent path: include current parents + current selected category

                Navigator.pushNamed(
                  context,
                  categoryListScreen,
                  arguments: [
                    ScrollController(),
                    selectedCategory.translations?.name ?? "",
                    selectedCategory.id.toString(),
                    selectedCategory.imageUrl,
                  ],
                );
              },
              child: Container(
                margin: EdgeInsetsDirectional.all(10),
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: context.colors.brandBackgroundDefault.withValues(
                    alpha: 0.2,
                  ),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: CustomTextLabel(
                        text: selectedCategory.translations?.name ?? "",
                        style: AppTypography.titleMedium.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward,
                        color: context.colors.brandBackgroundDefault,
                        size: 15.83,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Subcategories grid and/or Products grid
          Expanded(
            child: _isRightPanelBusy
                ? getProductListShimmer(
                    context: context,
                    isGrid: true,
                    gridDelegate: _panelProductGridDelegate,
                  )
                : (_ownProductsSelected
                      ? _parentProductProvider.products.isEmpty
                      : subCategories.isEmpty &&
                            _rightPanelProductProvider.products.isEmpty)
                ? Center(
                    child: DefaultBlankItemMessageScreen(
                      title: emptyProductListMessageLabel,
                      description: emptyProductListDescriptionLabel,
                      image: AppAssets.noProductIcon,
                    ),
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (ScrollNotification scrollInfo) {
                      if (scrollInfo.metrics.pixels >=
                          scrollInfo.metrics.maxScrollExtent - 200) {
                        if (_subCategoryProvider.hasMoreData &&
                            !isLoadingMoreSubCategories) {
                          _loadMoreSubCategories();
                        }
                        if (_parentProductProvider.hasMoreData &&
                            !_isLoadingMoreParentProducts) {
                          _loadMoreParentCategoryProducts();
                        }
                        if (_rightPanelProductProvider.hasMoreData &&
                            !isLoadingMoreProducts) {
                          _loadMoreProductsForSelectedCategory();
                        }
                      }
                      return false;
                    },
                    child: ListView(
                      // Always overscrollable so pull-to-refresh works when the
                      // panel content is short.
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(bottom: _navInset),
                      children: [
                        // Subcategories grid — a child's view, not Main's.
                        if (!_ownProductsSelected && subCategories.isNotEmpty)
                          GridView.builder(
                            padding: const EdgeInsets.all(_panePadding),
                            itemCount: subCategories.length,
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            // Height from the card, not a childAspectRatio: the
                            // label is sized by the type scale and the user's
                            // text scale, neither of which follows the cell
                            // width, so the old 78/116.5 ratio clipped the
                            // second line on a narrow pane.
                            gridDelegate: _subCategoryGridDelegate(context),
                            itemBuilder: (context, index) {
                              // Show loading indicator at the end
                              if (index == subCategories.length) {
                                return Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color:
                                          context.colors.brandBackgroundDefault,
                                    ),
                                  ),
                                );
                              }
                              final subCat = subCategories[index];
                              return CategoryCard(
                                category: subCat,
                                onTap: () {
                                  if (subCat.hasChild!) {
                                    // 👉 Open same screen (Split View)
                                    Navigator.pushNamed(
                                      context,
                                      categoryListScreen,
                                      arguments: [
                                        ScrollController(),
                                        subCat.translations?.name ?? "",
                                        subCat.id.toString(),
                                        subCat.imageUrl,
                                      ],
                                    );
                                  } else {
                                    Navigator.pushNamed(
                                      context,
                                      productListScreen,
                                      arguments: [
                                        "category",
                                        subCat.id.toString(),
                                        subCat.translations?.name ?? "",
                                      ],
                                    );
                                  }
                                },
                              );
                            },
                          ),

                        // Own products: only under this category's own
                        // panel entry, never stacked above a child's list.
                        if (_ownProductsSelected &&
                            _parentProductProvider.products.isNotEmpty) ...[
                          Container(
                            margin: EdgeInsetsDirectional.only(
                              start: Constant.size10,
                              end: Constant.size10,
                              top: Constant.size10,
                              bottom: Constant.size5,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.brandBackgroundDefault
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_offer_outlined,
                                  size: 16,
                                  color: context.colors.brandBackgroundDefault,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text:
                                              "${getTranslatedValue(context, availableInLabel)} ",
                                          style: AppTypography.bodyMedium
                                              .copyWith(
                                                color: context
                                                    .colors
                                                    .foregroundPrimary,
                                              ),
                                        ),
                                        TextSpan(
                                          text: widget.categoryName ?? "",
                                          style: AppTypography.titleSmall
                                              .copyWith(
                                                color: context
                                                    .colors
                                                    .brandBackgroundDefault,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return GridView.builder(
                                padding: EdgeInsetsDirectional.only(
                                  start: Constant.size10,
                                  end: Constant.size10,
                                  bottom: Constant.size10,
                                  top: Constant.size5,
                                ),
                                itemCount:
                                    _parentProductProvider.products.length,
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                gridDelegate: _panelProductGridDelegate(
                                  context,
                                  constraints.maxWidth,
                                ),
                                itemBuilder: (context, index) {
                                  return HomeScreenProductListItem(
                                    product:
                                        _parentProductProvider.products[index],
                                    position: index,
                                    isGrid: true,
                                    heroTagPrefix: 'cat_parent',
                                  );
                                },
                              );
                            },
                          ),
                          if (_isLoadingMoreParentProducts)
                            Padding(
                              padding: EdgeInsets.all(10),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: context.colors.brandBackgroundDefault,
                                ),
                              ),
                            ),
                        ],

                        if (!_ownProductsSelected &&
                            _rightPanelProductProvider.products.isNotEmpty) ...[
                          Container(
                            margin: EdgeInsetsDirectional.only(
                              start: Constant.size10,
                              end: Constant.size10,
                              top: Constant.size5,
                              bottom: Constant.size5,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.brandBackgroundDefault
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_offer_outlined,
                                  size: 16,
                                  color: context.colors.brandBackgroundDefault,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text:
                                              "${getTranslatedValue(context, availableInLabel)} ",
                                          style: AppTypography.bodyMedium
                                              .copyWith(
                                                color: context
                                                    .colors
                                                    .foregroundPrimary,
                                              ),
                                        ),
                                        TextSpan(
                                          text:
                                              selectedCategory
                                                  .translations
                                                  ?.name ??
                                              "",
                                          style: AppTypography.titleSmall
                                              .copyWith(
                                                color: context
                                                    .colors
                                                    .brandBackgroundDefault,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return GridView.builder(
                                padding: EdgeInsetsDirectional.only(
                                  start: Constant.size10,
                                  end: Constant.size10,
                                  bottom: Constant.size10,
                                  top: Constant.size5,
                                ),
                                itemCount:
                                    _rightPanelProductProvider.products.length,
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                gridDelegate: _panelProductGridDelegate(
                                  context,
                                  constraints.maxWidth,
                                ),
                                itemBuilder: (context, index) {
                                  return HomeScreenProductListItem(
                                    product: _rightPanelProductProvider
                                        .products[index],
                                    position: index,
                                    isGrid: true,
                                    heroTagPrefix: 'cat_sub',
                                  );
                                },
                              );
                            },
                          ),
                          if (isLoadingMoreProducts)
                            Padding(
                              padding: EdgeInsets.all(10),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: context.colors.brandBackgroundDefault,
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// Non-top-level view (when navigated into a specific category)
  Widget _buildNonTopLevelView() {
    return hasProducts
        ? productViewWithSubcategories()
        // Figma 2078:6995 — the grid sits straight on the page, padded 16. The
        // white rounded card it used to live in is gone: the tiles carry
        // Surface/Subtle, which against a white card read as a second surface
        // the design does not have.
        : ListView(
            controller: scrollController,
            // Always overscrollable so pull-to-refresh works on an empty
            // category list.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              _panePadding,
              _panePadding,
              _panePadding,
              _panePadding + _navInset,
            ),
            children: [categoryWidget()],
          );
  }

  Widget productViewWithSubcategories() {
    return ListView(
      controller: scrollController,
      // Always overscrollable so pull-to-refresh works when products are few.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: _navInset),
      children: [
        Consumer<CategoryListProvider>(
          builder: (context, categoryListProvider, _) {
            if (categoryListProvider.categoryState == CategoryState.loaded ||
                categoryListProvider.categoryState ==
                    CategoryState.loadingMore) {
              if (categoryListProvider.categories.isEmpty) {
                return SizedBox.shrink();
              }
              return Container(
                margin: EdgeInsetsDirectional.only(start: 10, end: 10, top: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.all(10),
                      child: CustomTextLabel(
                        jsonKey: categoriesLabel,
                        style: AppTypography.titleMedium.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: MediaQuery.of(context).size.height / 6,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsetsDirectional.only(
                          start: 10,
                          end: 10,
                          bottom: 10,
                        ),
                        itemCount: categoryListProvider.categories.length,
                        itemBuilder: (BuildContext context, int index) {
                          CategoryItem category =
                              categoryListProvider.categories[index];
                          return Container(
                            width: MediaQuery.of(context).size.height / 9,
                            margin: EdgeInsetsDirectional.only(end: 10),
                            child: CategoryCard(
                              category: category,
                              onTap: () {
                                if (category.hasChild!) {
                                  // Build parent path: include current parents + current category

                                  Navigator.pushNamed(
                                    context,
                                    categoryListScreen,
                                    arguments: [
                                      ScrollController(),
                                      category.translations?.name ?? "",
                                      category.id.toString(),
                                      category.imageUrl,
                                    ],
                                  );
                                } else {
                                  Navigator.pushNamed(
                                    context,
                                    productListScreen,
                                    arguments: [
                                      "category",
                                      category.id.toString(),
                                      category.translations?.name ?? "",
                                    ],
                                  );
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            } else if (categoryListProvider.categoryState ==
                CategoryState.loading) {
              return Container(
                margin: EdgeInsetsDirectional.only(start: 10, end: 10, top: 10),
                height: 120,
                child: getCategoryShimmer(context: context, count: 3),
              );
            }
            return SizedBox.shrink();
          },
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(top: 10),
          child: ProductWidget(
            voidCallBack: () {
              callProductApi(false);
            },
            from: "product_listing",
          ),
        ),
      ],
    );
  }

  Widget categoryWidget() {
    return Consumer<CategoryListProvider>(
      builder: (context, categoryListProvider, _) {
        // Rows already loaded win over the state: a page-2 response of `empty`
        // or `error` must not replace them with a whole-screen message.
        if (categoryListProvider.categories.isNotEmpty) {
          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return GridView.builder(
                itemCount:
                    categoryListProvider.categories.length +
                    (categoryListProvider.categoryState ==
                            CategoryState.loadingMore
                        ? 1
                        : 0), //categoryListProvider.categories.length,
                // The list around it owns the 16 padding now (Figma 2078:6995).
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemBuilder: (BuildContext context, int index) {
                  if (index == categoryListProvider.categories.length) {
                    return Center(child: CircularProgressIndicator());
                  }
                  CategoryItem category =
                      categoryListProvider.categories[index];
                  return CategoryCard(
                    category: category,
                    onTap: () {
                      if (category.hasChild!) {
                        // Build parent path: include current parents + current category

                        Navigator.pushNamed(
                          context,
                          categoryListScreen,
                          arguments: [
                            ScrollController(),
                            category.translations?.name ?? "",
                            category.id.toString(),
                            category.imageUrl,
                          ],
                        );
                      } else {
                        Navigator.pushNamed(
                          context,
                          productListScreen,
                          arguments: [
                            "category",
                            category.id.toString(),
                            category.translations?.name ?? "",
                          ],
                        );
                      }
                    },
                  );
                },
                gridDelegate: categoryGridDelegate(
                  // The grid's own padding is zero, so the incoming constraint
                  // is the width the cells divide.
                  constraints.maxWidth,
                  MediaQuery.textScalerOf(context),
                ),
              );
            },
          );
        } else if (categoryListProvider.categoryState ==
                CategoryState.loading ||
            categoryListProvider.categoryState == CategoryState.initial) {
          return getCategoryShimmer(context: context, count: 9);
        } else if (categoryListProvider.categoryState == CategoryState.error) {
          return NoInternetConnectionScreen(
            // Nested inside the outer ListView -> parent owns scroll/refresh.
            scrollable: false,
            height: context.height * 0.65,
            message: categoryListProvider.message,
            callback: () {
              callApi(true);
            },
          );
        } else {
          // `empty` — the category has no children. Not an error.
          return _noCategoriesScreen(scrollable: false);
        }
      },
    );
  }

  void _openSortSheet(BuildContext context, {required bool isForRightPanel}) {
    List lblSortingDisplayList = [
      sortingDefaultLabel,
      sortingNewestFirstLabel,
      sortingOldestFirstLabel,
      sortingPriceHighToLowLabel,
      sortingPriceLowToHighLabel,
      sortingDiscountHighToLowLabel,
      sortingPopularityLabel,
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: DesignConfig.setRoundedBorderSpecific(20, istop: true),
      builder: (BuildContext context1) {
        return Wrap(
          children: [
            Container(
              decoration: DesignConfig.boxDecorationSpecific(
                Theme.of(context).cardColor,
                10,
                true,
                false,
              ),
              padding: const EdgeInsets.all(15),
              child: Column(
                children: List.generate(
                  ApiAndParams.productListSortTypes.length,
                  (index) {
                    return GestureDetector(
                      onTap: () async {
                        Navigator.pop(context);
                        if (isForRightPanel) {
                          // Both right-panel sections take the sort, not just
                          // the subcategory one. Section 1 (the parent
                          // category's own products) is drawn above Section 2,
                          // so leaving it on its original order made the whole
                          // sort read as doing nothing — the grid the user is
                          // looking at is the one that never reordered.
                          setState(() {
                            // Flipped here rather than left to the providers'
                            // own `loading` state: both lists are cleared a
                            // microtask later, and a frame landing in between
                            // would flash the blank state.
                            _isRightPanelLoading = true;
                            _parentProductProvider.currentSortByOrderIndex =
                                index;
                            _rightPanelProductProvider.currentSortByOrderIndex =
                                index;
                          });
                          // Reload products with new sort order
                          final categories = context
                              .read<CategoryListProvider>()
                              .categories;
                          await Future.wait([
                            if (_parentProductProvider.products.isNotEmpty)
                              _loadParentCategoryProducts(),
                            _loadProductsForSelectedCategory(
                              _currentProductCategoryId.isNotEmpty
                                  ? _currentProductCategoryId
                                  : categories[selectedParentIndex].id
                                        .toString(),
                            ),
                          ]);
                          if (mounted) {
                            setState(() => _isRightPanelLoading = false);
                          }
                        } else {
                          setState(() {
                            context
                                    .read<ProductListProvider>()
                                    .currentSortByOrderIndex =
                                index;
                          });
                          await callProductApi(true);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            Icon(
                              (isForRightPanel
                                          ? _rightPanelProductProvider
                                                .currentSortByOrderIndex
                                          : context
                                                .read<ProductListProvider>()
                                                .currentSortByOrderIndex) ==
                                      index
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: context.colors.brandBackgroundDefault,
                            ),
                            getSizedBox(width: 10),
                            Expanded(
                              child: CustomTextLabel(
                                jsonKey: lblSortingDisplayList[index],
                                softWrap: true,
                                style: Theme.of(context).textTheme.titleMedium!
                                    .copyWith(
                                      color: context.colors.foregroundPrimary,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

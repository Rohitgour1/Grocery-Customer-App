import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/mediaPermissions.dart';

/// Product search: suggestions while typing, results once a query is submitted.
///
/// The two are separate cubits because they are separate questions.
/// [SearchSuggestionCubit] answers "which of these did you mean", from the
/// on-device index and a small server peek. [ProductSearchCubit] answers "show
/// me all of them", with paging, sort and filters. Neither can put the other
/// into a bad state, which is the part the single provider this replaces got
/// wrong.
class ProductSearchScreen extends StatefulWidget {
  const ProductSearchScreen({super.key, this.autoStartVoice = false});

  /// Open the voice sheet as soon as the screen settles, instead of waiting for
  /// the mic in this screen's own field. Set when the user tapped the mic on the
  /// home bar, where the intent was already "search by voice".
  final bool autoStartVoice;

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  final TextEditingController _query = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Filters and sort are static and outlive the screen; a price range left on
    // from the last product list would otherwise silently apply to this search.
    Constant.resetTempFilters();
    // Background, unawaited: the suggestion list works off last launch's cached
    // index until this lands, and blocking the first frame on it would undo the
    // point of having an index.
    context.read<SearchSuggestionCubit>().warmUpCatalog();

    if (widget.autoStartVoice) {
      // After the first frame, not during initState: the permission dialog and
      // the voice sheet are both routes, and pushing one while this screen is
      // still animating in drops it behind the incoming page.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        MediaPermissions.requestMicrophone(
          context,
          onGranted: _openVoiceSearch,
        );
      });
    }
  }

  @override
  void dispose() {
    // The old screen disposed nothing at all — not the controller, not its
    // listener, not the debounce timer — and called super.dispose() first.
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _focus.dispose();
    _query.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    // A page early, so the next one is already arriving by the time the user
    // reaches the bottom.
    final bool nearBottom =
        _scroll.offset >= _scroll.position.maxScrollExtent - 400;
    if (nearBottom && !_scroll.position.outOfRange) {
      context.read<ProductSearchCubit>().loadMore();
    }
  }

  /// Every keystroke. Suggestions react; the results grid only steps aside once
  /// the field is empty, so backspacing through a word does not wipe the
  /// results the user is still reading.
  void _onQueryChanged(String value) {
    context.read<SearchSuggestionCubit>().queryChanged(value);
    if (value.trim().isEmpty) context.read<ProductSearchCubit>().clear();
  }

  /// Enter, or a tap on a suggestion row.
  void _submit(String value) {
    final String query = value.trim();
    if (query.isEmpty) return;

    if (_query.text != query) _query.text = query;
    _focus.unfocus();

    context.read<SearchSuggestionCubit>().remember(query);
    context.read<ProductSearchCubit>().search(query);
  }

  /// The ↖ affordance: adopt a suggestion's text without running it.
  void _fillQuery(String value) {
    _query.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _focus.requestFocus();
    context.read<SearchSuggestionCubit>().queryChanged(value);
  }

  void _clearQuery() {
    _query.clear();
    _focus.requestFocus();
    context.read<SearchSuggestionCubit>().queryChanged("");
    context.read<ProductSearchCubit>().clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: getAppBar(
        context: context,
        title: CustomTextLabel(
          jsonKey: searchLabel,
          softWrap: true,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
        actions: <Widget>[_sortAndFilter(context)],
      ),
      body: Stack(
        children: <Widget>[
          Column(
            children: <Widget>[
              _searchField(context),
              getSizedBox(height: Constant.size5),
              Expanded(child: _body(context)),
            ],
          ),
          if (context.watch<CartProvider>().totalItemsCount > 0)
            PositionedDirectional(
              bottom: 0,
              start: 0,
              end: 0,
              child: CartOverlay(scrollController: _scroll),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Body
  // ---------------------------------------------------------------------------
  Widget _body(BuildContext context) {
    return BlocBuilder<ProductSearchCubit, ProductSearchState>(
      builder: (BuildContext context, ProductSearchState state) {
        return switch (state) {
          // Nothing submitted — suggestions own the screen.
          ProductSearchIdle() => SearchSuggestionsView(
            onSubmit: _submit,
            onFillQuery: _fillQuery,
          ),
          ProductSearchLoading() => getProductListShimmer(
            context: context,
            isGrid: true,
          ),
          ProductSearchSuccess() => _results(context, state),
          ProductSearchEmpty() => setRefreshIndicator(
            refreshCallback: () =>
                context.read<ProductSearchCubit>().reload(),
            child: DefaultBlankItemMessageScreen(
              title: searchEmptyMessageTitleLabel,
              description: searchEmptyMessageDescriptionLabel,
              image: AppAssets.noProductIcon,
            ),
          ),
          ProductSearchFailure(:final String message) =>
            NoInternetConnectionScreen(
              scrollable: false,
              height: context.height * 0.65,
              message: message,
              callback: () => context.read<ProductSearchCubit>().reload(),
            ),
        };
      },
    );
  }

  Widget _results(BuildContext context, ProductSearchSuccess state) {
    return setRefreshIndicator(
      refreshCallback: () async {
        context.read<CartListProvider>().getAllCartItems(context: context);
        await context.read<ProductSearchCubit>().reload();
      },
      child: SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsetsDirectional.only(
          bottom: context.watch<CartProvider>().totalItemsCount > 0
              ? context.height * 0.065
              : 0,
        ),
        child: Column(
          children: <Widget>[
            ProductGridViewListingWidget(
              context: context,
              products: state.products,
              heroTagPrefix: 'search-grid',
            ),
            if (state.isLoadingMore)
              Padding(
                padding: EdgeInsets.all(Constant.size10),
                child: getLoadingIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Search field
  // ---------------------------------------------------------------------------
  Widget _searchField(BuildContext context) {
    return Container(
      color: Theme.of(context).cardColor,
      padding: EdgeInsets.symmetric(
        horizontal: Constant.size10,
        vertical: Constant.size10,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Container(
              decoration: DesignConfig.boxDecoration(
                Theme.of(context).scaffoldBackgroundColor,
                10,
              ),
              padding: EdgeInsetsDirectional.only(
                start: Constant.size10,
                end: Constant.size5,
              ),
              child: Row(
                children: <Widget>[
                  defaultImg(
                    image: AppAssets.searchIcon,
                    iconColor: context.colors.foregroundPrimary,
                    height: 24,
                    width: 24,
                  ),
                  getSizedBox(width: Constant.size10),
                  Expanded(
                    child: TextField(
                      autofocus: true,
                      focusNode: _focus,
                      controller: _query,
                      // The keyboard's own action is how a query is submitted,
                      // so it has to say so.
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: _submit,
                      style: AppTypography.bodyLarge.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          vertical: Constant.size15,
                        ),
                        hintText: getTranslatedValue(
                          context,
                          productSearchHintLabel,
                        ),
                        hintStyle: AppTypography.bodyLarge.copyWith(
                          color: context.colors.foregroundTertiary,
                        ),
                      ),
                    ),
                  ),
                  // Rebuilds on every keystroke, and only this subtree does —
                  // the grid must not.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _query,
                    builder: (BuildContext context, TextEditingValue value, _) {
                      if (value.text.isEmpty) return const SizedBox.shrink();
                      return IconButton(
                        onPressed: _clearQuery,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.close,
                          size: 18,
                          color: context.colors.foregroundTertiary,
                        ),
                      );
                    },
                  ),
                  GestureDetector(
                    onTap: () => MediaPermissions.requestMicrophone(
                      context,
                      onGranted: _openVoiceSearch,
                    ),
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(end: Constant.size5),
                      child: defaultImg(
                        image: AppAssets.voiceSearchIcon,
                        iconColor: context.colors.foregroundTertiary,
                        height: 24,
                        width: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          getSizedBox(width: Constant.size10),
          GestureDetector(
            onTap: () => MediaPermissions.requestCamera(
              context,
              onGranted: _openScanner,
            ),
            child: Container(
              decoration: DesignConfig.boxDecoration(
                context.colors.brandBackgroundDefault,
                10,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              child: defaultImg(
                image: AppAssets.barcodeScannerIcon,
                iconColor: Colors.white,
                height: 24,
                width: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // App bar actions
  // ---------------------------------------------------------------------------
  /// Only meaningful once there are results to narrow, so it follows the state
  /// rather than the old `products.length > 0` read off a provider.
  Widget _sortAndFilter(BuildContext context) {
    return BlocBuilder<ProductSearchCubit, ProductSearchState>(
      builder: (BuildContext context, ProductSearchState state) {
        if (state is! ProductSearchSuccess) return const SizedBox.shrink();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _chip(
              context,
              icon: AppAssets.filterIcon,
              jsonKey: filterLabel,
              onTap: () => _openFilters(context),
            ),
            // A search that matched nothing is a success too, and there is no
            // ordering of zero results — picking one only re-ran the search.
            // Filter stays, since it is the way out of a filter that matched
            // nothing.
            if (state.products.isNotEmpty)
              _chip(
              context,
              icon: AppAssets.sortingIcon,
              jsonKey: sortByLabel,
              // The redesigned shared sheet, the same one the product list
              // screen uses. The old inline copy here was 150 lines and read
              // its selection off the provider instead of Constant, so sorting
              // in search and sorting in a list disagreed.
              onTap: () => showSortBottomSheet(
                context,
                onApply: () => context.read<ProductSearchCubit>().reload(),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openFilters(BuildContext context) async {
    final ProductSearchCubit cubit = context.read<ProductSearchCubit>();
    final ProductSearchState state = cubit.state;
    if (state is! ProductSearchSuccess) return;

    // The unit list and the price bounds are facets of the response, so they
    // come off the state rather than being re-derived here.
    final Object? applied = await showProductFilterSheet(
      context,
      sizes: state.sizes,
      totalMaxPrice: state.maxPrice,
      totalMinPrice: state.minPrice,
      selectedCategoryId: Constant.selectedCategories,
    );
    if (applied == true) cubit.reload();
  }

  Widget _chip(
    BuildContext context, {
    required String icon,
    required String jsonKey,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsetsDirectional.only(end: 8),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: context.colors.borderDefault, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          defaultImg(
            image: icon,
            height: 14,
            width: 14,
            padding: const EdgeInsetsDirectional.only(
              top: 7,
              bottom: 7,
              end: 2,
            ),
            iconColor: Theme.of(context).primaryColor,
          ),
          CustomTextLabel(
            jsonKey: jsonKey,
            softWrap: true,
            style: TextStyle(color: context.colors.brandBackgroundDefault),
          ),
        ],
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Voice and scanner
  // ---------------------------------------------------------------------------
  Future<void> _openVoiceSearch() async {
    final String? spoken = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      shape: DesignConfig.setRoundedBorderSpecific(20, istop: true),
      builder: (BuildContext _) => ChangeNotifierProvider<VoiceSearchProvider>(
        create: (BuildContext _) => VoiceSearchProvider(),
        child: const SpeechToTextSearch(),
      ),
    );

    if (spoken == null || spoken.trim().isEmpty || !mounted) return;
    _query.text = spoken;
    // Speaking a query is submitting it — nobody dictates a word and then
    // reaches for the keyboard's search key.
    _submit(spoken);
  }

  Future<void> _openScanner() async {
    final Object? code = await Navigator.pushNamed(context, barCodeScanner);
    if (code == null || code == "-1" || !mounted) return;
    if (!context.mounted) return;
    Navigator.pushNamed(
      context,
      productListScreen,
      // [from, id, title] — a scan opens the listing, because one barcode can
      // match several sellers' products.
      arguments: <dynamic>["barcode", code.toString(), code.toString()],
    );
  }
}

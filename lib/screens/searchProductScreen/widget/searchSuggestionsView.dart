import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/helper/utils/generalImports.dart';

/// What fills the search screen before a query is submitted.
///
/// The screen used to run the products endpoint on every typing pause and draw
/// the full grid underneath, which meant the first thing a half-typed query
/// produced was a shimmer of product cards for a word the user had not finished
/// writing. This list answers a cheaper question — "which of these did you
/// mean?" — and the grid is what a submitted query gets.
///
/// Rows come from three places with three different latencies: recents and the
/// category/brand index are on-device and are already in the state when this
/// builds; products arrive from the server a moment later and slot in at the
/// bottom, so nothing above them moves when they land.
class SearchSuggestionsView extends StatelessWidget {
  const SearchSuggestionsView({
    super.key,
    required this.onSubmit,
    required this.onFillQuery,
  });

  /// Run this query and show the results grid.
  final ValueChanged<String> onSubmit;

  /// Put this query in the field without running it — the ↖ affordance, so a
  /// suggestion can be refined rather than accepted.
  final ValueChanged<String> onFillQuery;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchSuggestionCubit, SearchSuggestionState>(
      builder: (BuildContext context, SearchSuggestionState state) {
        return switch (state) {
          SearchSuggestionRecents(:final List<String> recents) => _recentsList(
            context,
            recents,
          ),
          SearchSuggestionResults() => _resultsList(context, state),
        };
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Empty field
  // ---------------------------------------------------------------------------
  Widget _recentsList(BuildContext context, List<String> recents) {
    if (recents.isEmpty) {
      return DefaultBlankItemMessageScreen(
        scrollable: false,
        title: "",
        description: enterTextToSearchTheProductsLabel,
        image: AppAssets.noSearchFoundIcon,
      );
    }

    return ListView(
      padding: EdgeInsets.symmetric(vertical: Constant.size10),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: <Widget>[
        _header(
          context,
          jsonKey: recentSearchesLabel,
          trailing: _textButton(
            context,
            jsonKey: recentSearchesClearLabel,
            onTap: () => context.read<SearchSuggestionCubit>().clearRecents(),
          ),
        ),
        for (final String query in recents)
          _row(
            context,
            // No history glyph in the icon set, and one borrowed from another
            // screen would read as that screen's meaning. Material's own is
            // unambiguous and costs no asset.
            leading: Icon(
              Icons.history,
              size: 20,
              color: context.colors.foregroundTertiary,
            ),
            label: query,
            onTap: () => onSubmit(query),
            trailing: _iconButton(
              context,
              icon: Icons.close,
              tooltipJsonKey: recentSearchesClearLabel,
              onTap: () =>
                  context.read<SearchSuggestionCubit>().removeRecent(query),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Something typed
  // ---------------------------------------------------------------------------
  Widget _resultsList(BuildContext context, SearchSuggestionResults state) {
    final List<SearchSuggestion> categories = state.local
        .whereType<CategorySuggestion>()
        .toList(growable: false);
    final List<SearchSuggestion> brands = state.local
        .whereType<BrandSuggestion>()
        .toList(growable: false);

    return ListView(
      padding: EdgeInsets.only(bottom: Constant.size10),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: <Widget>[
        // Always first, always the same place: this is the row that says
        // pressing Enter is an option, which is otherwise invisible on a screen
        // whose old behaviour was to search on its own.
        _row(
          context,
          leading: defaultImg(
            image: AppAssets.searchIcon,
            height: 20,
            width: 20,
            iconColor: context.colors.brandBackgroundDefault,
          ),
          label: state.query,
          labelPrefixJsonKey: searchLabel,
          onTap: () => onSubmit(state.query),
        ),
        getDivider(),
        ..._section(context, state.recents, null, onFill: onFillQuery),
        ..._section(context, categories, categoriesLabel),
        ..._section(context, brands, brandsLabel),
        ..._section(context, state.products, productsLabel),
        if (state.isLoadingProducts) _productsPlaceholder(context),
      ],
    );
  }

  List<Widget> _section(
    BuildContext context,
    List<SearchSuggestion> items,
    String? headerJsonKey, {
    ValueChanged<String>? onFill,
  }) {
    if (items.isEmpty) return const <Widget>[];
    return <Widget>[
      if (headerJsonKey != null) _header(context, jsonKey: headerJsonKey),
      for (final SearchSuggestion item in items)
        _row(
          context,
          leading: _leadingFor(context, item),
          label: item.label,
          onTap: () => _open(context, item),
          trailing: onFill == null
              ? null
              : _iconButton(
                  context,
                  icon: Icons.north_west,
                  tooltipJsonKey: searchLabel,
                  onTap: () => onFill(item.label),
                ),
        ),
    ];
  }

  Widget _leadingFor(BuildContext context, SearchSuggestion item) =>
      switch (item) {
        RecentSearchSuggestion() => Icon(
          Icons.history,
          size: 20,
          color: context.colors.foregroundTertiary,
        ),
        CategorySuggestion(:final String imageUrl) => _thumb(imageUrl),
        BrandSuggestion(:final String imageUrl) => _thumb(imageUrl),
        ProductSuggestion(:final ProductListItem product) => _thumb(
          product.imageUrl ?? "",
        ),
      };

  Widget _thumb(String url) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: SizedBox(
      height: 32,
      width: 32,
      child: setNetworkImg(image: url, height: 32, width: 32, boxFit: BoxFit.cover),
    ),
  );

  /// Where each kind goes. Exhaustive over the sealed type on purpose — a new
  /// suggestion kind must not compile until this says what tapping it does.
  void _open(BuildContext context, SearchSuggestion item) {
    switch (item) {
      case RecentSearchSuggestion():
        onSubmit(item.label);
      case CategorySuggestion(:final String id, :final String label):
        Navigator.pushNamed(
          context,
          productListScreen,
          arguments: <dynamic>["category", id, label],
        );
      case BrandSuggestion(:final String id, :final String label):
        Navigator.pushNamed(
          context,
          productListScreen,
          arguments: <dynamic>["brand", id, label],
        );
      case ProductSuggestion(:final ProductListItem product):
        Navigator.pushNamed(
          context,
          productDetailScreen,
          arguments: <dynamic>[
            product.id.toString(),
            item.label,
            product,
            "search",
          ],
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Pieces
  // ---------------------------------------------------------------------------
  Widget _header(
    BuildContext context, {
    required String jsonKey,
    Widget? trailing,
  }) => Padding(
    padding: EdgeInsetsDirectional.only(
      start: Constant.size15,
      end: Constant.size10,
      top: Constant.size15,
      bottom: Constant.size5,
    ),
    child: Row(
      children: <Widget>[
        Expanded(
          child: CustomTextLabel(
            jsonKey: jsonKey,
            style: AppTypography.labelLarge.copyWith(
              color: context.colors.foregroundTertiary,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    ),
  );

  Widget _row(
    BuildContext context, {
    required Widget leading,
    required String label,
    required VoidCallback onTap,
    Widget? trailing,
    String? labelPrefixJsonKey,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsetsDirectional.only(
        start: Constant.size15,
        end: Constant.size10,
        top: Constant.size10,
        bottom: Constant.size10,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(width: 32, child: Center(child: leading)),
          getSizedBox(width: Constant.size10),
          Expanded(
            child: labelPrefixJsonKey == null
                ? CustomTextLabel(
                    text: label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  )
                : Row(
                    children: <Widget>[
                      CustomTextLabel(
                        jsonKey: labelPrefixJsonKey,
                        style: AppTypography.bodyLarge.copyWith(
                          color: context.colors.foregroundTertiary,
                        ),
                      ),
                      getSizedBox(width: 4),
                      Flexible(
                        child: CustomTextLabel(
                          text: '"$label"',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyLarge.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    ),
  );

  Widget _iconButton(
    BuildContext context, {
    required IconData icon,
    required String tooltipJsonKey,
    required VoidCallback onTap,
  }) => IconButton(
    onPressed: onTap,
    visualDensity: VisualDensity.compact,
    tooltip: getTranslatedValue(context, tooltipJsonKey),
    icon: Icon(icon, size: 18, color: context.colors.foregroundTertiary),
  );

  Widget _textButton(
    BuildContext context, {
    required String jsonKey,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: Constant.size5),
      child: CustomTextLabel(
        jsonKey: jsonKey,
        style: AppTypography.labelLarge.copyWith(
          color: context.colors.brandBackgroundDefault,
        ),
      ),
    ),
  );

  /// Three grey rows where the server's products will land, so the list does
  /// not grow under a finger already reaching for a category above.
  Widget _productsPlaceholder(BuildContext context) => Column(
    children: <Widget>[
      _header(context, jsonKey: productsLabel),
      for (int i = 0; i < 3; i++)
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: Constant.size15,
            end: Constant.size10,
            top: Constant.size10,
            bottom: Constant.size10,
          ),
          child: Row(
            children: <Widget>[
              CustomShimmer(height: 32, width: 32, borderRadius: 6),
              getSizedBox(width: Constant.size10),
              CustomShimmer(height: 14, width: context.width * 0.45),
            ],
          ),
        ),
    ],
  );
}

import 'package:project/helper/utils/generalImports.dart';

/// Category tab of the filter sheet (Figma node 1283:7493).
///
/// Two panes: a narrow rail of root categories on the left, and the children
/// of whichever one is open as a three-column grid on the right. The grid
/// drills further into any child that has children of its own, with the
/// heading's back button walking back up.
///
/// This replaces the old chip list + nested [Navigator] drill-down: the design
/// browses the tree in place, so a route stack per level bought nothing and
/// made the "which level am I on" question harder than it needed to be.
class FilterCategoryPane extends StatefulWidget {
  const FilterCategoryPane({super.key});

  @override
  State<FilterCategoryPane> createState() => _FilterCategoryPaneState();
}

class _FilterCategoryPaneState extends State<FilterCategoryPane> {
  /// Two lists that page independently, so they get one provider each rather
  /// than a single one both panes would fight over.
  final CategoryListProvider _roots = CategoryListProvider();
  final CategoryListProvider _children = CategoryListProvider();

  final ScrollController _railController = ScrollController();
  final ScrollController _gridController = ScrollController();

  /// Browsing path, root first. Its last entry is what the right pane shows
  /// the children of; the back button pops one level.
  final List<CategoryItem> _trail = [];

  /// True while the open branch was chosen by [_loadRoots], not by the user.
  ///
  /// The rail marks the open branch exactly the way it marks a picked category
  /// (Figma 1283:7493), so a branch nobody opened must not wear that highlight
  /// — that is what made the first root read as an active filter on arrival.
  bool _autoOpened = false;

  static const double _railWidth = 97;
  static const double _padding = 16;
  static const double _gap = 12;
  static const double _labelGap = 6;
  static const int _labelMaxLines = 2;

  @override
  void initState() {
    super.initState();
    _railController.addListener(() => _onScroll(_railController, _roots));
    _gridController.addListener(() => _onScroll(_gridController, _children));
    Future.delayed(Duration.zero).then((_) => _loadRoots());
  }

  @override
  void dispose() {
    _railController.dispose();
    _gridController.dispose();
    _roots.dispose();
    _children.dispose();
    super.dispose();
  }

  void _onScroll(ScrollController controller, CategoryListProvider provider) {
    if (!controller.hasClients || !mounted) return;
    if (!provider.hasMoreData) return;
    if (provider.categoryState == CategoryState.loading ||
        provider.categoryState == CategoryState.loadingMore) {
      return;
    }
    if (provider != _roots && _trail.isEmpty) return;
    if (controller.position.pixels > 0.7 * controller.position.maxScrollExtent) {
      _fetch(provider, provider == _roots ? "0" : _trail.last.id.toString());
    }
  }

  Future<void> _fetch(
    CategoryListProvider provider,
    String categoryId, {
    bool reset = false,
  }) async {
    if (reset) provider.resetPagination();
    await provider.getCategoryApiProvider(
      context: context,
      params: {ApiAndParams.categoryId: categoryId},
    );
  }

  Future<void> _loadRoots() async {
    await _fetch(_roots, "0", reset: true);
    if (!mounted || _trail.isNotEmpty) return;

    // Reopening the sheet: pick the browse path back up, so a category picked
    // further down the tree is on screen instead of hidden behind a rail the
    // user has to navigate again.
    final List<CategoryItem> saved = Constant.selectedCategoryTrail;
    if (saved.isNotEmpty) {
      setState(() => _trail.addAll(saved));
      _fetch(_children, _trail.last.id.toString(), reset: true);
      return;
    }

    // Otherwise open the first branch so the right pane is never blank on a
    // tree that has one — the design has no "nothing selected" state — but
    // leave it unhighlighted, since the user did not choose it.
    for (final CategoryItem category in _roots.categories) {
      if (category.hasChild == true) {
        _open(category, depth: 0, byUser: false);
        return;
      }
    }

    // Nothing to browse into. Rebuild so the right pane can say so — it is
    // outside the rail's [ListenableBuilder], so the roots landing does not
    // reach it on its own.
    setState(() {});
  }

  /// Show [category]'s children, truncating the trail to [depth] first so the
  /// rail replaces the path while the grid appends to it.
  void _open(CategoryItem category, {required int depth, bool byUser = true}) {
    setState(() {
      _trail.removeRange(depth, _trail.length);
      _trail.add(category);
      _autoOpened = !byUser;
    });
    if (_gridController.hasClients) _gridController.jumpTo(0);
    _fetch(_children, category.id.toString(), reset: true);
    _rememberTrail();
  }

  /// Persist the browse path for the next time the sheet opens. An auto-opened
  /// branch is not persisted — it is a placeholder, not a place the user chose.
  void _rememberTrail() {
    Constant.selectedCategoryTrail = _autoOpened
        ? <CategoryItem>[]
        : List<CategoryItem>.from(_trail);
  }

  void _back() {
    if (_trail.length < 2) return;
    setState(() => _trail.removeLast());
    _rememberTrail();
    _fetch(_children, _trail.last.id.toString(), reset: true);
  }

  /// Close the branch open at [depth] and everything under it. Closing the root
  /// leaves the trail empty, which is what clears the rail's highlight.
  void _collapse(int depth) {
    setState(() => _trail.removeRange(depth, _trail.length));
    _rememberTrail();
    if (_trail.isEmpty) {
      _children.resetPagination();
      return;
    }
    _fetch(_children, _trail.last.id.toString(), reset: true);
  }

  /// A category with children is a branch to walk into; one without is a leaf
  /// the filter can actually be set to.
  void _tap(CategoryItem category, {required int depth}) {
    final ProductFilterProvider filters = context.read<ProductFilterProvider>();
    final String id = category.id.toString();

    // A picked category is a filter value first and a branch second. Without
    // this, anything already in `selectedCategories` that also has children
    // could never be cleared — every tap drilled into it instead of toggling.
    if (filters.selectedCategories.contains(id)) {
      filters.addRemoveCategories(id);
      return;
    }

    if (category.hasChild == true) {
      if (depth < _trail.length && _trail[depth].id == category.id) {
        // An auto-opened branch is already on screen but unhighlighted, so the
        // first tap adopts it rather than closing something nobody opened.
        if (_autoOpened) {
          setState(() => _autoOpened = false);
          _rememberTrail();
          return;
        }
        // Tapping the branch already open closes it. The rail marks the open
        // branch the same way it marks a picked leaf (Figma 1283:7493), so
        // without a way back out that highlight looks like a selection stuck
        // on, with no way to clear it.
        _collapse(depth);
        return;
      }
      _open(category, depth: depth);
      return;
    }

    filters.addRemoveCategories(id);
  }

  bool _isPicked(BuildContext context, CategoryItem category) {
    return context.watch<ProductFilterProvider>().selectedCategories.contains(
      category.id.toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: _railWidth, child: _buildRail()),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: context.colors.borderSubtle),
              ),
            ),
            child: _buildContent(),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Left rail: root categories, one per row.
  // ---------------------------------------------------------------------------
  Widget _buildRail() {
    return ListenableBuilder(
      listenable: _roots,
      builder: (BuildContext context, _) {
        if (_roots.categoryState == CategoryState.loading) {
          return _shimmer(count: 4, padding: const EdgeInsets.all(_padding));
        }
        return ListView.separated(
          controller: _railController,
          padding: const EdgeInsets.all(_padding),
          itemCount: _roots.categories.length,
          separatorBuilder: (_, __) => getSizedBox(height: _gap),
          itemBuilder: (BuildContext context, int index) {
            final CategoryItem category = _roots.categories[index];
            return _FilterCategoryCard(
              category: category,
              // The rail marks the branch being browsed as well as a picked
              // leaf: at this level they are the same affordance — but only
              // once the user has actually opened it, see [_autoOpened].
              selected:
                  (!_autoOpened &&
                      _trail.isNotEmpty &&
                      _trail.first.id == category.id) ||
                  _isPicked(context, category),
              onTap: () => _tap(category, depth: 0),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Right pane: heading + children grid.
  // ---------------------------------------------------------------------------
  Widget _buildContent() {
    if (_trail.isEmpty) {
      // No branch open. On a tree where no root has children there is nothing
      // to browse at all, so say so rather than leaving half the sheet blank.
      // A branch the user closed themselves needs no explanation.
      final bool nothingToBrowse =
          _roots.categoryState != CategoryState.loading &&
          _roots.categories.isNotEmpty &&
          !_roots.categories.any((CategoryItem c) => c.hasChild == true);
      return nothingToBrowse ? _emptyState() : const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(_padding, _padding, _padding, 0),
          child: filterDrillHeader(
            context,
            _trail.last.translations?.name ?? "",
            // Only past the first level: at the top of a branch the rail is
            // already the way back out.
            _trail.length > 1 ? _back : null,
          ),
        ),
        Expanded(child: _buildGrid()),
      ],
    );
  }

  Widget _buildGrid() {
    return ListenableBuilder(
      listenable: _children,
      builder: (BuildContext context, _) {
        if (_children.categoryState == CategoryState.loading) {
          return _shimmer(
            count: 3,
            padding: const EdgeInsets.all(_padding),
            columns: 3,
          );
        }
        // `has_child` is true whenever a category has children at all, active
        // or not, so a branch whose children are every one of them disabled
        // opens onto an empty list. Left as a bare grid that reads as the pane
        // having failed to load.
        if (_children.categories.isEmpty) return _emptyState();
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double cell =
                (constraints.maxWidth - 2 * _padding - 2 * _gap) / 3;
            return GridView.builder(
              controller: _gridController,
              padding: const EdgeInsets.all(_padding),
              itemCount: _children.categories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: _gap,
                mainAxisSpacing: _gap,
                // The tile is square, so the row's height is the cell width
                // plus the label's own line box — which follows the user's
                // text scale, not the width.
                mainAxisExtent: cell + _labelGap + _labelHeight(context),
              ),
              itemBuilder: (BuildContext context, int index) {
                final CategoryItem category = _children.categories[index];
                return _FilterCategoryCard(
                  category: category,
                  selected: _isPicked(context, category),
                  onTap: () => _tap(category, depth: _trail.length),
                );
              },
            );
          },
        );
      },
    );
  }

  double _labelHeight(BuildContext context) {
    final TextStyle style = AppTypography.labelMedium;
    return _labelMaxLines *
        MediaQuery.textScalerOf(context).scale(style.fontSize!) *
        style.height!;
  }

  /// Shown where the child grid would be when there is nothing to put in it.
  /// Same illustration and copy the Categories screen uses for its own empty
  /// sub-category panel, so the two read as one app.
  Widget _emptyState() {
    return const Center(
      child: DefaultBlankItemMessageScreen(
        image: AppAssets.noProductIcon,
        title: emptyProductListMessageLabel,
        description: emptyProductListDescriptionLabel,
        // The pane is a fixed-height column inside the sheet, not a page.
        scrollable: false,
      ),
    );
  }

  Widget _shimmer({
    required int count,
    required EdgeInsets padding,
    int columns = 1,
  }) {
    return GridView.count(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: columns,
      crossAxisSpacing: _gap,
      mainAxisSpacing: _gap,
      children: List.generate(
        count * columns,
        (_) => CustomShimmer(borderRadius: 12),
      ),
    );
  }
}

/// Figma "Category Card" (node 1283:7618): a square image tile with the name
/// centered under it. Selected swaps the tile to the brand wash and outlines
/// it.
///
/// Deliberately not the home screen's [CategoryCard]: that one has no selected
/// state and paints its tile from the admin's per-category colour, which is
/// the thing this tile's selection has to be readable against.
class _FilterCategoryCard extends StatelessWidget {
  final CategoryItem category;
  final bool selected;
  final VoidCallback onTap;

  const _FilterCategoryCard({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        // Min, and the label is not Expanded: the rail lays these out in a
        // ListView, where the incoming height is unbounded and a flex child
        // would throw. The grid pins the row height instead.
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: selected
                    ? context.colors.brandBackgroundSubtle
                    : context.colors.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? context.colors.brandBorderDefault
                      : Colors.transparent,
                ),
              ),
              child: setNetworkImg(
                image: category.imageUrl ?? "",
                boxFit: BoxFit.contain,
              ),
            ),
          ),
          getSizedBox(height: 6),
          CustomTextLabel(
            text: category.translations?.name ?? "",
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

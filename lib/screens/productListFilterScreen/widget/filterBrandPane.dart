import 'package:project/helper/utils/generalImports.dart';

/// Brand tab of the filter sheet.
///
/// Fed by the `brands` API — the same one the Brands screen uses — rather than
/// the product list's `brands` facet the tab used to read. That facet is not in
/// the `get_product` response at all, so the tab could never appear no matter
/// how many brands the admin had.
///
/// Multi-select: the list goes out as `brand_ids`, which the API takes as a
/// comma-separated list.
class FilterBrandPane extends StatefulWidget {
  final BrandListProvider provider;

  /// Fetches the next page; the sheet owns the params.
  final VoidCallback onLoadMore;

  const FilterBrandPane({
    super.key,
    required this.provider,
    required this.onLoadMore,
  });

  @override
  State<FilterBrandPane> createState() => _FilterBrandPaneState();
}

class _FilterBrandPaneState extends State<FilterBrandPane> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients || !widget.provider.hasMoreData) return;
    if (widget.provider.brandState == BrandState.loading ||
        widget.provider.brandState == BrandState.loadingMore) {
      return;
    }
    if (_controller.position.pixels > 0.7 * _controller.position.maxScrollExtent) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.provider,
      builder: (BuildContext context, _) {
        if (widget.provider.brandState == BrandState.loading) {
          return filterPaneShimmer();
        }
        final List<BrandItem> brands = widget.provider.brands;
        final ProductFilterProvider filter = context
            .watch<ProductFilterProvider>();
        return ListView.builder(
          controller: _controller,
          padding: const EdgeInsets.all(16),
          itemCount: brands.length,
          itemBuilder: (BuildContext context, int index) {
            final BrandItem brand = brands[index];
            return FilterSelectionChip(
              label: brand.translations?.name ?? brand.name ?? "",
              selected: filter.selectedBrands.contains(brand.id.toString()),
              onTap: () =>
                  filter.addRemoveBrandIds(brand.id.toString()),
            );
          },
        );
      },
    );
  }
}

/// Loading placeholder shaped like the chip list it replaces.
Widget filterPaneShimmer({int count = 6}) {
  return ListView.builder(
    padding: const EdgeInsets.all(16),
    physics: const NeverScrollableScrollPhysics(),
    itemCount: count,
    itemBuilder: (_, __) => const CustomShimmer(
      height: 48,
      borderRadius: 12,
      margin: EdgeInsets.only(bottom: 12),
    ),
  );
}

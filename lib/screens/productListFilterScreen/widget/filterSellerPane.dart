import 'package:project/helper/utils/generalImports.dart';

/// Seller tab of the filter sheet.
///
/// Single-select, because `get_product` filters on `seller_id` (singular) and
/// has no plural form — verified against the API rather than assumed: an
/// unknown id returns 0 products, so the param is honoured.
///
/// The list comes from the `sellers` API, which is scoped to the delivery
/// location already, so every seller shown can actually serve the user.
class FilterSellerPane extends StatelessWidget {
  final SellerListProvider provider;

  const FilterSellerPane({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: provider,
      builder: (BuildContext context, _) {
        if (provider.sellerState == SellerState.loading) {
          return filterPaneShimmer();
        }
        final List<SellerItem> sellers = provider.sellers;
        final ProductFilterProvider filter = context
            .watch<ProductFilterProvider>();
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sellers.length,
          itemBuilder: (BuildContext context, int index) {
            final SellerItem seller = sellers[index];
            return FilterSelectionChip(
              label: sellerDisplayName(seller),
              selected: filter.selectedSeller == seller.id.toString(),
              onTap: () => filter.setSeller(seller.id.toString()),
            );
          },
        );
      },
    );
  }
}

/// The store's name, preferring the translated fields: the `sellers` response
/// carries the name only inside `translations`, so the model's top-level
/// [SellerItem.name] parses to the string "null".
String sellerDisplayName(SellerItem seller) {
  final String translated =
      seller.translations?.storeName ?? seller.translations?.name ?? "";
  if (translated.isNotEmpty && translated != "null") return translated;
  final String store = seller.storeName ?? "";
  if (store.isNotEmpty && store != "null") return store;
  final String name = seller.name ?? "";
  return name == "null" ? "" : name;
}

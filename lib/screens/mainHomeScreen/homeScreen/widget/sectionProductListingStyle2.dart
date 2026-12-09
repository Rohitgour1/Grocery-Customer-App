import 'package:project/helper/utils/generalImports.dart';

class SectionProductListStyle2 extends StatelessWidget {
  final List<ProductListItem> products;
  final String? heroTagPrefix;

  const SectionProductListStyle2({
    super.key,
    required this.products,
    this.heroTagPrefix,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        itemCount: products.length,
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (BuildContext context, int index) {
          ProductListItem product = products[index];
          return HomeScreenProductListItem(
            product: product,
            position: index,
            isGrid: true,
            heroTagPrefix: heroTagPrefix,
          );
        },
        // Square image via a derived cell height — see [productGridDelegate].
        // The grid itself has no padding; the 16 either side comes from the
        // Padding above, so that is what the width has to account for.
        gridDelegate: productGridDelegate(
          context,
          MediaQuery.sizeOf(context).width - 32,
          spacing: 12,
          mainAxisSpacing: 16,
          horizontalPadding: 0,
        ),
      ),
    );
  }
}

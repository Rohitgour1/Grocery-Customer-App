import 'package:project/helper/utils/generalImports.dart';
import 'package:project/screens/productDetailScreen/widget/productDetailRecentlyViewedWidget.dart';
import 'package:project/screens/productDetailScreen/widget/productDetailSimilarProductsWidget.dart';

/// Product detail body — composes the page sections in scroll order.
///
/// Each section owns its own layout and provider reads; this widget only decides
/// the order and the spacing between them. Sections that have nothing to show
/// (no reviews, no similar products) collapse themselves.
class ProductDetailWidget extends StatelessWidget {
  final BuildContext context;
  final ProductData product;
  final String? heroTag;

  const ProductDetailWidget({
    super.key,
    required this.context,
    required this.product,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // Sections are full-bleed white bands; this shaded backdrop is what shows
      // through the 12pt gaps between them (Figma "Body Background - Shaded").
      color: context.colors.surfaceSubtle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        // Figma spaces every Details Container section by exactly 12pt.
        spacing: 12,
        children: [
          ProductImagesSection(product: product, heroTag: heroTag),
          ProductHeaderSection(product: product),
          // Food only, and only when the product has groups — the section
          // collapses itself otherwise. Sits between the variant picker and the
          // store, exactly where the design puts it.
          ProductAddonsSection(product: product),
          ProductStoreSection(product: product),
          ProductPolicySection(product: product),
          ProductSpecificationSection(product: product),
          ProductOverviewSection(product: product),
          ProductReviewsSection(product: product),
          ChangeNotifierProvider<RecentlyVisitedProvider>(
            create: (context) => RecentlyVisitedProvider(),
            child: ProductRecentlyViewedWidget(productId: product.id),
          ),
          ChangeNotifierProvider<ProductListProvider>(
            create: (context) => ProductListProvider(),
            child: ProductDetailSimilarProductsWidget(
              tags: context
                  .read<ProductDetailProvider>()
                  .productDetail
                  .data
                  .tagNames,
              slug: context
                  .read<ProductDetailProvider>()
                  .productDetail
                  .data
                  .slug,
            ),
          ),
        ],
      ),
    );
  }
}

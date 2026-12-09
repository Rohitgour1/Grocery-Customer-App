import 'package:project/helper/utils/generalImports.dart';

class ProductRecentlyViewedWidget extends StatefulWidget {
  final String productId;

  const ProductRecentlyViewedWidget({super.key, required this.productId});

  @override
  State<ProductRecentlyViewedWidget> createState() =>
      _ProductRecentlyViewedWidgetState();
}

class _ProductRecentlyViewedWidgetState
    extends State<ProductRecentlyViewedWidget> {
  Future<void> fetchRecentlyViewedProducts() async {
    try {
      final provider = context.read<RecentlyVisitedProvider>();
      provider.reset();

      Map<String, String> params = {ApiAndParams.productId: widget.productId};

      await provider.getRecentlyVisitedProvider(
        context: context,
        params: params,
      );
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Constant.session.isUserLoggedIn()) {
        fetchRecentlyViewedProducts();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!Constant.session.isUserLoggedIn()) {
      return const SizedBox.shrink();
    }

    return Consumer<RecentlyVisitedProvider>(
      builder: (context, recentlyVisitedProvider, _) {
        final products = recentlyVisitedProvider.recentlyVisitedProducts;

        if (products.isEmpty &&
            recentlyVisitedProvider.recentlyVisitedState ==
                RecentlyVisitedState.loading) {
          return const SizedBox.shrink(); // Initial loading can have a shimmer here if needed
        }

        if (products.isEmpty) {
          return const SizedBox.shrink(); // No recently viewed products
        }

        // Full-bleed white band, matching the other product-detail sections.
        return Container(
          color: context.colors.surfaceDefault,
          padding: const EdgeInsets.symmetric(vertical: 16),
          width: double.infinity,
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CustomTextLabel(
                  jsonKey: recentlyViewedLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Size to content (like the home horizontal sections). A fixed
              // height forced the card's square image to stretch wider than its
              // fixed width, so cards bled past the left/right screen edges.
              RepaintBoundary(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(products.length, (index) {
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: HomeScreenProductListItem(
                          product: products[index],
                          position: index,
                          providerType: ProductListProviderType.recentlyVisited,
                          heroTagPrefix: 'recently_viewed',
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

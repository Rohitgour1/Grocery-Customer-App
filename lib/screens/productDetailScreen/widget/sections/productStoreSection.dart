import 'package:project/helper/utils/generalImports.dart';

/// Product detail — "Store Details" (Figma node 138:2825).
///
/// Seller logo, store name with its product count, and a button through to that
/// seller's listing. Hidden when the product carries no seller.
class ProductStoreSection extends StatelessWidget {
  final ProductData product;

  const ProductStoreSection({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final SellerItem? seller = product.seller;
    final String storeName =
        seller?.translations?.storeName ?? seller?.storeName ?? "";
    if (storeName.isEmpty || storeName == "null")
      return const SizedBox.shrink();

    return Container(
      color: context.colors.surfaceDefault,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const DetailsSectionHeading(jsonKey: storeDetailsLabel),
          Row(
            spacing: 12,
            children: [
              _buildLogo(context, seller),
              Expanded(child: _buildInfo(context, storeName)),
              _buildVisitButton(context, seller, storeName),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogo(BuildContext context, SellerItem? seller) {
    return Container(
      height: 42,
      width: 42,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
      // Foreground, so the cover-fit logo cannot paint over the stroke at the
      // antialiased corners — see [ProductImagesSection].
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      // `product_by_id` used to return a trimmed seller — `id` and
      // `translations` only — so this always fell back to the placeholder. The
      // endpoint now sends `logo_url`, which is what [SellerItem] reads. On a
      // seller with no logo the value comes back null and [storageUrl] takes
      // the placeholder branch without a network request.
      child: setNetworkImg(
        boxFit: BoxFit.cover,
        image: seller?.logoUrl ?? "",
        height: 42,
        width: 42,
      ),
    );
  }

  Widget _buildInfo(BuildContext context, String storeName) {
    // Comes from `seller_total_products` on the product_by_id response; the row
    // keeps its layout when the key is absent.
    final String? count = product.sellerProductCount;
    final bool hasCount = count != null && count.isNotEmpty && count != "null";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        CustomTextLabel(
          text: storeName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.titleMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        if (hasCount)
          CustomTextLabel(
            text: "$count ${getTranslatedValue(context, productsLabel)}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: context.colors.foregroundSecondary,
            ),
          ),
      ],
    );
  }

  Widget _buildVisitButton(
    BuildContext context,
    SellerItem? seller,
    String storeName,
  ) {
    return DetailsActionButton(
      jsonKey: visitStoreLabel,
      onTap: () => Navigator.pushNamed(
        context,
        productListScreen,
        arguments: ["seller", seller?.id.toString(), storeName],
      ),
    );
  }
}

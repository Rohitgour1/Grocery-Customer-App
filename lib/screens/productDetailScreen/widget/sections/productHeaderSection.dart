import 'package:project/helper/utils/generalImports.dart';

/// Product detail — name, short description, pricing and the variant selector
/// (Figma node 138:2715, "Product Description Container").
///
/// Price is the selected variant's, so it moves with the chips below it. The
/// bottom action bar repeats it: this row is what the user reads while choosing,
/// the bar is what stays on screen once the page is scrolled.
class ProductHeaderSection extends StatelessWidget {
  final ProductData product;

  const ProductHeaderSection({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.surfaceDefault,
      padding: const EdgeInsets.all(16),
      child: Consumer<SelectedVariantItemProvider>(
        builder: (context, selectedVariantItemProvider, _) {
          final int selectedIndex = selectedVariantItemProvider
              .getSelectedIndex();
          final ProductDetailVariants variant = product.variants[selectedIndex];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              _buildText(context),
              _buildPricing(context, variant),
              ProductVariantSelector(
                product: product,
                selectedIndex: selectedIndex,
                // The gallery is scoped to the selected variant, so picking one
                // has to swap the photos too.
                onSelected: (index) {
                  selectedVariantItemProvider.setSelectedIndex(index);
                  context.read<ProductDetailProvider>().setOtherImages(
                    index,
                    product,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildText(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (product.variants.first.fewQuantityLeft)
          CustomTextLabel(
            jsonKey: fewLeftLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLarge.copyWith(
              color: context.colors.statusErrorDefault,
            ),
          ),
        CustomTextLabel(
          text: product.translations.name ?? "",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.titleLarge.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        _buildDescription(context),
      ],
    );
  }

  /// Sub-heading under the product name. Uses the plain-text meta description —
  /// `translations.description` is admin-authored HTML and belongs to the
  /// Overview section, so rendering it here would duplicate it as raw markup.
  Widget _buildDescription(BuildContext context) {
    final String description = product.translations.metaDescription ?? "";
    if (description.isEmpty || description == "null") {
      return const SizedBox.shrink();
    }

    return CustomTextLabel(
      text: description,
      maxLines: 2,
      softWrap: true,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.labelLarge.copyWith(
        color: context.colors.foregroundSecondary,
      ),
    );
  }

  /// Selected variant's price, its struck-through original, and what that saves
  /// (Figma node 1421:5592). A zero discounted price means "not discounted"
  /// across this API, so both the original and the pill drop out.
  Widget _buildPricing(BuildContext context, ProductDetailVariants variant) {
    final double price = variant.price.toDouble;
    final double discounted = variant.discountedPrice.toDouble;
    final bool hasDiscount = discounted > 0 && discounted < price;
    final double savings = hasDiscount ? price - discounted : 0;

    return Row(
      spacing: 16,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Flexible(
                child: CustomTextLabel(
                  text: (hasDiscount ? variant.discountedPrice : variant.price)
                      .currency,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
              ),
              if (hasDiscount)
                Flexible(
                  child: CustomTextLabel(
                    text: variant.price.currency,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLarge.copyWith(
                      color: context.colors.foregroundSecondary,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: context.colors.foregroundSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasDiscount) _buildSavingsPill(context, savings),
      ],
    );
  }

  Widget _buildSavingsPill(BuildContext context, double savings) {
    return Container(
      padding: const EdgeInsetsDirectional.only(
        start: 8,
        end: 12,
        top: 4,
        bottom: 4,
      ),
      decoration: BoxDecoration(
        color: context.colors.statusSuccessBackground,
        borderRadius: BorderRadius.circular(100),
      ),
      child: CustomTextLabel(
        text:
            "${savings.toString().currency} ${getTranslatedValue(context, savedLabel)}",
        maxLines: 1,
        style: AppTypography.labelMedium.copyWith(
          color: context.colors.statusSuccessForeground,
        ),
      ),
    );
  }
}

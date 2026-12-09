import 'package:project/helper/utils/generalImports.dart';

/// One [AddonGroupBand] per group, framed for the detail page.
class ProductAddonsSection extends StatelessWidget {
  final ProductData product;

  const ProductAddonsSection({super.key, required this.product});

  bool get _isFoodModule =>
      Constant.session.getModuleId() == Constant.foodModuleId;

  @override
  Widget build(BuildContext context) {
    if (!_isFoodModule || !product.hasAddons) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: product.addonGroups
          .map((AddonGroup group) => AddonGroupBand(group: group))
          .toList(),
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

/// Home redesign - section style 3 ("Featured Products").
///
/// Pixel-perfect implementation of the Figma node 2047:2290:
/// a vertical list of horizontal [ProductCardMedium] cards separated by
/// thin dividers. The "View More" footer is rendered by [SectionWidget].
class SectionProductListStyle3 extends StatelessWidget {
  final List<ProductListItem> products;
  final String? heroTagPrefix;

  const SectionProductListStyle3({
    super.key,
    required this.products,
    this.heroTagPrefix,
  });

  static const Color _dividerColor = Color(0xffe8e8e8);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(products.length, (index) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProductCardMedium(
                product: products[index],
                position: index,
                heroTagPrefix: heroTagPrefix,
              ),
              if (index != products.length - 1) ...[
                getSizedBox(height: 8),
                Container(height: 1, color: _dividerColor),
                getSizedBox(height: 8),
              ],
            ],
          );
        }),
      ),
    );
  }
}

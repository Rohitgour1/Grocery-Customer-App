import 'package:project/helper/utils/generalImports.dart';

class SectionProductListStyle1 extends StatelessWidget {
  final List<ProductListItem> products;
  final String? heroTagPrefix;

  const SectionProductListStyle1({
    super.key,
    required this.products,
    this.heroTagPrefix,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsetsDirectional.only(start: 10, end: 10),
        child: Row(
          mainAxisAlignment: .start,
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: List.generate(products.length, (index) {
            ProductListItem product = products[index];
            return HomeScreenProductListItem(
              product: product,
              position: index,
              heroTagPrefix: heroTagPrefix,
            );
          }),
        ),
      ),
    );
  }
}

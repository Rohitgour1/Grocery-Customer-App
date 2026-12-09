import 'package:project/helper/utils/generalImports.dart';

/// Cart — the card holding every line item (Figma node 218:5917).
///
/// One headless card with 14pt between rows and a hairline between each pair,
/// replacing the per-item cards the cart used before the redesign.
class CartItemsCard extends StatelessWidget {
  final List<CartItem> items;

  const CartItemsCard({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final List<Widget> rows = [];
    for (int i = 0; i < items.length; i++) {
      if (i != 0) rows.add(CartSectionCard.divider(context));
      rows.add(CartItemRow(cart: items[i]));
    }

    return CartSectionCard(spacing: 14, children: rows);
  }
}

import 'package:project/helper/utils/generalImports.dart';

/// Offered instead of the customise sheet when this product is already in the
/// cart: repeat the last combination, or open the full sheet and build another.
void showRepeatCustomizationBottomSheet(
  BuildContext context,
  ProductListItem product,
  CartItem line,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _RepeatSheet(product: product, line: line),
  );
}

class _RepeatSheet extends StatefulWidget {
  final ProductListItem product;
  final CartItem line;

  const _RepeatSheet({required this.product, required this.line});

  @override
  State<_RepeatSheet> createState() => _RepeatSheetState();
}

class _RepeatSheetState extends State<_RepeatSheet> {
  bool _isWriting = false;

  ProductListItem get product => widget.product;
  CartItem get line => widget.line;

  Variants? get _variant => (product.variants ?? <Variants>[])
      .where((v) => v.id.toString() == line.productVariantId.toString())
      .firstOrNull;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BottomSheetTopBar(jsonKey: repeatPreviousCustomizationLabel),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  _productCard(context),
                  for (final AddonOption a in line.selectedAddons) ...[
                    getSizedBox(height: 12),
                    _pickedCard(context, a.name),
                  ],
                ],
              ),
            ),
            _footer(context),
          ],
        ),
      ),
    );
  }

  Widget _productCard(BuildContext context) {
    final bool discounted = line.discountedPrice.toString().toDouble != 0.0;
    final String payable = (discounted ? line.discountedPrice : line.price)
        .toString()
        .currency;

    return Container(
      height: 90,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.brandBackgroundSubtle,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 14,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              clipBehavior: Clip.antiAlias,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: context.colors.surfaceDefault,
                border: Border.all(color: context.colors.borderSubtle),
                borderRadius: BorderRadius.circular(12),
              ),
              child: setNetworkImg(
                boxFit: BoxFit.contain,
                image: line.imageUrl,
                height: double.infinity,
                width: double.infinity,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                CustomTextLabel(
                  text: line.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
                Row(
                  spacing: 8,
                  children: [
                    CustomTextLabel(
                      text: payable,
                      maxLines: 1,
                      style: AppTypography.titleSmall.copyWith(
                        color: context.colors.brandForegroundDefault,
                      ),
                    ),
                    if (discounted)
                      CustomTextLabel(
                        text: line.price.toString().currency,
                        maxLines: 1,
                        style: AppTypography.labelSmall.copyWith(
                          color: context.colors.foregroundSecondary,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: context.colors.foregroundSecondary,
                        ),
                      ),
                    Container(
                      height: 14,
                      width: 1,
                      color: context.colors.borderSubtle,
                    ),
                    Expanded(
                      child: CustomTextLabel(
                        text: attributeValuesLabel(
                          line.attributeValues,
                          fallbackMeasurement: line.measurement,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMedium.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickedCard(BuildContext context, String name) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 14,
        children: [
          Expanded(
            child: CustomTextLabel(
              text: name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyMedium.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
          ),
          _Tick(color: context.colors.brandForegroundDefault),
        ],
      ),
    );
  }

  Widget _footer(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: BorderDirectional(
          top: BorderSide(color: context.colors.borderSubtle),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 16,
          children: [
            Expanded(child: _chooseButton(context)),
            Expanded(child: _repeatButton(context)),
          ],
        ),
      ),
    );
  }

  Widget _chooseButton(BuildContext context) {
    return GestureDetector(
      key: const Key("repeat_ill_choose"),
      onTap: _isWriting
          ? null
          : () {
              Navigator.pop(context);
              showChooseVariantBottomSheet(context, product, skipRepeat: true);
            },
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(
            color: context.colors.component.buttonOutlineBorderDefault,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: CustomTextLabel(
          jsonKey: illChooseLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelLarge.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }

  Widget _repeatButton(BuildContext context) {
    final KigenComponentColors component = context.colors.component;
    return GestureDetector(
      key: const Key("repeat_confirm"),
      onTap: _isWriting ? null : () => _repeat(context),
      child: Opacity(
        opacity: _isWriting ? 0.5 : 1,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: component.buttonPrimaryBackgroundDefault,
            borderRadius: BorderRadius.circular(16),
          ),
          child: CustomTextLabel(
            jsonKey: repeatLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLarge.copyWith(
              color: component.buttonPrimaryForegroundDefault,
            ),
          ),
        ),
      ),
    );
  }

  /// One more of the same line, addressed by its row id so the add-ons stay put.
  Future<void> _repeat(BuildContext context) async {
    if (_isWriting) return;
    setState(() => _isWriting = true);
    try {
      final Variants? variant = _variant;
      await context.read<CartListProvider>().setQuantity(
        context: context,
        productId: line.productId.toString(),
        productVariantId: line.productVariantId.toString(),
        sellerId: line.sellerId.toString(),
        quantity: (int.tryParse(line.qty) ?? 1) + 1,
        isUnlimitedStock: line.isUnlimitedStock == "1",
        maximumAllowedQuantity: line.totalAllowedQuantity.toDouble,
        availableStock:
            variant?.stock.toString().toDouble ?? line.stock.toDouble,
        cartId: line.cartId,
      );
      if (context.mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isWriting = false);
    }
  }
}

class _Tick extends StatelessWidget {
  final Color color;

  const _Tick({required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(18),
      painter: _TickPainter(color),
    );
  }
}

class _TickPainter extends CustomPainter {
  final Color color;

  _TickPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Figma's own coordinates, scaled off its 18x18 box.
    final double k = size.width / 18;
    final Path path = Path()
      ..moveTo(3.96 * k, 9.36 * k)
      ..lineTo(7.32 * k, 12.6 * k)
      ..lineTo(14.04 * k, 6.12 * k);

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.44 * k
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) => oldDelegate.color != color;
}

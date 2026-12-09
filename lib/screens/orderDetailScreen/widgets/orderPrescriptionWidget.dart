import 'package:project/helper/utils/generalImports.dart';

class OrderPrescriptionWidget extends StatelessWidget {
  final Order order;

  const OrderPrescriptionWidget({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final List<OrderPrescriptionGroup> groups = order.prescriptionGroups;
    if (groups.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomTextLabel(
          jsonKey: prescriptionsLabel,
          style: AppTypography.titleMedium.copyWith(
            color: context.colors.foregroundPrimary,
          ),
        ),
        getSizedBox(height: 10),
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          width: context.width,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border.all(color: context.colors.borderSubtle),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            spacing: 12,
            children: [
              for (int i = 0; i < groups.length; i++)
                PrescriptionGroupCard(
                  number: i + 1,
                  productNames: groups[i].productNames,
                  images: [
                    for (int j = 0; j < groups[i].images.length; j++)
                      _thumbnail(context, groups[i].images, i, j),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _thumbnail(
    BuildContext context,
    List<String> urls,
    int groupIndex,
    int index,
  ) {
    const double size = PrescriptionGroupCard.thumbSize;

    return GestureDetector(
      key: Key("order_prescription_${groupIndex}_$index"),
      onTap: () => Navigator.pushNamed(
        context,
        fullScreenProductImageScreen,
        arguments: [index, urls],
      ),
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.colors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: context.colors.borderSubtle),
          borderRadius: BorderRadius.circular(8),
        ),
        child: setNetworkImg(
          boxFit: BoxFit.cover,
          image: urls[index],
          height: size,
          width: size,
        ),
      ),
    );
  }
}

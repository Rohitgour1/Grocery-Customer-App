import 'package:project/helper/utils/generalImports.dart';

/// Product detail — return / cancellation policy row (Figma node 138:2771).
///
/// Two halves split by a hairline divider, each an icon plus a one-line status.
/// The copy flips with the flag, so a non-returnable product reads
/// "Non Returnable" rather than hiding the half and unbalancing the row.
///
/// Replaces [ProductDetailImportantInformationWidget]: the veg indicator it also
/// carried now sits on the image as a badge.
class ProductPolicySection extends StatelessWidget {
  final ProductData product;

  const ProductPolicySection({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final String retStatus = product.returnStatus.toString();
    final String canStatus = product.cancelableStatus.toString();
    if (retStatus.isEmpty && canStatus.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool returnable = retStatus == "1";
    final bool cancelable = canStatus == "1";

    return Container(
      color: context.colors.surfaceDefault,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 14,
        children: [
          Expanded(
            child: _buildItem(
              context,
              icon: returnable
                  ? AppAssets.productReturnableIcon
                  : AppAssets.productNonReturnableIcon,
              jsonKey: returnable ? returnableLabel : nonReturnableLabel,
            ),
          ),
          Container(width: 1, height: 24, color: context.colors.borderSubtle),
          Expanded(
            child: _buildItem(
              context,
              icon: cancelable
                  ? AppAssets.productCancellableIcon
                  : AppAssets.productNonCancellableIcon,
              jsonKey: cancelable ? cancellableLabel : nonCancellableLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(
    BuildContext context, {
    required String icon,
    required String jsonKey,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 12,
      children: [
        defaultImg(image: icon, height: 24, width: 24),
        Flexible(
          child: CustomTextLabel(
            jsonKey: jsonKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyMedium.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

/// Cart prescription manager (pharmacy only): covered/total counter, one card
/// per group, and the "Upload Prescription" entry into the sheet.
class CartPrescriptionSection extends StatelessWidget {
  const CartPrescriptionSection({super.key});

  /// Adds images to a group that already exists, respecting the file caps.
  Future<void> _addToGroup(
    BuildContext context,
    PrescriptionProvider rx,
    int index,
    PrescriptionGroup group,
  ) async {
    final List<File> imgs = await PrescriptionImagePicker.pickForExistingGroup(
      context,
      group.images,
    );
    if (imgs.isEmpty) return;
    rx.addImagesToGroup(index, imgs);
  }

  @override
  Widget build(BuildContext context) {
    final bool isPharmacy =
        Constant.session.getModuleId() == Constant.pharmacyModuleId;
    if (!isPharmacy) return const SizedBox.shrink();

    // watch, not read: the X/Y count must follow cart changes, and this widget
    // is const, so parent rebuilds skip it.
    final List<CartItem> cart = context
        .watch<CartProvider>()
        .cartData
        .data
        .cart;

    final List<String> requiredIds = cart
        .where((c) => c.requirePrescription == "1")
        .map((c) => c.productVariantId.toString())
        .toList();

    // variantId -> product name, for the per-group product list.
    final Map<String, String> nameByVariant = {
      for (final c in cart)
        c.productVariantId.toString(): c.product?.translations?.name ?? c.name,
    };

    return Consumer<PrescriptionProvider>(
      builder: (context, rx, _) {
        final int covered = rx.coveredCount(requiredIds);
        final int total = requiredIds.length;
        final bool loggedIn = Constant.session.isUserLoggedIn();
        final bool anyUncovered = cart.any(
          (c) => !rx.isCovered(c.productVariantId.toString()),
        );

        return Column(
          children: [
            CartSectionCard(
              titleJsonKey: prescriptionRequiredTitleLabel,
              trailing: total > 0 && loggedIn
                  ? CustomTextLabel(
                      text: "$covered/$total",
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.brandBackgroundDefault,
                      ),
                    )
                  : null,
              children: [
                // Guest: no attach UI — prompt to log in instead.
                if (!loggedIn)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        loginAccountScreen,
                        arguments: "add_to_cart_register",
                      );
                    },
                    child: CustomTextLabel(
                      jsonKey: loginToUploadPrescriptionLabel,
                      style: AppTypography.labelMedium.copyWith(
                        color: context.colors.foregroundSecondary,
                      ),
                    ),
                  )
                else ...[
                  for (int i = 0; i < rx.groups.length; i++)
                    _group(context, rx, i, nameByVariant),
                  if (covered < total)
                    CustomTextLabel(
                      jsonKey: prescriptionHintLabel,
                      softWrap: true,
                      style: AppTypography.labelMedium.copyWith(
                        color: context.colors.foregroundSecondary,
                      ),
                    ),
                  if (anyUncovered) _uploadButton(context),
                ],
              ],
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  Widget _uploadButton(BuildContext context) {
    return DashedActionButton(
      labelKey: uploadPrescriptionLabel,
      icon: AppAssets.documentUploadIcon,
      onTap: () => showAddPrescriptionSheet(context),
    );
  }

  Widget _group(
    BuildContext context,
    PrescriptionProvider rx,
    int index,
    Map<String, String> nameByVariant,
  ) {
    final PrescriptionGroup group = rx.groups[index];

    return PrescriptionGroupCard(
      number: index + 1,
      productNames: group.variantIds
          .map((id) => nameByVariant[id] ?? id)
          .where((n) => n.trim().isNotEmpty)
          .toList(),
      trailing: GestureDetector(
        onTap: () => rx.removeGroup(index),
        child: defaultImg(
          image: AppAssets.trashIcon,
          height: 18,
          width: 18,
          iconColor: context.colors.statusErrorDefault,
        ),
      ),
      images: [
        for (int i = 0; i < group.images.length; i++)
          _thumbnail(context, rx, index, i, group.images[i]),
        if (group.images.length < PrescriptionImagePicker.maxImagesPerGroup)
          _addTile(context, rx, index, group),
      ],
    );
  }

  Widget _addTile(
    BuildContext context,
    PrescriptionProvider rx,
    int index,
    PrescriptionGroup group,
  ) {
    return GestureDetector(
      onTap: () => _addToGroup(context, rx, index, group),
      child: Container(
        height: PrescriptionGroupCard.thumbSize,
        width: PrescriptionGroupCard.thumbSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: defaultImg(
          image: AppAssets.addSmallIcon,
          height: 20,
          width: 20,
          iconColor: context.colors.foregroundPrimary,
        ),
      ),
    );
  }

  Widget _thumbnail(
    BuildContext context,
    PrescriptionProvider rx,
    int groupIndex,
    int imageIndex,
    File image,
  ) {
    const double size = PrescriptionGroupCard.thumbSize;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: [
          Image.file(image, height: size, width: size, fit: BoxFit.cover),
          PositionedDirectional(
            top: 4,
            end: 4,
            child: GestureDetector(
              onTap: () => rx.removeImageFromGroup(groupIndex, imageIndex),
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.surfaceDefault,
                  shape: BoxShape.circle,
                ),
                // Cut-out cross: the circle behind supplies its colour.
                child: defaultImg(
                  image: AppAssets.closeCircleIcon,
                  height: 16,
                  width: 16,
                  iconColor: context.colors.foregroundPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

/// Opens the "Add Prescription" sheet (Figma 382:5998 / 382:6135 / 382:6220).
///
/// Any selection left behind is cleared on close, so reopening always starts
/// from the default (per-product) mode.
Future<void> showAddPrescriptionSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.backgroundDefault,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _AddPrescriptionSheet(),
  );
  if (context.mounted) context.read<PrescriptionProvider>().clearSelection();
}

/// Cart products still without a prescription, with two ways to attach one:
///
/// * default — a per-row upload button, one prescription for that product;
/// * select mode ("Select & Upload?") — checkboxes, then one prescription
///   shared by everything ticked.
class _AddPrescriptionSheet extends StatefulWidget {
  const _AddPrescriptionSheet();

  @override
  State<_AddPrescriptionSheet> createState() => _AddPrescriptionSheetState();
}

class _AddPrescriptionSheetState extends State<_AddPrescriptionSheet> {
  /// False shows the per-row upload buttons, true the checkboxes.
  bool _selectMode = false;

  Future<void> _uploadForSingle(String variantId) async {
    final PrescriptionProvider rx = context.read<PrescriptionProvider>();
    final List<File> imgs = await PrescriptionImagePicker.pickForNewGroup(
      context,
    );
    if (imgs.isEmpty || !mounted) return;
    rx.createGroupForSingle(variantId, imgs);
    // Stays open for the next product until every required one is covered.
    if (rx.allCovered(_requiredVariantIds())) Navigator.pop(context);
  }

  Future<void> _uploadForSelection() async {
    final List<File> imgs = await PrescriptionImagePicker.pickForNewGroup(
      context,
    );
    if (imgs.isEmpty || !mounted) return;
    context.read<PrescriptionProvider>().createGroupFromSelection(imgs);
    Navigator.pop(context);
  }

  List<String> _requiredVariantIds() => context
      .read<CartProvider>()
      .cartData
      .data
      .cart
      .where((c) => c.requirePrescription == "1")
      .map((c) => c.productVariantId.toString())
      .toList();

  Widget _header(BuildContext context) {
    return const BottomSheetTopBar(jsonKey: addPrescriptionLabel);
  }

  Widget _productCard(
    BuildContext context,
    CartItem cart,
    PrescriptionProvider rx,
  ) {
    final String variantId = cart.productVariantId.toString();
    final bool required = cart.requirePrescription == "1";
    final bool selected = rx.isSelected(variantId);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border.all(color: context.colors.borderSubtle),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 14,
        children: [
          Container(
            height: 44,
            width: 44,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: context.colors.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            // Full-bleed, matching the cart row this sheet lists items from.
            child: setNetworkImg(
              boxFit: BoxFit.contain,
              image: cart.imageUrl,
              height: double.infinity,
              width: double.infinity,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                CustomTextLabel(
                  text: cart.product?.translations?.name ?? cart.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLarge.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    defaultImg(
                      image: AppAssets.prescriptionIcon,
                      height: 16,
                      width: 16,
                      iconColor: context.colors.foregroundPrimary,
                    ),
                    Flexible(
                      child: CustomTextLabel(
                        jsonKey: required ? requiredLabel : optionalLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(
                          color: required
                              ? context.colors.foregroundPrimary
                              : context.colors.foregroundSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_selectMode)
            CustomCheckbox(
              value: selected,
              onChanged: (_) => rx.toggleSelect(variantId),
              activeColor: context.colors.brandBackgroundDefault,
              checkColor:
                  context.colors.component.buttonPrimaryForegroundDefault,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              side: BorderSide(width: 1.5, color: context.colors.borderStrong),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          else
            GestureDetector(
              onTap: () => _uploadForSingle(variantId),
              behavior: HitTestBehavior.opaque,
              child: defaultImg(
                image: AppAssets.documentUploadIcon,
                height: 24,
                width: 24,
                iconColor: context.colors.foregroundPrimary,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<CartItem> cart = context
        .watch<CartProvider>()
        .cartData
        .data
        .cart;

    return SafeArea(
      top: false,
      child: Consumer<PrescriptionProvider>(
        builder: (context, rx, _) {
          final int selectedCount = rx.selectedVariantIds.length;
          final List<CartItem> pending = cart
              .where((c) => !rx.isCovered(c.productVariantId.toString()))
              .toList();

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _header(context),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: pending.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _productCard(context, pending[index], rx),
                ),
              ),
              // Sharing needs two or more products without a prescription.
              if (_selectMode || pending.length > 1)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: _selectMode
                      ? PrimaryButton(
                          text: selectedCount > 1
                              ? "${getTranslatedValue(context, uploadForLabel)} $selectedCount"
                              : getTranslatedValue(context, uploadLabel),
                          enabled: selectedCount > 1,
                          onTap: _uploadForSelection,
                        )
                      : PrimaryButton(
                          jsonKey: selectAndUploadLabel,
                          onTap: () => setState(() => _selectMode = true),
                        ),
                ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart' show BlocBuilder;
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/repositories/customFieldsRepository.dart';

/// One specification entry, resolved before layout so empty ones can be dropped.
///
/// The label is either a translation key (the fixed product attributes) or a
/// literal string (admin-defined custom fields, whose names arrive already
/// translated from the API) — exactly one of the two is set.
class _Spec {
  final String? jsonKey;
  final String? label;
  final String value;
  final VoidCallback? onTap;

  /// True when [value] names an uploaded file rather than text — a size chart,
  /// a certificate — and the row shows the picture instead of the path.
  final bool isImage;

  const _Spec({
    this.jsonKey,
    this.label,
    required this.value,
    this.onTap,
    this.isImage = false,
  }) : assert(
         jsonKey != null || label != null,
         'A spec needs either a jsonKey or a literal label',
       );
}

/// Product detail — "Product Specification" list (Figma node 1514:6771).
///
/// One entry per row across the full width, label above value, separated by
/// hairline rules. The revision dropped the two-column grid and the icon tile
/// that used to sit beside each pair — long values ("48mp Back, 13mp Front")
/// had half a phone width to fit in, and no glyph suited the admin's
/// open-ended custom fields anyway.
///
/// Entries the API left empty are dropped so no row shows a blank value, and
/// the whole section hides when nothing is left.
///
/// The fixed attributes (category, brand, origin …) are joined by the admin's
/// own custom fields, which is where the product-specific rows come from — a
/// phone's "RAM" or "Camera" is a custom field, not a column on the products
/// table. Those need [GetCustomFieldsCubit] to turn the ids in
/// `custom_field_values` into labels, which is why this section is stateful.
class ProductSpecificationSection extends StatefulWidget {
  final ProductData product;

  const ProductSpecificationSection({super.key, required this.product});

  @override
  State<ProductSpecificationSection> createState() =>
      _ProductSpecificationSectionState();
}

class _ProductSpecificationSectionState
    extends State<ProductSpecificationSection> {
  /// Owned rather than provided: this is the only widget on the screen that
  /// needs product definitions, and the repository behind it caches per app
  /// run, so a per-screen cubit costs no extra request.
  late final GetCustomFieldsCubit _customFieldsCubit = GetCustomFieldsCubit(
    CustomFieldsRepository(),
  );

  ProductData get product => widget.product;

  @override
  void initState() {
    super.initState();
    // Cached per app run, so this is a no-op after the first product opened.
    _customFieldsCubit.getCustomFields(
      module: ApiAndParams.customFieldModuleProduct,
    );
  }

  @override
  void dispose() {
    _customFieldsCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GetCustomFieldsCubit, GetCustomFieldsState>(
      bloc: _customFieldsCubit,
      // The definitions land after the first build, and the custom rows can
      // only be labelled once they have.
      builder: (context, state) => _buildSection(context, state.fields),
    );
  }

  Widget _buildSection(BuildContext context, List<CustomField> definitions) {
    final List<_Spec> specs = [
      ..._resolveSpecs(context),
      ..._resolveCustomSpecs(definitions),
    ];
    if (specs.isEmpty) return const SizedBox.shrink();

    return Container(
      color: context.colors.surfaceDefault,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const DetailsSectionHeading(jsonKey: productSpecificationsLabel),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: _withDividers(context, specs),
          ),
        ],
      ),
    );
  }

  /// Interleaves a rule between rows — between only, never trailing, so the
  /// section never ends on a line above its own padding.
  List<Widget> _withDividers(BuildContext context, List<_Spec> specs) {
    final List<Widget> children = [];
    for (int index = 0; index < specs.length; index++) {
      if (index > 0) {
        children.add(
          Divider(height: 0, thickness: 1, color: context.colors.borderSubtle),
        );
      }
      children.add(_buildRow(context, specs[index]));
    }
    return children;
  }

  Widget _buildRow(BuildContext context, _Spec spec) {
    return GestureDetector(
      onTap: spec.onTap,
      // Rows are label-height only, so without this the tappable ones react
      // only where the glyphs are rather than across the width.
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            CustomTextLabel(
              text: spec.label,
              jsonKey: spec.label == null ? spec.jsonKey : null,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelMedium.copyWith(
                color: context.colors.foregroundSecondary,
              ),
            ),
            if (spec.isImage)
              _buildImage(context, spec.value)
            else
              CustomTextLabel(
                text: spec.value,
                // Values still wrap. A full-width row fits the long ones the
                // old half-width tile could not, but an admin's custom field
                // has no length limit, so the cap stays.
                maxLines: 2,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// An uploaded file, shown at a readable size and boxed so a chart drawn on
  /// white does not bleed into the card behind it. Fitted rather than cropped —
  /// a size chart cut off at the edges is worse than a small one — and tapping
  /// opens the existing pinch-zoom viewer, which is the only way to read the
  /// numbers on a tall chart.
  Widget _buildImage(BuildContext context, String path) {
    final String url = storageUrl(path);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: GestureDetector(
        onTap: () => Navigator.pushNamed(
          context,
          fullScreenProductImageScreen,
          arguments: <dynamic>[
            0,
            <String>[url],
          ],
        ),
        child: Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.colors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: setNetworkImg(image: url, boxFit: BoxFit.contain),
        ),
      ),
    );
  }

  /// Build the tile list, skipping anything the API left blank. Category, brand
  /// and country double as links into the matching product listing.
  List<_Spec> _resolveSpecs(BuildContext context) {
    final List<_Spec> all = [
      _Spec(jsonKey: fssaiLicNoLabel, value: product.fssaiLicNo.toString()),
      _Spec(
        jsonKey: categoryLabel,
        value: product.category?.translations?.name ?? "",
        onTap: () => _openList(
          context,
          "category",
          product.category?.id.toString(),
          product.category?.translations?.name ?? "",
        ),
      ),
      _Spec(
        jsonKey: brandLabel,
        value: product.brand?.translations?.name ?? "",
        onTap: () => _openList(
          context,
          "brand",
          product.brand?.id.toString(),
          product.brand?.translations?.name ?? "",
        ),
      ),
      _Spec(
        jsonKey: countryOfOriginLabel,
        value: product.country?.translations?.name ?? "",
        onTap: () => _openList(
          context,
          "country",
          product.country?.id.toString(),
          product.country?.translations?.name ?? "",
        ),
      ),
      _Spec(
        jsonKey: manufacturerLabel,
        value: product.translations.manufacturer ?? "",
      ),
    ];

    return all
        .where((s) => s.value.isNotEmpty && s.value != "null")
        .toList(growable: false);
  }

  /// Tiles for the admin's own fields. `custom_field_values` is keyed by field
  /// id, so a value is only renderable once [definitions] supplies its name —
  /// before that (and for ids whose definition was deleted) it is skipped
  /// rather than shown under a numeric label.
  ///
  /// File-type fields render as the picture itself. Their stored value is a
  /// storage path (`products/custom_fields/…jpg`), which says nothing to a
  /// customer as text — a "Size Chart" is only useful when it can be looked at.
  ///
  /// An upload that is not a picture (a spec sheet PDF, say) is dropped: there
  /// is no viewer for it here, and its path as a text row is noise.
  List<_Spec> _resolveCustomSpecs(List<CustomField> definitions) {
    return product.customFieldValues
        .resolve(definitions)
        .where(
          (resolved) => !resolved.field.type.isFile || _isImage(resolved.value),
        )
        .map(
          (resolved) => _Spec(
            label: resolved.field.name,
            value: resolved.value,
            isImage: resolved.field.type.isFile,
          ),
        )
        .toList(growable: false);
  }

  /// Whether a stored file path points at something [setNetworkImg] can draw.
  /// The definition only says "file"; what was uploaded is known from the name.
  static bool _isImage(String path) {
    final String name = path.split("?").first.toLowerCase();
    return const <String>[
      ".jpg",
      ".jpeg",
      ".png",
      ".webp",
      ".gif",
      ".bmp",
    ].any(name.endsWith);
  }

  void _openList(BuildContext context, String type, String? id, String title) {
    Navigator.pushNamed(
      context,
      productListScreen,
      arguments: [type, id, title],
    );
  }
}

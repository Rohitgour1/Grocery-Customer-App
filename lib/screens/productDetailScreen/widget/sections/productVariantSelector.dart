import 'package:project/helper/utils/generalImports.dart';

/// Product detail — attribute-driven variant selection (Figma node 1421:5686).
///
/// One block per attribute the API returns on `attribute_values` ("Pack of",
/// "Colour", ...): that attribute's own name as the heading, then a scrollable
/// row of its distinct values. The selected variant is whatever combination the
/// chips currently spell out, so tapping one chip leaves the other attributes
/// where they are and moves to the variant that matches.
class ProductVariantSelector extends StatelessWidget {
  final ProductData product;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const ProductVariantSelector({
    super.key,
    required this.product,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final List<_AttributeGroup> groups = _buildGroups(product.variants);
    if (groups.isEmpty) return _buildLegacyGroup(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: groups.map((group) => _buildGroup(context, group)).toList(),
    );
  }

  Widget _buildGroup(BuildContext context, _AttributeGroup group) {
    // Which of this attribute's values the selected variant carries. Null when
    // the variant does not use the attribute at all, which leaves the whole row
    // unselected rather than highlighting an arbitrary chip.
    String? selectedValueId;
    for (final AttributeValue value
        in product.variants[selectedIndex].attributeValues ??
            const <AttributeValue>[]) {
      if (value.attributeId == group.id) {
        selectedValueId = value.id;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        DetailsSectionHeading(
          // The attribute name is admin-authored, so it arrives translated from
          // the API and has no local translation key.
          text: group.name ?? getTranslatedValue(context, chooseVariantLabel),
        ),
        _buildChipRow([
          for (final AttributeValue value in group.values)
            _buildOption(
              context,
              group: group,
              value: value,
              selected: value.id == selectedValueId,
            ),
        ]),
      ],
    );
  }

  /// One value, in whichever of the three shapes its attribute calls for.
  ///
  /// The shape comes from the *group*, not the value, so every option in a row
  /// is the same height even when one value is missing its image or colour —
  /// that value falls back to the placeholder inside a card rather than
  /// appearing as a stray pill between cards.
  Widget _buildOption(
    BuildContext context, {
    required _AttributeGroup group,
    required AttributeValue value,
    required bool selected,
  }) {
    void onTap() => onSelected(_resolveIndex(group.id, value.id));

    switch (group.display) {
      case AttributeDisplay.image:
        return VariantOptionCard.image(
          label: value.label,
          imageUrl: value.imageUrl ?? "",
          selected: selected,
          onTap: onTap,
        );
      case AttributeDisplay.color:
        return VariantOptionCard.color(
          label: value.label,
          // An unparseable or missing code leaves the disc on the card's own
          // subtle grey, which reads as "no colour set" instead of black.
          color:
              parseHexColor(value.colorCode) ?? context.colors.surfaceSubtle,
          borderColor: context.colors.borderSubtle,
          selected: selected,
          onTap: onTap,
        );
      case AttributeDisplay.text:
        return VariantSelectorChip(
          label: value.label,
          selected: selected,
          onTap: onTap,
        );
    }
  }

  /// Products created before attributes existed carry no `attribute_values`, so
  /// there is nothing to group by: one chip per variant labelled by its
  /// measurement, under a generic heading.
  Widget _buildLegacyGroup(BuildContext context) {
    final List<Widget> chips = [];
    for (int index = 0; index < product.variants.length; index++) {
      final String label = attributeValuesLabel(
        product.variants[index].attributeValues,
        fallbackMeasurement: product.variants[index].measurement,
      );
      if (label.isEmpty) continue;

      chips.add(
        VariantSelectorChip(
          label: label,
          selected: index == selectedIndex,
          onTap: () => onSelected(index),
        ),
      );
    }
    if (chips.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        const DetailsSectionHeading(jsonKey: chooseVariantLabel),
        _buildChipRow(chips),
      ],
    );
  }

  Widget _buildChipRow(List<Widget> chips) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(spacing: 12, children: chips),
    );
  }

  /// Index of the variant matching the current selection with [attributeId]
  /// swapped to [valueId].
  ///
  /// Admins do not always create every combination (a 1kg that exists in Red
  /// but not in Blue), so when the exact combination is missing this honours the
  /// tapped value and takes the first variant carrying it.
  int _resolveIndex(String attributeId, String valueId) {
    final Map<String, String> wanted = {
      for (final AttributeValue value
          in product.variants[selectedIndex].attributeValues ??
              const <AttributeValue>[])
        value.attributeId: value.id,
    };
    wanted[attributeId] = valueId;

    for (int index = 0; index < product.variants.length; index++) {
      final List<AttributeValue> values =
          product.variants[index].attributeValues ?? const [];
      if (values.length == wanted.length &&
          values.every((value) => wanted[value.attributeId] == value.id)) {
        return index;
      }
    }

    for (int index = 0; index < product.variants.length; index++) {
      final List<AttributeValue> values =
          product.variants[index].attributeValues ?? const [];
      if (values.any(
        (value) => value.attributeId == attributeId && value.id == valueId,
      )) {
        return index;
      }
    }
    return selectedIndex;
  }

  /// Collects the attributes used across every variant, in the order the API
  /// lists them, each with its distinct values sorted by sequence.
  static List<_AttributeGroup> _buildGroups(
    List<ProductDetailVariants> variants,
  ) {
    final Map<String, _AttributeGroup> groups = {};
    for (final ProductDetailVariants variant in variants) {
      for (final AttributeValue value
          in variant.attributeValues ?? const <AttributeValue>[]) {
        final _AttributeGroup group = groups.putIfAbsent(
          value.attributeId,
          () => _AttributeGroup(value.attributeId),
        );
        // The cart-shaped response omits the nested `attribute` object, so the
        // name can be missing on some values and present on others.
        group.name ??= value.attributeName;
        // First value with a usable signal sets the row's shape: values of one
        // attribute share its type, so a later value cannot disagree — but one
        // arriving with neither image nor colour must not downgrade the row.
        if (group.display == AttributeDisplay.text) {
          group.display = value.display;
        }
        if (!group.values.any((existing) => existing.id == value.id)) {
          group.values.add(value);
        }
      }
    }
    for (final _AttributeGroup group in groups.values) {
      group.values.sort((a, b) => a.sequence.compareTo(b.sequence));
    }
    return groups.values.toList();
  }
}

class _AttributeGroup {
  final String id;
  String? name;

  /// Shape shared by every value in the row. Text until a value says otherwise,
  /// which is also the right answer for an attribute with no image or colour.
  AttributeDisplay display = AttributeDisplay.text;
  final List<AttributeValue> values = [];

  _AttributeGroup(this.id);
}

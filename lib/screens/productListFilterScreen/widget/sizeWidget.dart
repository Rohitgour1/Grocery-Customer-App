import 'package:project/helper/utils/generalImports.dart';

getSizeWidget(List<Sizes> sizes, BuildContext context) {
  return ListView(
    padding: const EdgeInsets.all(16),
    children: List.generate(sizes.length, (index) {
      final Sizes size = sizes[index];
      final String sizeKey = "${size.size}-${size.unitId}";
      final bool selected = context
          .watch<ProductFilterProvider>()
          .selectedSizes
          .contains(sizeKey);
      return FilterSelectionChip(
        label: "${size.size} ${size.shortCode}",
        selected: selected,
        onTap: () {
          context.read<ProductFilterProvider>().addRemoveSizes(sizeKey);
        },
      );
    }),
  );
}

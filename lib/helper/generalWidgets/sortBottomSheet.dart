import 'package:project/helper/utils/generalImports.dart';

/// "Sort By" bottom sheet (Figma node 2897:12915).
///
/// Replaces the old inline sort sheet and is now separate from the Filter
/// screen. Each option is a full-width selection chip with a trailing radio;
/// tapping one stores the choice in [Constant.selectedSortIndex], closes the
/// sheet and calls [onApply] so the caller can reload the list.
void showSortBottomSheet(
  BuildContext context, {
  required VoidCallback onApply,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SortSheet(onApply: onApply),
  );
}

class _SortSheet extends StatelessWidget {
  final VoidCallback onApply;

  const _SortSheet({required this.onApply});

  // index into ApiAndParams.productListSortTypes -> label.
  static const List<MapEntry<int, String>> _options = [
    MapEntry(0, sortingDefaultLabel),
    MapEntry(3, sortingPriceHighToLowLabel),
    MapEntry(4, sortingPriceLowToHighLabel),
    MapEntry(1, sortingNewestFirstLabel),
    MapEntry(2, sortingOldestFirstLabel),
    MapEntry(5, sortingDiscountHighToLowLabel),
    MapEntry(6, sortingPopularityLabel),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BottomSheetTopBar(jsonKey: sortByLabel),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              itemCount: _options.length,
              itemBuilder: (context, index) {
                final option = _options[index];
                // The chip is the filter sheet's own (node 1283:7077 is the
                // same component), so the two sheets cannot drift apart. It
                // carries its own 12pt bottom margin — hence no separator.
                return FilterSelectionChip(
                  label: getTranslatedValue(context, option.value),
                  selected: Constant.selectedSortIndex == option.key,
                  padding: const EdgeInsets.all(16),
                  onTap: () {
                    Constant.selectedSortIndex = option.key;
                    Navigator.pop(context);
                    onApply();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

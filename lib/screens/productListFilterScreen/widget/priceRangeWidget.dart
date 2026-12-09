import 'dart:math' as math;

import 'package:project/helper/utils/generalImports.dart';

/// Price filter: preset range chips (radio) instead of a range slider.
/// The bounds [minPrice]/[maxPrice] come from the product-list API
/// (`total_min_price` / `total_max_price`); the range is split into clean
/// rounded buckets. Selecting a chip pushes that range into
/// [ProductFilterProvider] (and [Constant]) so "Apply Filters" picks it up.
Widget getPriceRangeWidget(
  double minPrice,
  double maxPrice,
  BuildContext context,
) {
  return FilterPriceRange(minPrice: minPrice, maxPrice: maxPrice);
}

class FilterPriceRange extends StatelessWidget {
  final double minPrice;
  final double maxPrice;

  const FilterPriceRange({
    super.key,
    required this.minPrice,
    required this.maxPrice,
  });

  /// Build clean, ascending price buckets between min and max.
  List<RangeValues> _buildBuckets() {
    final double lo = minPrice;
    final double hi = maxPrice;
    if (hi <= lo) return [];

    // Target ~4 buckets, snapped to the nearest "nice" step (1/2/5 x power of
    // ten) so the boundaries read like 100, 500, 1000 rather than 137, 274, ...
    //
    // 1,2,5,10 is standard structure
    // Worked example (min=3, max=480):
    //   raw       = (480 - 3) / 4        = 119.25
    //   magnitude = 10^floor(log10(raw)) = 100
    //   norm      = raw / magnitude      = 1.19  -> nearest of [1,2,5,10] = 1
    //   step      = niceFactor * magnitude = 100
    //   walk from lo=3: 3-103, 103-203, 203-303, 303-403, 403-480 (last capped)
    // The magnitude term scales with the range, so big prices (1 lakh, 1 crore)
    // still yield ~4-5 buckets with clean boundaries.
    final double raw = (hi - lo) / 4;
    final double magnitude = math
        .pow(10, (math.log(raw) / math.ln10).floor())
        .toDouble();
    final double norm = raw / magnitude;
    const List<double> niceNumbers = [1, 2, 5, 10];
    final double niceFactor = niceNumbers.reduce(
      (a, b) => (norm - a).abs() < (norm - b).abs() ? a : b,
    );
    final double step = niceFactor * magnitude;

    final List<RangeValues> buckets = [];
    double start = lo;
    int guard = 0;
    while (start < hi && guard < 12) {
      final double end = math.min(start + step, hi);
      if (end > start) buckets.add(RangeValues(start, end));
      start = end;
      guard++;
    }
    return buckets;
  }

  bool _isSelected(RangeValues current, RangeValues bucket) {
    return (current.start - bucket.start).abs() < 0.5 &&
        (current.end - bucket.end).abs() < 0.5;
  }

  @override
  Widget build(BuildContext context) {
    final List<RangeValues> buckets = _buildBuckets();
    final RangeValues current = context
        .watch<ProductFilterProvider>()
        .currentRangeValues;

    if (buckets.isEmpty) {
      return CustomTextLabel(
        text: maxPrice.toString().currency,
        style: AppTypography.titleSmall.copyWith(
          color: context.colors.foregroundPrimary,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: buckets.map((bucket) {
        final bool selected = _isSelected(current, bucket);
        return FilterSelectionChip(
          label:
              "${bucket.start.toStringAsFixed(0).currency} - ${bucket.end.toStringAsFixed(0).currency}",
          selected: selected,
          onTap: () {
            final provider = context.read<ProductFilterProvider>();
            // Tapping the selected range clears it back to the full bounds.
            provider.setPriceRange(
              selected ? RangeValues(minPrice, maxPrice) : bucket,
            );
          },
        );
      }).toList(),
    );
  }
}

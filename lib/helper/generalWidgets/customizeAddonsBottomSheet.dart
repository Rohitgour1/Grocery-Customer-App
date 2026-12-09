import 'package:project/helper/utils/generalImports.dart';

/// Returns the chosen `addon_options.id` list, or null if the shopper backed
/// out. The caller owns the cart write.
Future<List<String>?> showCustomizeAddonsSheet(
  BuildContext context, {
  required List<AddonGroup> groups,
  required String productName,
  required double basePrice,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CustomizeAddonsSheet(
      groups: groups,
      productName: productName,
      basePrice: basePrice,
    ),
  );
}

class _CustomizeAddonsSheet extends StatefulWidget {
  final List<AddonGroup> groups;
  final String productName;
  final double basePrice;

  const _CustomizeAddonsSheet({
    required this.groups,
    required this.productName,
    required this.basePrice,
  });

  @override
  State<_CustomizeAddonsSheet> createState() => _CustomizeAddonsSheetState();
}

class _CustomizeAddonsSheetState extends State<_CustomizeAddonsSheet> {
  /// group id → picked option ids. A `Set` because a group never counts the
  /// same option twice, whatever the tap sequence was.
  final Map<String, Set<String>> _picked = {};

  Set<String> _pickedIn(AddonGroup group) =>
      _picked.putIfAbsent(group.id, () => <String>{});

  List<String> get _selectedIds =>
      widget.groups.expand((AddonGroup g) => _pickedIn(g)).toList();

  double get _addonTotal {
    double total = 0;
    for (final AddonGroup group in widget.groups) {
      for (final AddonOption option in group.options) {
        if (_pickedIn(group).contains(option.id)) total += option.effectivePrice;
      }
    }
    return total;
  }

  void _toggle(AddonGroup group, AddonOption option) {
    final Set<String> picked = _pickedIn(group);
    final bool isPicked = picked.contains(option.id);

    setState(() {
      if (group.isSingleSelect) {
        // Replaces, and re-tapping the current pick clears it.
        picked.clear();
        if (!isPicked) picked.add(option.id);
        return;
      }

      if (isPicked) {
        picked.remove(option.id);
        return;
      }
      if (picked.length >= group.effectiveMax) {
        showMessage(
          context,
          getTranslatedValue(context, addonMaxReachedLabel),
          MessageType.warning,
        );
        return;
      }
      picked.add(option.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BottomSheetTopBar(jsonKey: customizeLabel),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                CustomTextLabel(
                  text: widget.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: context.colors.foregroundSecondary,
                  ),
                ),
                getSizedBox(height: 16),
                for (final AddonGroup group in widget.groups) ...[
                  _groupHeader(group),
                  getSizedBox(height: 8),
                  _groupOptions(group),
                  getSizedBox(height: 20),
                ],
              ],
            ),
          ),
          _footer(),
        ],
      ),
    );
  }

  Widget _groupHeader(AddonGroup group) {
    return Row(
      children: [
        Expanded(
          child: CustomTextLabel(
            text: group.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
        ),
        getSizedBox(width: 8),
        _ruleChip(group),
      ],
    );
  }

  Widget _ruleChip(AddonGroup group) {
    final String text = group.isSingleSelect
        ? getTranslatedValue(context, addonChooseOneLabel)
        : "${getTranslatedValue(context, addonChooseUpToLabel)} ${group.effectiveMax}";

    final Color color = context.colors.foregroundTertiary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: CustomTextLabel(
        text: text,
        style: AppTypography.bodySmall.copyWith(color: color),
      ),
    );
  }

  Widget _groupOptions(AddonGroup group) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border.all(color: context.colors.borderDefault),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (int i = 0; i < group.options.length; i++) ...[
            if (i > 0) Divider(height: 1, color: context.colors.borderSubtle),
            _optionRow(group, group.options[i]),
          ],
        ],
      ),
    );
  }

  Widget _optionRow(AddonGroup group, AddonOption option) {
    final bool picked = _pickedIn(group).contains(option.id);

    return InkWell(
      onTap: () => _toggle(group, option),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            CustomCheckbox(
              value: picked,
              onChanged: (_) => _toggle(group, option),
              activeColor: context.colors.brandBackgroundDefault,
              checkColor: context.colors.surfaceDefault,
              side: BorderSide(
                width: 1.7,
                color: context.colors.foregroundSecondary,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(6)),
              ),
            ),
            Expanded(
              child: CustomTextLabel(
                text: option.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
            ),
            getSizedBox(width: 8),
            CustomTextLabel(
              text: option.isFree
                  ? getTranslatedValue(context, addonFreeLabel)
                  : "+ ${option.effectivePrice.toString().currency}",
              style: AppTypography.bodyMedium.copyWith(
                color: option.isFree
                    ? context.colors.foregroundTertiary
                    : context.colors.foregroundPrimary,
              ),
            ),
            getSizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  /// Unit price being committed to: variant plus everything ticked.
  Widget _footer() {
    final double total = widget.basePrice + _addonTotal;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceDefault,
        border: Border(top: BorderSide(color: context.colors.borderSubtle)),
      ),
      child: Row(
        children: [
          Expanded(
            child: CustomTextLabel(
              text: total.toString().currency,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleMedium.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
          ),
          getSizedBox(width: 16),
          Expanded(
            flex: 2,
            child: PrimaryButton(
              jsonKey: addToCartLabel,
              onTap: () => Navigator.pop(context, _selectedIds),
            ),
          ),
        ],
      ),
    );
  }
}

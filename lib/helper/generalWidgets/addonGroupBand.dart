import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/helper/utils/generalImports.dart';

const int _clearAppearsAt = 5;

// Dark foregroundDisabled equals foregroundSecondary, so it can't mark a row off.
Color _disabledColor(BuildContext context) => context.isDarkMode
    ? context.colors.foregroundPlaceholder
    : context.colors.foregroundDisabled;

/// One add-on group: heading, subtitle and option cards. Shared by the detail
/// screen and the "Choose Variant" sheet; needs an [AddonSelectionCubit] above.
class AddonGroupBand extends StatelessWidget {
  final AddonGroup group;
  final EdgeInsetsGeometry padding;

  const AddonGroupBand({
    super.key,
    required this.group,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    if (group.options.isEmpty) return const SizedBox.shrink();

    return Container(
      color: context.colors.surfaceDefault,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [_heading(context), _cards(context)],
      ),
    );
  }

  Widget _heading(BuildContext context) {
    return BlocBuilder<AddonSelectionCubit, AddonSelectionState>(
      builder: (context, state) {
        final bool showsClear =
            !group.isSingleSelect &&
            state.pickedIn(group.id).length >= _clearAppearsAt;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: CustomTextLabel(
                    text: group.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMedium.copyWith(
                      color: context.colors.foregroundPrimary,
                    ),
                  ),
                ),
                if (showsClear)
                  GestureDetector(
                    onTap: () => context.read<AddonSelectionCubit>().clearGroup(
                      group.id,
                    ),
                    child: CustomTextLabel(
                      jsonKey: clearLabel,
                      style: AppTypography.labelLarge.copyWith(
                        color: context.colors.brandForegroundDefault,
                        decoration: TextDecoration.underline,
                        decorationColor: context.colors.brandForegroundDefault,
                      ),
                    ),
                  ),
              ],
            ),
            Opacity(
              opacity: 0.8,
              child: CustomTextLabel(
                text: group.subTitle.isNotEmpty
                    ? group.subTitle
                    : _ruleText(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(
                  color: context.colors.foregroundSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _ruleText(BuildContext context) {
    return group.isSingleSelect
        ? getTranslatedValue(context, addonChooseOneLabel)
        : "${getTranslatedValue(context, addonChooseUpToLabel)} ${group.effectiveMax}";
  }

  Widget _cards(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: group.options
          .map(
            (AddonOption option) => _AddonOptionCard(
              group: group,
              option: option,
              showsPrice: group.isPaid,
            ),
          )
          .toList(),
    );
  }
}

class _AddonOptionCard extends StatelessWidget {
  final AddonGroup group;
  final AddonOption option;
  final bool showsPrice;

  const _AddonOptionCard({
    required this.group,
    required this.option,
    required this.showsPrice,
  });

  /// A picked option stays live so it can be undone, and a single-select group
  /// swaps rather than refusing — so neither is ever disabled.
  bool _isDisabled(AddonSelectionState state, bool selected) {
    if (selected || group.isSingleSelect) return false;
    return state.pickedIn(group.id).length >= group.effectiveMax;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddonSelectionCubit, AddonSelectionState>(
      builder: (context, state) {
        final bool selected = state.isPicked(group.id, option.id);
        final bool disabled = _isDisabled(state, selected);
        return GestureDetector(
          onTap: disabled ? null : () => _toggle(context, group, option),
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.surfaceDefault,
              border: Border.all(
                color: selected
                    ? context.colors.brandBorderDefault
                    : context.colors.borderSubtle,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              spacing: 14,
              children: [
                Expanded(
                  child: CustomTextLabel(
                    text: option.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color: disabled
                          ? _disabledColor(context)
                          : context.colors.foregroundPrimary,
                    ),
                  ),
                ),
                if (showsPrice) _price(context, disabled),
                _control(context, selected, disabled),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _price(BuildContext context, bool disabled) {
    if (option.isFree) {
      return CustomTextLabel(
        jsonKey: addonFreeLabel,
        maxLines: 1,
        style: AppTypography.bodyLarge.copyWith(
          color: disabled
              ? _disabledColor(context)
              : context.colors.foregroundSecondary,
        ),
      );
    }
    final Color struck = disabled
        ? _disabledColor(context)
        : context.colors.foregroundSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        CustomTextLabel(
          text: option.effectivePrice.toString().currency,
          maxLines: 1,
          style: AppTypography.bodyLarge.copyWith(
            color: disabled
                ? _disabledColor(context)
                : context.colors.brandForegroundDefault,
          ),
        ),
        if (option.hasDiscount)
          CustomTextLabel(
            text: option.price.toString().currency,
            maxLines: 1,
            style: AppTypography.labelMedium.copyWith(
              color: struck,
              decoration: TextDecoration.lineThrough,
              decorationColor: struck,
            ),
          ),
      ],
    );
  }

  Widget _control(BuildContext context, bool selected, bool disabled) {
    return IgnorePointer(
      child: SizedBox(
        height: 18,
        width: 18,
        child: CustomCheckbox(
          value: selected,
          onChanged: (_) {},
          activeColor: context.colors.brandBackgroundDefault,
          checkColor: context.colors.surfaceDefault,
          side: BorderSide(
            width: 1.7,
            color: disabled
                ? _disabledColor(context)
                : context.colors.foregroundSecondary,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(6)),
          ),
        ),
      ),
    );
  }
}

void _toggle(BuildContext context, AddonGroup group, AddonOption option) {
  final bool accepted = context.read<AddonSelectionCubit>().toggle(
    group.id,
    option.id,
  );
  if (!accepted) {
    showMessage(
      context,
      getTranslatedValue(context, addonMaxReachedLabel),
      MessageType.warning,
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

/// Delivery / Pick Up, as a segmented control.
///
/// Figma `256:8285`. Replaces the pair of `_buildOption` cards the old checkout
/// screen drew — same choice, but the two options now share one track so the
/// selected one reads as a position rather than as a highlighted card.
///
/// The active pill is [KigenSemanticColors.backgroundInverse], which is near-black in
/// light and near-white in dark, so the label flips with it via
/// [KigenSemanticColors.foregroundInverse]. That inversion is the whole visual idea
/// here — do not swap either for a brand colour.
class FulfilmentTabs extends StatelessWidget {
  const FulfilmentTabs({
    super.key,
    required this.isDoorstepDelivery,
    required this.onChanged,
  });

  final bool isDoorstepDelivery;

  /// Called with true for doorstep delivery, false for self-pickup.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: context.colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        spacing: 12,
        children: <Widget>[
          Expanded(
            child: _Tab(
              icon: AppAssets.deliveryHomeIcon,
              labelKey: homeDeliveryLabel,
              isSelected: isDoorstepDelivery,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _Tab(
              icon: AppAssets.pickUpShopIcon,
              labelKey: storePickupLabel,
              isSelected: !isDoorstepDelivery,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.labelKey,
    required this.isSelected,
    required this.onTap,
  });

  final String icon;

  /// Translation key, resolved by [CustomTextLabel] — the app's standard way of
  /// putting a translated string on screen.
  final String labelKey;

  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;
    // Unselected sits directly on the track, so it takes no fill of its own.
    final Color foreground = isSelected
        ? colors.foregroundInverse
        : colors.foregroundPrimary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? colors.backgroundInverse : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: <Widget>[
            defaultImg(
              image: icon,
              height: 18,
              width: 18,
              iconColor: foreground,
              requiredRTL: false,
            ),
            Flexible(
              child: CustomTextLabel(
                jsonKey: labelKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

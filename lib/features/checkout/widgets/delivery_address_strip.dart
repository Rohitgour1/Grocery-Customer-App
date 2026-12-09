import 'package:project/helper/utils/generalImports.dart';

/// One-line summary of where the order is going, with an action on the end.
///
/// Figma `338:9478`. Replaces `addressWidget.dart` and the separate inline
/// self-pickup card: both fulfilment modes now render this same strip, which is
/// why the copy and the trailing action are parameters rather than decided in
/// here. Doorstep passes the address and an Edit action; self-pickup passes the
/// store and Direct Me.
class DeliveryAddressStrip extends StatelessWidget {
  const DeliveryAddressStrip({
    super.key,
    required this.titleKey,
    required this.subtitle,
    required this.actionLabelKey,
    required this.actionIcon,
    required this.onAction,
    this.leadingIcon = AppAssets.locationPinIcon,
  });

  /// Translation key for "Delivering to", or the self-pickup equivalent.
  final String titleKey;

  /// The address itself — real data rather than a key, so it is passed as text.
  /// Truncated to one line: this strip is a summary, and the full address is a
  /// tap away behind [onAction].
  final String subtitle;

  final String actionLabelKey;
  final String actionIcon;
  final VoidCallback onAction;
  final String leadingIcon;

  /// The soft lift under both the pin and the action button. Barely visible by
  /// design — it separates them from the page without reading as elevation.
  static const List<BoxShadow> _lift = <BoxShadow>[
    BoxShadow(color: Color(0x0A000000), offset: Offset(0, 12), blurRadius: 12),
  ];

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return Row(
      spacing: 12,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.brandBackgroundSubtle,
            borderRadius: BorderRadius.circular(8),
            boxShadow: _lift,
          ),
          child: defaultImg(
            image: leadingIcon,
            height: 18,
            width: 18,
            iconColor: colors.brandForegroundDefault,
            requiredRTL: false,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: <Widget>[
              CustomTextLabel(
                jsonKey: titleKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMedium.copyWith(
                  color: colors.foregroundPrimary,
                ),
              ),
              CustomTextLabel(
                text: subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: colors.foregroundSecondary,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onAction,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
              boxShadow: _lift,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: <Widget>[
                defaultImg(
                  image: actionIcon,
                  height: 18,
                  width: 18,
                  iconColor: colors.foregroundPrimary,
                  requiredRTL: false,
                ),
                CustomTextLabel(
                  jsonKey: actionLabelKey,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.foregroundPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

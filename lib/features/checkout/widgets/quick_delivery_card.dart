import 'package:project/helper/utils/generalImports.dart';

/// Quick Delivery's stand-in for the slot picker: one duration, no day strip.
///
/// The module carries a single express slot, so there is nothing to choose —
/// the card states the wait and what is in the shipment.
class QuickDeliveryCard extends StatelessWidget {
  final int durationMinutes;
  final int itemCount;

  const QuickDeliveryCard({
    super.key,
    required this.durationMinutes,
    required this.itemCount,
  });

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;
    final bool inHours = durationMinutes >= 60 && durationMinutes % 60 == 0;
    final String amount = (inHours ? durationMinutes ~/ 60 : durationMinutes)
        .toString();
    final String unit = getTranslatedValue(
      context,
      inHours ? hoursLabel : minutesLabel,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 12,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.statusSuccessBackground,
              borderRadius: BorderRadius.circular(8),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  offset: const Offset(0, 12),
                  blurRadius: 12,
                ),
              ],
            ),
            child: defaultImg(
              image: AppAssets.timerIcon,
              height: 24,
              width: 24,
              iconColor: colors.statusSuccessForeground,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: <Widget>[
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text:
                            "${getTranslatedValue(context, deliveredInLabel)} - ",
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.foregroundPrimary,
                        ),
                      ),
                      TextSpan(
                        text: "$amount $unit",
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.statusSuccessForeground,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Opacity(
                  opacity: 0.8,
                  child: CustomTextLabel(
                    text:
                        "${getTranslatedValue(context, shipmentOfLabel)} "
                        "$itemCount ${getTranslatedValue(context, itemsLabel)}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelLarge.copyWith(
                      color: colors.foregroundSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

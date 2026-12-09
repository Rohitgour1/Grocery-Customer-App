import 'package:project/helper/utils/generalImports.dart';

/// Delivery day and time slot.
///
/// Figma `1572:6821`. Replaces `timeSlotsWidget.dart`: the dates become a
/// horizontal strip of 48pt chips instead of a wrapped grid, and the slots
/// become radio rows.
///
/// Picking a slot can move the delivery charge — slots carry their own
/// free-delivery flag — so [onTimeSelected] is where the checkout cubit
/// reprices. That is also why [isRefreshing] exists: the figures below this
/// card go stale for the length of that call.
class PreferredDeliveryCard extends StatelessWidget {
  const PreferredDeliveryCard({
    super.key,
    required this.dates,
    required this.selectedDateIndex,
    required this.onDateSelected,
    required this.timeSlots,
    required this.selectedTimeIndex,
    required this.onTimeSelected,
    this.monthLabel,
    this.isRefreshing = false,
  });

  /// The selectable days, already formatted by the caller.
  final List<DeliveryDayChip> dates;
  final int selectedDateIndex;
  final ValueChanged<int> onDateSelected;

  /// The slots still open for the selected day.
  ///
  /// Each carries its own position in the unfiltered server list. Today's
  /// expired slots are dropped before they get here, and passing plain titles
  /// would make the row's position and the server's disagree by exactly the
  /// number dropped — which is the wrong delivery window on the order.
  final List<DeliverySlot> timeSlots;

  /// The chosen [DeliverySlot.index], not a position in [timeSlots].
  final int selectedTimeIndex;

  /// Receives the chosen [DeliverySlot.index].
  final ValueChanged<int> onTimeSelected;

  /// Shown at the end of the heading, e.g. "July".
  final String? monthLabel;

  /// Blocks slot taps while a reprice is in flight, so two overlapping calls
  /// cannot land out of order and leave the wrong charge on screen.
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: <Widget>[
          Row(
            spacing: 10,
            children: <Widget>[
              Expanded(
                child: CustomTextLabel(
                  jsonKey: preferredDeliveryDateTimeLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.foregroundPrimary,
                  ),
                ),
              ),
              if (monthLabel != null && dates.isNotEmpty)
                CustomTextLabel(
                  text: monthLabel,
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.foregroundPrimary,
                  ),
                ),
            ],
          ),
          // Quick Delivery configures no days ahead, so the strip has nothing
          // to offer and the card is the slot alone.
          if (dates.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 12,
                children: <Widget>[
                  for (int i = 0; i < dates.length; i++)
                    _DateChip(
                      day: dates[i],
                      isSelected: i == selectedDateIndex,
                      onTap: () => onDateSelected(i),
                    ),
                ],
              ),
            ),
          if (timeSlots.isNotEmpty)
            Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 14,
              children: <Widget>[
                for (int i = 0; i < timeSlots.length; i++) ...<Widget>[
                  if (i != 0) getDivider(height: 0, color: colors.borderSubtle),
                  _SlotRow(
                    title: timeSlots[i].title,
                    isSelected: timeSlots[i].index == selectedTimeIndex,
                    onTap: isRefreshing
                        ? null
                        : () => onTimeSelected(timeSlots[i].index),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

/// One day's chip content. Formatting lives with the caller because the date
/// strings are also what gets sent with the order.
class DeliveryDayChip {
  const DeliveryDayChip({required this.date, required this.weekday});

  /// Day of month, e.g. "28".
  final String date;

  /// Short weekday, e.g. "Thu".
  final String weekday;
}

/// One selectable delivery window, paired with where it sits in the server's
/// unfiltered slot list.
///
/// The pairing is the point: today's slots disappear as their last-order times
/// pass, so what the user sees is a moving subset of what the order must name.
class DeliverySlot {
  const DeliverySlot({required this.index, required this.title});

  /// Position in `TimeSlotsData.timeSlots` — what the order carries.
  final int index;

  /// The slot title as the admin worded it.
  final String title;
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.day,
    required this.isSelected,
    required this.onTap,
  });

  final DeliveryDayChip day;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 48,
        // 6 across, not 12. A 48pt chip padded 12 a side leaves 24 for the
        // weekday, and "Wed" needs about 26 — it broke onto a second line and
        // made that one chip taller than its neighbours.
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.brandBackgroundSubtle
              : colors.backgroundSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? colors.brandBorderDefault : colors.borderSubtle,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CustomTextLabel(
              text: day.date,
              textAlign: TextAlign.center,
              style: AppTypography.titleMedium.copyWith(
                color: colors.foregroundPrimary,
              ),
            ),
            CustomTextLabel(
              text: day.weekday,
              textAlign: TextAlign.center,
              // Never two lines. A locale whose abbreviation is longer than the
              // 36pt inside the chip truncates rather than growing the chip
              // taller than the ones beside it.
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              // The weekday is the only part that changes colour when selected;
              // the date stays primary in both states.
              style: AppTypography.labelMedium.copyWith(
                color: isSelected
                    ? colors.brandForegroundDefault
                    : colors.foregroundSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final bool isSelected;

  /// Null while a reprice is running, which disables the row.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final KigenColors colors = context.colors;

    return InkWell(
      onTap: onTap,
      child: Row(
        spacing: 12,
        children: <Widget>[
          Expanded(
            child: CustomTextLabel(
              text: title,
              style: AppTypography.labelLarge.copyWith(
                color: colors.foregroundPrimary,
              ),
            ),
          ),
          SizedBox.square(
            dimension: 18,
            child: CustomRadio<bool>(
              value: true,
              groupValue: isSelected,
              activeColor: colors.brandBackgroundDefault,
              inactiveColor: colors.foregroundSecondary,
              // The whole row is the tap target; the radio only reflects state.
              onChanged: onTap == null ? null : (_) => onTap!(),
            ),
          ),
        ],
      ),
    );
  }
}

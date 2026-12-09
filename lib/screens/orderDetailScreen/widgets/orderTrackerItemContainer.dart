import 'package:project/helper/utils/generalImports.dart';

class OrderTrackerItemContainer extends StatelessWidget {
  final List<List> listOfStatus;
  final int index;
  final bool isLast;

  const OrderTrackerItemContainer({
    super.key,
    required this.index,
    required this.isLast,
    required this.listOfStatus,
  });

  @override
  Widget build(BuildContext context) {
    // Keyed on the status code the API sends, not on the translated label the
    // row prints. Matching the label compared against hardcoded English, so
    // code 1 — whose label is "Awaiting Payment", never "Payment Pending" —
    // fell through to an empty string and drew a blank circle. The same
    // comparison also failed for every status in any non-English language.
    const Map<String, String> statusImages = {
      "1": AppAssets.statusAwaitingPaymentIcon,
      "2": AppAssets.statusReceivedIcon,
      "3": AppAssets.statusProcessIcon,
      "4": AppAssets.statusShippedIcon,
      "5": AppAssets.statusOutForDeliveryIcon,
      "6": AppAssets.statusDeliveredIcon,
      "7": AppAssets.statusCancelIcon,
      "8": AppAssets.statusReturnedIcon,
      // Self-pickup (9/10/11) has no art of its own yet. These are the nearest
      // steps of the delivery lifecycle — a stand-in beats another blank
      // circle, and it was blank before for the same reason code 1 was.
      "9": AppAssets.statusProcessIcon,
      "10": AppAssets.statusShippedIcon,
      "11": AppAssets.statusDeliveredIcon,
    };

    final String currentImage =
        statusImages[listOfStatus[index].first.toString()] ?? "";

    return Row(
      crossAxisAlignment: .start,
      children: [
        Column(
          mainAxisSize: .min,
          mainAxisAlignment: .spaceAround,
          children: [
            CircleAvatar(
              child: CircleAvatar(
                child: defaultImg(
                  image: currentImage,
                  height: 22,
                  width: 22,
                  iconColor: (listOfStatus.length > index)
                      ? Colors.white
                      : context.colors.foregroundTertiary,
                ),
                radius: 20,
                backgroundColor: (listOfStatus.length > index)
                    ? context.colors.brandBackgroundDefault
                    : Theme.of(context).scaffoldBackgroundColor,
              ),
              radius: 24,
              backgroundColor: (listOfStatus.length > index)
                  ? context.appPalette.brandDark
                  : const Color(0xffb8babb),
            ),
            if (!isLast)
              Container(
                height: 50,
                width: 10,
                color: (!isLast)
                    ? (listOfStatus.length > index + 1)
                          ? context.colors.brandBackgroundDefault
                          : const Color(0xffb8babb)
                    : context.colors.brandBackgroundDefault,
              ),
          ],
        ),
        getSizedBox(width: 20),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 10),
            child: CustomTextLabel(
              //Your order has been received on 13-06-2023 10:25 PM
              text: (listOfStatus.length > index)
                  ? "Your order has been ${Constant.getOrderActiveStatusLabelFromCode(listOfStatus[index].first.toString(), context)} on ${listOfStatus[index].last.toString() /* .formatDate() */}"
                  : Constant.getOrderActiveStatusLabelFromCode(
                      (index + listOfStatus.length + 1).toString(),
                      context,
                    ),
              softWrap: true,
              textAlign: TextAlign.start,
              style: TextStyle(color: context.colors.foregroundPrimary),
            ),
          ),
        ),
      ],
    );
  }
}

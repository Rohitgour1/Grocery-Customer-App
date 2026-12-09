import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/features/checkout/cubits/checkout_cubit.dart';
import 'package:project/features/checkout/cubits/checkout_state.dart';
import 'package:project/features/checkout/cubits/place_order_cubit.dart';
import 'package:project/features/checkout/cubits/place_order_state.dart';
import 'package:project/features/checkout/widgets/bill_details_card.dart';
import 'package:project/features/checkout/widgets/checkout_footer.dart';
import 'package:project/features/checkout/widgets/choose_payment_card.dart';
import 'package:project/features/checkout/widgets/delivery_address_strip.dart';
import 'package:project/features/checkout/widgets/fulfilment_tabs.dart';
import 'package:project/features/checkout/widgets/instructions_card.dart';
import 'package:project/features/checkout/widgets/preferred_delivery_card.dart';
import 'package:project/features/checkout/widgets/use_wallet_card.dart';
// Prefixed because `PaymentMethodsState` names both this cubit's sealed state
// and the old provider's enum, and `generalImports` still exports the provider.
// The prefix goes away with the provider in step 4.
import 'package:project/features/payment/cubits/payment_methods_cubit.dart'
    as payment;
import 'package:project/helper/utils/generalImports.dart';

/// Checkout. Figma `429:6532`.
///
/// Replaces `lib/screens/checkoutScreen/`, which held its state in a 1269-line
/// `ChangeNotifier` with four independent enums and dispatched nine payment
/// gateways from inside a button widget. Here the screen reads two cubits and
/// owns no business rules: it decides what to draw and what to say, and the
/// cubits decide what is true.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    this.selfPickupMode,
    this.doorstepDeliveryMode,
    this.total,
  });

  /// "1" when the shop offers collection.
  final String? selfPickupMode;

  /// "1" when the shop delivers.
  final String? doorstepDeliveryMode;

  /// The cart subtotal, carried from the cart so the footer has a figure to
  /// show before the charges call answers.
  final String? total;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const List<String> _weekdayKeys = <String>[
    weekDaysNamesMondayLabel,
    weekDaysNamesTuesdayLabel,
    weekDaysNamesWednesdayLabel,
    weekDaysNamesThursdayLabel,
    weekDaysNamesFridayLabel,
    weekDaysNamesSaturdayLabel,
    weekDaysNamesSundayLabel,
  ];

  static const List<String> _monthKeys = <String>[
    monthsNamesJanuaryLabel,
    monthsNamesFebruaryLabel,
    monthsNamesMarchLabel,
    monthsNamesAprilLabel,
    monthsNamesMayLabel,
    monthsNamesJuneLabel,
    monthsNamesJulyLabel,
    monthsNamesAugustLabel,
    monthsNamesSeptemberLabel,
    monthsNamesOctoberLabel,
    monthsNamesNovemberLabel,
    monthsNamesDecemberLabel,
  ];

  /// The shop delivers. Read once: it comes from the cart, not from checkout.
  bool get _doorstepAllowed => widget.doorstepDeliveryMode == "1";

  bool get _pickupAllowed => widget.selfPickupMode == "1";

  @override
  void initState() {
    super.initState();
    // After the first frame so the cubits are reachable and any message this
    // raises has a mounted tree to land in.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;

    final String? loadError = await context.read<CheckoutCubit>().loadCheckout(
      context: context,
      isDoorstepDelivery: _doorstepAllowed,
    );
    if (!mounted) return;

    if (loadError != null) {
      showMessage(
        context,
        getTranslatedValue(context, loadError),
        MessageType.warning,
      );
    }

    _selectFirstOpenSlot();

    await context.read<payment.PaymentMethodsCubit>().getPaymentMethods(
      context: context,
    );
    if (!mounted) return;

    // Stripe's SDK is configured from the same response that lists the
    // gateways, so it can only be initialised once that has landed.
    final PaymentMethodsData? methods = context
        .read<payment.PaymentMethodsCubit>()
        .state
        .data;
    if (methods != null) {
      StripeService.init(stripeId: methods.stripePublishableKey ?? "");
    }
  }

  // ---------------------------------------------------------------- time slots

  /// The delivery days as chips, starting at the shop's earliest delivery date.
  ///
  /// `estimateDeliveryDays` counts the current day as the first, so the offset
  /// is one less than it — a shop delivering "in 1 day" starts today.
  List<DeliveryDayChip> _dayChips(CheckoutData data) {
    final int allowedDays =
        int.tryParse(data.timeSlotsData?.timeSlotsAllowedDays ?? "0") ?? 0;
    final DateTime first = _firstDeliveryDate(data);

    return <DeliveryDayChip>[
      for (int i = 0; i < allowedDays; i++)
        () {
          final DateTime day = first.add(Duration(days: i));
          return DeliveryDayChip(
            date: day.day.toString(),
            weekday: getTranslatedValue(context, _weekdayKeys[day.weekday - 1]),
          );
        }(),
    ];
  }

  DateTime _firstDeliveryDate(CheckoutData data) {
    final int offset =
        (int.tryParse(
              data.timeSlotsData?.estimateDeliveryDays.toString() ?? "0",
            ) ??
            0) -
        1;
    return DateTime.now().add(Duration(days: offset));
  }

  /// The slots still open for the selected day.
  ///
  /// A slot closes at its `last_order_time`, but only on the day it belongs to:
  /// tomorrow's 9am slot is still open at 6pm today. Each survivor keeps its
  /// position in the server's list, because that position is what the order
  /// names.
  List<DeliverySlot> _openSlots(CheckoutData data) {
    final List<TimeSlots> slots =
        data.timeSlotsData?.timeSlots ?? <TimeSlots>[];
    final bool isToday =
        data.timeSlotsData?.estimateDeliveryDays.toString() == "1" &&
        data.selectedDateId == 0;
    final DateTime now = DateTime.now();

    return <DeliverySlot>[
      for (int i = 0; i < slots.length; i++)
        if (!isToday || !_hasClosed(now, slots[i].lastOrderTime))
          DeliverySlot(index: i, title: _slotTitle(slots[i])),
    ];
  }

  /// What to print on a slot row.
  ///
  /// A null title arrives as the four characters `null`, so every candidate is
  /// screened for it; `default_title` is what the order carries as
  /// `delivery_time`, which is why it outranks the raw title.
  String _slotTitle(TimeSlots slot) {
    // Express slots have no window to name, so the wait is the label.
    final int minutes = slot.durationMinutes ?? 0;
    if (slot.isExpress && minutes > 0) {
      final bool inHours = minutes >= 60 && minutes % 60 == 0;
      return "${getTranslatedValue(context, deliveryInLabel)} "
          "${inHours ? minutes ~/ 60 : minutes} "
          "${getTranslatedValue(context, inHours ? hoursLabel : minutesLabel)}";
    }

    for (final String? candidate in <String?>[
      slot.translations?.title,
      slot.defaultTitle,
      slot.title,
    ]) {
      if (candidate != null && candidate.isNotEmpty && candidate != "null") {
        return candidate;
      }
    }
    return "";
  }

  bool _hasClosed(DateTime now, String lastOrderTime) {
    final List<String> parts = lastOrderTime.split(":");
    if (parts.length < 3) return false;
    final DateTime closesAt = now.copyWith(
      hour: int.tryParse(parts[0]) ?? 0,
      minute: int.tryParse(parts[1]) ?? 0,
      second: int.tryParse(parts[2]) ?? 0,
    );
    return now.isAfter(closesAt);
  }

  /// Moves the selection onto the first open slot when the current one has
  /// closed — on load, and whenever the day changes.
  void _selectFirstOpenSlot() {
    final CheckoutCubit cubit = context.read<CheckoutCubit>();
    final CheckoutData? data = cubit.state.data;
    if (data == null) return;

    final List<DeliverySlot> open = _openSlots(data);
    if (open.isEmpty) return;
    if (open.any((DeliverySlot s) => s.index == data.selectedTime)) return;

    cubit.setSelectedTime(context: context, index: open.first.index);
  }

  // ------------------------------------------------------------------- actions

  /// Leaving is refused outright while a gateway leg is in flight — the order
  /// is already placed by then and the money may be moving.
  void _handleBack(bool isProcessing) {
    if (isProcessing) {
      showMessage(
        context,
        getTranslatedValue(context, noBackUntilPaymentDoneLabel),
        MessageType.warning,
      );
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _changeFulfilment(bool toDoorstep) async {
    if (toDoorstep && !_doorstepAllowed) {
      showMessage(
        context,
        getTranslatedValue(context, doorStepDeliveryNoteLabel),
        MessageType.warning,
      );
      return;
    }
    if (!toDoorstep && !_pickupAllowed) {
      showMessage(
        context,
        getTranslatedValue(context, storePickupNoteLabel),
        MessageType.warning,
      );
      return;
    }

    await context.read<CheckoutCubit>().setDeliveryMode(
      context: context,
      isDoorstepDelivery: toDoorstep,
    );
    if (!mounted) return;
    _selectFirstOpenSlot();
  }

  Future<void> _pickAddress() async {
    final Object? result = await Navigator.pushNamed(
      context,
      addressListScreen,
      // The held address rides along so a back-press returns it rather than
      // moving checkout to the first address in the list.
      arguments: <dynamic>[
        "checkout",
        context
            .read<CheckoutCubit>()
            .state
            .data
            ?.selectedAddress
            ?.id
            ?.toString(),
      ],
    );
    if (!mounted) return;

    // Backing out without choosing still reprices: the list screen can edit or
    // delete the address checkout is holding.
    final String? error = result is UserAddressData
        ? await context.read<CheckoutCubit>().setSelectedAddress(
            context: context,
            address: result,
          )
        : await context.read<CheckoutCubit>().refreshCharges(context: context);

    if (!mounted || error == null) return;
    showMessage(
      context,
      getTranslatedValue(context, error),
      MessageType.warning,
    );
  }

  /// Tops the wallet up, then reprices.
  ///
  /// The balance shown here came with the charges response, so returning from a
  /// recharge without refetching would leave the card claiming the old figure —
  /// and the wallet toggle deciding against it.
  ///
  /// [amount] is the shortfall the button offered to cover; it prefills the
  /// recharge field so the user does not have to re-derive a figure the app
  /// already worked out for them.
  Future<void> _addFund(double amount) async {
    await Navigator.pushNamed(
      context,
      walletRechargeScreen,
      // Whole units only. The shortfall is already rounded up to one, so the
      // default `toString` would only add a `.0` for the user to delete.
      arguments: amount.toStringAsFixed(0),
    );
    if (!mounted) return;
    await context.read<CheckoutCubit>().refreshCharges(context: context);
    if (!mounted) return;

    // Re-tick the wallet when the top-up actually covered the order.
    //
    // `refreshCharges` clears `usedWallet` on every reprice, and that is
    // correct in general — a wallet choice made against one total must not
    // survive into another. This path is the exception: the user just left the
    // screen for the express purpose of paying the order from the wallet, so
    // coming back to an unticked box means asking them to state the same intent
    // twice. Only auto-ticked when the new balance clears the order outright;
    // a partial top-up leaves the choice with the user, as before.
    final CheckoutData? data = context.read<CheckoutCubit>().state.data;
    if (data != null && data.walletBalance >= data.orderTotal) {
      context.read<CheckoutCubit>().setUseWallet(true);
    }
  }

  Future<void> _openDirections(CheckoutData data) async {
    final String? lat = data.sellerSelfPickup?.pickupLatitude;
    final String? lng = data.sellerSelfPickup?.pickupLongitude;
    if (lat == null || lng == null) return;

    final Uri url = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=$lat,$lng",
    );
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  /// Runs the order, once the reasons not to have been ruled out.
  ///
  /// The old button held this as a chain of eleven `else if`s on the gateway
  /// name; only the guards are left, because choosing a gateway's code path is
  /// now the payment service's job.
  Future<void> _placeOrder(CheckoutData data, String selectedMethod) async {
    // Pharmacy only: every product marked `require_prescription` must be
    // covered by a group carrying at least one image before the order can go.
    // The groups are built on the cart screen, so this is the last point the
    // rule can be enforced client-side.
    if (Constant.session.getModuleId() == Constant.pharmacyModuleId) {
      final List<String> needsPrescription = context
          .read<CartProvider>()
          .cartData
          .data
          .cart
          .where((CartItem item) => item.requirePrescription == "1")
          .map((CartItem item) => item.productVariantId.toString())
          .toList();

      if (!context.read<PrescriptionProvider>().allCovered(needsPrescription)) {
        showMessage(
          context,
          getTranslatedValue(context, attachPrescriptionForAllLabel),
          MessageType.warning,
        );
        return;
      }
    }

    if (data.isDoorstepDelivery && !data.hasAddress) {
      await _pickAddress();
      return;
    }
    if (data.isDoorstepDelivery && !data.isAddressDeliverable) {
      showMessage(
        context,
        getTranslatedValue(context, addressNotDeliverableSelectedLabel),
        MessageType.warning,
      );
      return;
    }
    if (data.isDoorstepDelivery &&
        data.isTimeSlotsEnabled &&
        _openSlots(data).isEmpty) {
      showMessage(
        context,
        getTranslatedValue(context, timeSlotsExpiredIssueLabel),
        MessageType.warning,
      );
      return;
    }
    // A wallet covering the whole order needs no gateway, which is the one case
    // where an empty selection is fine.
    if (!data.isFullWalletPayment && selectedMethod.isEmpty) {
      showMessage(
        context,
        getTranslatedValue(context, paymentMethodUnavailableLabel),
        MessageType.warning,
      );
      return;
    }

    await context.read<PlaceOrderCubit>().placeOrder(
      context: context,
      request: context.read<CheckoutCubit>().buildRequest(
        paymentMethod: selectedMethod,
        prescriptionGroups: context.read<PrescriptionProvider>().groups,
      ),
      paymentConfig: context.read<payment.PaymentMethodsCubit>().state.data,
    );
  }

  void _onPlaceOrderState(BuildContext context, PlaceOrderState state) {
    switch (state) {
      case PlaceOrderSuccess(:final String? message):
        if (message != null && message.isNotEmpty) {
          showMessage(context, message, MessageType.success);
        }
        _showOrderPlaced();

      // Stripe's own sheet already recorded the payment and routed the user.
      // Pushing the order-placed screen here would stack a second one on top.
      case PlaceOrderHandledByGateway():
        break;

      // The order was kept because the app cannot tell whether money moved.
      // Deleting it could strand a real payment, so the user stays here and the
      // server reconciles.
      case PlaceOrderUnresolved(:final String? message):
        showMessage(
          context,
          message?.isNotEmpty == true
              ? message!
              : getTranslatedValue(context, somethingWentWrongLabel),
          MessageType.warning,
        );
        context.read<PlaceOrderCubit>().reset();

      case PlaceOrderFailure(:final String message):
        showMessage(
          context,
          message.isNotEmpty
              ? message
              : getTranslatedValue(context, paymentCancelledByUserLabel),
          MessageType.warning,
        );
        context.read<PlaceOrderCubit>().reset();

      case PlaceOrderInitial():
      case PlaceOrderPlacing():
      case PlaceOrderAwaitingPayment():
        break;
    }
  }

  void _showOrderPlaced() {
    // The prescriptions belonged to this order; leaving them attached would
    // carry them into the next one.
    context.read<PrescriptionProvider>().clear();
    navigatorKey.currentState?.popUntil(
      (Route<dynamic> route) => route.isFirst,
    );
    navigatorKey.currentState?.pushNamed(orderPlaceScreen);
  }

  // --------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlaceOrderCubit, PlaceOrderState>(
      listener: _onPlaceOrderState,
      child: BlocBuilder<PlaceOrderCubit, PlaceOrderState>(
        builder: (BuildContext context, PlaceOrderState orderState) {
          final bool isProcessing = orderState.isProcessing;

          return PopScope(
            // Leaving mid-payment would strand an awaiting order with a live
            // gateway session behind it.
            canPop: !isProcessing,
            onPopInvokedWithResult: (bool didPop, _) {
              if (didPop) return;
              showMessage(
                context,
                getTranslatedValue(context, noBackUntilPaymentDoneLabel),
                MessageType.warning,
              );
            },
            child: Scaffold(
              backgroundColor: context.colors.backgroundSubtle,
              appBar: getAppBar(
                context: context,
                // The bar and the address block under it are one white header
                // in Figma `615:5877`; only the cards below sit on the shaded
                // body. 16 to the chip, 16 from chip to title.
                backgroundColor: context.colors.surfaceDefault,
                // Figma `615:5878` closes the bar with its own hairline, so the
                // title reads as its own band rather than running into the
                // address block below it — both are white.
                shape: Border(
                  bottom: BorderSide(color: context.colors.borderSubtle),
                ),
                leadingWidth: 80,
                leading: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16),
                  child: RoundBackButton(
                    onTap: () => _handleBack(isProcessing),
                  ),
                ),
                title: CustomTextLabel(
                  jsonKey: checkoutLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: context.colors.foregroundPrimary,
                  ),
                ),
                onTap: () => _handleBack(isProcessing),
              ),
              body: BlocBuilder<CheckoutCubit, CheckoutState>(
                builder: (BuildContext context, CheckoutState state) =>
                    switch (state) {
                      CheckoutInitial() ||
                      CheckoutProgress() => CheckoutShimmer(),
                      CheckoutFailure(:final String errorMessage) =>
                        _buildFailure(errorMessage),
                      CheckoutSuccess(:final CheckoutData data) => _buildLoaded(
                        data,
                        isProcessing,
                      ),
                    },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFailure(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: <Widget>[
            CustomTextLabel(
              text: message,
              textAlign: TextAlign.center,
              style: AppTypography.labelLarge.copyWith(
                color: context.colors.foregroundSecondary,
              ),
            ),
            PrimaryButton(jsonKey: tryAgainLabel, onTap: _load),
          ],
        ),
      ),
    );
  }

  Widget _buildLoaded(CheckoutData data, bool isProcessing) {
    return BlocBuilder<
      payment.PaymentMethodsCubit,
      payment.PaymentMethodsState
    >(
      builder: (BuildContext context, payment.PaymentMethodsState paymentState) {
        final String selectedMethod =
            paymentState is payment.PaymentMethodsSuccess
            ? paymentState.selectedMethod
            : "";
        final List<PaymentMethodOption> methods =
            PaymentMethodsWidget.optionsFrom(
              data: paymentState.data,
              isCodAllowed: data.isCodAllowed == "1",
              isSelfPickup: !data.isDoorstepDelivery,
            );

        return Column(
          children: <Widget>[
            _buildHeader(data, isProcessing),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: <Widget>[
                      if (data.isDoorstepDelivery && data.isTimeSlotsEnabled)
                        _buildPreferredDelivery(data),
                      // A wallet covering the order in full leaves nothing for
                      // a gateway to charge, so the list has nothing to offer.
                      if (!data.isFullWalletPayment && methods.isNotEmpty)
                        ChoosePaymentCard(
                          // Cash is pulled out of the list rather than filtered
                          // by label: the id is what the server matches, and it
                          // stays "COD" whether the row reads pay on delivery
                          // or pay on pickup.
                          gateways: methods
                              .where((PaymentMethodOption m) => m.id != "COD")
                              .toList(),
                          cashOption: methods
                              .where((PaymentMethodOption m) => m.id == "COD")
                              .firstOrNull,
                          selectedMethod: selectedMethod,
                          onSelected: context
                              .read<payment.PaymentMethodsCubit>()
                              .selectPaymentMethod,
                          enabled: !isProcessing,
                        ),
                      InstructionsCard(
                        note: data.orderNote,
                        enabled: !isProcessing,
                        onSave: context.read<CheckoutCubit>().setOrderNote,
                        onClear: () =>
                            context.read<CheckoutCubit>().setOrderNote(""),
                      ),
                      UseWalletCard(
                        balance: data.walletBalance,
                        orderTotal: data.orderTotal,
                        isUsed: data.usedWallet,
                        enabled: !isProcessing,
                        onChanged: context.read<CheckoutCubit>().setUseWallet,
                        onAddFund: _addFund,
                      ),
                      BillDetailsCard(data: data),
                    ],
                  ),
                ],
              ),
            ),
            _buildFooter(data, methods, selectedMethod, isProcessing),
          ],
        );
      },
    );
  }

  /// The white block under the app bar: fulfilment tabs and the address strip.
  ///
  /// Pinned rather than scrolled with the cards, and on `surfaceDefault` rather
  /// than the shaded body — Figma `615:5877` runs one white header from the
  /// status bar down to a hairline, and only the cards below it sit on grey.
  /// Keeping the strip in the list also left its `surfaceSubtle` Edit chip
  /// grey-on-grey, with nothing to distinguish the control from the background.
  Widget _buildHeader(CheckoutData data, bool isProcessing) {
    final KigenColors colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: <Widget>[
          // Dropped when only one mode is on sale, as in Figma `615:5609`: a
          // seller offering pickup only would otherwise get a Delivery tab
          // whose whole behaviour is to refuse. Both-off is left showing the
          // pair, because that is a misconfiguration and the refusal messages
          // are the only thing that explains it.
          if (_doorstepAllowed == _pickupAllowed)
            FulfilmentTabs(
              isDoorstepDelivery: data.isDoorstepDelivery,
              onChanged: isProcessing ? (_) {} : _changeFulfilment,
            ),
          _buildAddressStrip(data),
        ],
      ),
    );
  }

  Widget _buildAddressStrip(CheckoutData data) {
    if (!data.isDoorstepDelivery) {
      final SellerSelfPickup? store = data.sellerSelfPickup;
      return DeliveryAddressStrip(
        titleKey: pickupFromLabel,
        subtitle: store == null
            ? ""
            : "${store.sellerName?.toCapitalized() ?? ""}"
                  "${store.pickupStoreAddress != null ? ", ${store.pickupStoreAddress}" : ""}",
        actionLabelKey: directMeLabel,
        actionIcon: AppAssets.directionIcon,
        leadingIcon: AppAssets.pickUpShopIcon,
        onAction: () => _openDirections(data),
      );
    }

    final UserAddressData? address = data.selectedAddress;
    return DeliveryAddressStrip(
      titleKey: address == null ? addNewAddressLabel : deliveringToLabel,
      subtitle: address == null
          ? ""
          : <String?>[
              address.address,
              address.area,
              address.city,
              address.pincode,
            ].where((String? p) => p != null && p.isNotEmpty).join(", "),
      actionLabelKey: editLabel,
      actionIcon: AppAssets.edit2Icon,
      onAction: _pickAddress,
    );
  }

  /// Quick Delivery: the module carries one express slot and nothing to pick.
  TimeSlots? _quickSlot(CheckoutData data) {
    final List<TimeSlots> slots =
        data.timeSlotsData?.timeSlots ?? <TimeSlots>[];
    if (slots.length != 1) return null;
    final TimeSlots only = slots.first;
    return only.isExpress && (only.durationMinutes ?? 0) > 0 ? only : null;
  }

  /// Units in the shipment, not cart lines — two of one pizza is two items.
  int _cartItemCount() {
    int count = 0;
    for (final CartItem item in context.read<CartProvider>().cartItems) {
      count += int.tryParse(item.qty) ?? 0;
    }
    return count;
  }

  Widget _buildPreferredDelivery(CheckoutData data) {
    final TimeSlots? quick = _quickSlot(data);
    if (quick != null) {
      return QuickDeliveryCard(
        durationMinutes: quick.durationMinutes ?? 0,
        itemCount: _cartItemCount(),
      );
    }

    final List<DeliveryDayChip> chips = _dayChips(data);
    final DateTime first = _firstDeliveryDate(data);

    // The header names the month of the *selected* day, not of the first chip.
    // The strip runs `allowedDays` forward from the first deliverable date, so
    // it straddles a month end whenever that window crosses one — 31 Aug beside
    // 1 Sep — and the header sat on August no matter which chip was picked.
    // Clamped because `selectedDateId` outlives a slots refresh that returns a
    // shorter window.
    final DateTime selectedDay = first.add(
      Duration(
        days: chips.isEmpty
            ? 0
            : data.selectedDateId.clamp(0, chips.length - 1),
      ),
    );

    return PreferredDeliveryCard(
      dates: chips,
      selectedDateIndex: data.selectedDateId,
      monthLabel: getTranslatedValue(
        context,
        _monthKeys[selectedDay.month - 1],
      ),
      timeSlots: _openSlots(data),
      selectedTimeIndex: data.selectedTime,
      isRefreshing: data.isRefreshingCharges,
      onDateSelected: (int index) {
        context.read<CheckoutCubit>().setSelectedDate(
          index: index,
          date: CheckoutData.deliveryDateFor(data.timeSlotsData, index),
        );
        _selectFirstOpenSlot();
      },
      onTimeSelected: (int index) => context
          .read<CheckoutCubit>()
          .setSelectedTime(context: context, index: index),
    );
  }

  Widget _buildFooter(
    CheckoutData data,
    List<PaymentMethodOption> methods,
    String selectedMethod,
    bool isProcessing,
  ) {
    final PaymentMethodOption? selected = methods
        .where((PaymentMethodOption m) => m.id == selectedMethod)
        .firstOrNull;

    return CheckoutFooter(
      // Before the charges call answers there is no server total, so the cart's
      // subtotal stands in rather than a zero.
      amount: data.orderTotal == 0.0
          ? (double.tryParse(widget.total ?? "0") ?? 0.0)
          : data.payableAmount,
      // A full-wallet order names the wallet whatever gateway is still selected
      // underneath — the gateway list is hidden in that state and nothing will
      // be charged to it.
      caption: data.isFullWalletPayment || selected == null
          ? null
          : CheckoutFooter.payViaCaption(context, selected.labelKey),
      captionKey: data.isFullWalletPayment ? useWalletLabel : null,
      paymentIcon: data.isFullWalletPayment
          ? AppAssets.walletIcon
          : selected?.icon,
      // The wallet glyph and the fallback are line art; a gateway brings its
      // own answer, and the brand logos say no.
      tintPaymentIcon: data.isFullWalletPayment || selected == null
          ? true
          : selected.tintIcon,
      actionLabelKey: selected?.id == "COD" || data.isFullWalletPayment
          ? placeOrderLabel
          : payNowLabel,
      enabled: !data.isRefreshingCharges,
      isLoading: isProcessing,
      onAction: () => _placeOrder(data, selectedMethod),
    );
  }
}

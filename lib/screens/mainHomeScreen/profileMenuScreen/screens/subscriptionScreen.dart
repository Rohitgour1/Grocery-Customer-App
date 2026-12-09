import 'package:project/helper/utils/generalImports.dart';
import 'package:project/helper/utils/inapp_purchase_manager.dart';
import 'package:project/models/subscriptionPlans.dart';
import 'package:project/models/subscriptionDetail.dart';
import 'package:project/helper/utils/analyticsHelper.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({Key? key}) : super(key: key);

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  int selectedPlanIndex = 0; // Default to MAX Plus
  late final InAppPurchaseManager? _inAppPurchaseManager;

  bool get hasActiveSubscription {
    final status = Constant.session.hasActiveSubscription();
    return status == 'true' || status == '1';
  }

  @override
  void initState() {
    super.initState();

    // Log screen view for analytics
    AnalyticsHelper.logScreenView('subscription_screen');
    if (Platform.isIOS) {
      InAppPurchaseManager.getPending();
      _inAppPurchaseManager = InAppPurchaseManager();
      _inAppPurchaseManager!.listenIAP(context);
    } else {
      _inAppPurchaseManager = null;
    }

    _loadData();
  }

  @override
  void dispose() {
    _inAppPurchaseManager?.dispose();
    super.dispose();
  }

  void _loadData() {
    Future.delayed(Duration.zero).then((value) {
      context.read<PaymentMethodsProvider>().getPaymentMethods(
        context: context,
        from: "wallet_recharge",
      );
      context.read<SubscriptionPlansProvider>().getSubscriptionPlansProvider(
        context: context,
      );

      // Fetch active subscription if user has one
      if (hasActiveSubscription) {
        context
            .read<ActiveSubscriptionProvider>()
            .getActiveSubscriptionProvider(context: context);
      }
    });
  }

  Future<void> _onRefresh() async {
    await getUserDetail(context: context).then((value) {
      if (value[ApiAndParams.status].toString() == "1") {
        context.read<UserProfileProvider>().updateUserDataInSession(
          value,
          context,
        );

        // Refresh active subscription if user has one
        if (hasActiveSubscription) {
          context
              .read<ActiveSubscriptionProvider>()
              .getActiveSubscriptionProvider(context: context);
        } else {
          // If no active subscription, reload plans
          context
              .read<SubscriptionPlansProvider>()
              .getSubscriptionPlansProvider(context: context);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProfileProvider>(
      builder: (context, _, __) {
        return Scaffold(
          body: RefreshIndicator(
            onRefresh: _onRefresh,
            color: context.colors.brandBackgroundDefault,
            child: CustomScrollView(
              // Always overscrollable so pull-to-refresh works even when the
              // content is short.
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // SliverAppBar - Different based on subscription status
                hasActiveSubscription
                    ? _buildActiveSliverAppBar()
                    : _buildSliverAppBar(),

                // Scrollable Content - Different based on subscription status
                SliverToBoxAdapter(
                  child: hasActiveSubscription
                      ? _buildActiveSubscriptionContent(context)
                      : _buildSubscriptionPlansContent(),
                ),
              ],
            ),
          ),
          bottomNavigationBar: hasActiveSubscription ? null : _buildBottomBar(),
        );
      },
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: MediaQuery.of(context).size.height * 0.5,
      pinned: false,
      floating: false,
      backgroundColor: Colors.black,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(color: Colors.black),
          child: SafeArea(
            child: Column(
              children: [
                getSizedBox(height: 56), // Space for AppBar
                // eMarketMAX Header
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    bottom: MediaQuery.of(context).size.height * 0.02,
                  ),
                  child: Column(
                    children: [
                      defaultImg(
                        image: AppAssets.subscriptionIcon,
                        height: MediaQuery.of(context).size.width * 0.14,
                        width: MediaQuery.of(context).size.width * 0.14,
                      ),
                      getSizedBox(height: 12),
                      CustomTextLabel(
                        jsonKey: Constant.session.getSubscriptionName(),
                        style: AppTypography.titleLarge.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      getSizedBox(height: 8),
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: MediaQuery.of(context).size.width * 0.04,
                          end: MediaQuery.of(context).size.width * 0.04,
                        ),
                        child: CustomTextLabel(
                          text:
                              getTranslatedValue(
                                context,
                                egrocerMaxSubtitleLabel,
                              ).replaceAll(
                                "{subscriptionName}",
                                Constant.session.getSubscriptionName(),
                              ),
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: .80),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Dotted Divider
                Padding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: MediaQuery.of(context).size.width * 0.04,
                    vertical: MediaQuery.of(context).size.height * 0.03,
                  ),
                  child: DashedDivider(
                    color: Colors.white.withValues(alpha: .25),
                    height: 1,
                  ),
                ),
                // MAX Benefits Section
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: MediaQuery.of(context).size.width * 0.04,
                  ),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      CustomTextLabel(
                        jsonKey: maxBenefitsTitleLabel,
                        style: AppTypography.titleMedium.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      getSizedBox(height: 8),
                      _buildBenefitItemInAppBar(
                        icon: AppAssets.subscriptionFreeDeliveryIcon,
                        title: freeDeliveryTitleLabel,
                        description: freeDeliveryDescriptionLabel,
                      ),
                    ],
                  ),
                ),
                getSizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitItemInAppBar({
    required String icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.015),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            decoration: DesignConfig.boxDecoration(Colors.black, 9),
            padding: EdgeInsetsDirectional.all(
              MediaQuery.of(context).size.width * 0.03,
            ),
            child: defaultImg(
              image: icon,
              height: MediaQuery.of(context).size.width * 0.08,
              width: MediaQuery.of(context).size.width * 0.08,
            ),
          ),
          getSizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                CustomTextLabel(
                  jsonKey: title,
                  style: AppTypography.titleSmall.copyWith(color: Colors.black),
                ),
                getSizedBox(height: 4),
                CustomTextLabel(
                  jsonKey: description,
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.black.withValues(alpha: .70),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Content for subscription plans (when no active subscription)
  Widget _buildSubscriptionPlansContent() {
    return Column(
      children: [
        // Choose Your Plan Section
        _buildPlanSelection(),
        getSizedBox(height: 24),
        // FAQ Button
        _buildFaqButton(context),
      ],
    );
  }

  Widget _buildPlanSelection() {
    return Consumer<SubscriptionPlansProvider>(
      builder: (context, subscriptionPlansProvider, _) {
        if (subscriptionPlansProvider.subscriptionPlansState ==
            SubscriptionPlansState.loading) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (subscriptionPlansProvider.subscriptionPlansState ==
            SubscriptionPlansState.error) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CustomTextLabel(
                text: subscriptionPlansProvider.message,
                style: TextStyle(color: context.colors.statusErrorDefault),
              ),
            ),
          );
        }

        if (subscriptionPlansProvider.subscriptionPlansState ==
                SubscriptionPlansState.empty ||
            subscriptionPlansProvider.subscriptionPlansData?.plans == null ||
            subscriptionPlansProvider.subscriptionPlansData!.plans!.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CustomTextLabel(
                text: "No subscription plans available",
                style: TextStyle(color: context.colors.foregroundTertiary),
              ),
            ),
          );
        }

        final plans = subscriptionPlansProvider.subscriptionPlansData!.plans!;

        return Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              CustomTextLabel(
                jsonKey: chooseYourPlanTitleLabel,
                style: AppTypography.titleMedium.copyWith(
                  color: context.colors.foregroundPrimary,
                ),
              ),
              getSizedBox(height: 16),
              ...List.generate(plans.length, (index) {
                final plan = plans[index];
                return Column(
                  children: [
                    _buildPlanCard(index: index, planData: plan),
                    if (index < plans.length - 1) getSizedBox(height: 12),
                  ],
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlanCard({required int index, required Plans planData}) {
    bool isSelected = selectedPlanIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedPlanIndex = index;
        });

        // Log subscription plan view
        AnalyticsHelper.logSubscriptionView(
          planId: planData.id ?? '',
          planName: planData.translations?.name ?? '',
        );
      },
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: DesignConfig.boxDecoration(
          Theme.of(context).cardColor,
          8,
          isboarder: true,
          bordercolor: isSelected
              ? context.colors.brandBackgroundDefault
              : context.colors.borderDefault,
        ),
        child: Row(
          children: [
            // Plan Details
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextLabel(
                          text: planData.translations?.name ?? "",
                          style: AppTypography.titleMedium.copyWith(
                            color: context.colors.foregroundPrimary,
                          ),
                        ),
                      ),
                      getSizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.brandBackgroundDefault,
                          borderRadius: BorderRadius.circular(80),
                        ),
                        child: CustomTextLabel(
                          text:
                              "${planData.days ?? "0"} ${getTranslatedValue(context, daysLabel)}",
                          style: AppTypography.labelSmall.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      getSizedBox(width: 10),
                      // Radio Button
                      Container(
                        height: 20,
                        width: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? context.colors.brandBackgroundDefault
                                : context.colors.foregroundTertiary,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? Center(
                                child: Container(
                                  height: 10,
                                  width: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                        context.colors.brandBackgroundDefault,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ],
                    /* ], */
                  ),
                  Container(
                    margin: EdgeInsetsDirectional.only(top: 16, bottom: 16),
                    decoration: DesignConfig.boxDecoration(
                      Theme.of(context).scaffoldBackgroundColor,
                      12,
                    ),
                    padding: EdgeInsetsDirectional.all(12),
                    child: Row(
                      children: [
                        defaultImg(
                          image: AppAssets.subscriptionPlanIcon,
                          height: MediaQuery.of(context).size.width * 0.04,
                          width: MediaQuery.of(context).size.width * 0.04,
                          iconColor: context.colors.foregroundPrimary
                              .withValues(alpha: .76),
                        ),
                        getSizedBox(width: 6),
                        CustomTextLabel(
                          text:
                              "${getTranslatedValue(context, freeDeliveryConditionLabel)} ${(planData.freeDeliveryAbove ?? "0").toString().currency}",
                          style: AppTypography.bodyMedium.copyWith(
                            color: context.colors.foregroundPrimary.withValues(
                              alpha: .76,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: .end,
                    children: [
                      Expanded(
                        child: CustomTextLabel(
                          text:
                              "${getTranslatedValue(context, filterTypePriceLabel)} :",
                          style: AppTypography.bodyMedium.copyWith(
                            color: context.colors.foregroundPrimary.withValues(
                              alpha: .76,
                            ),
                          ),
                        ),
                      ),
                      getSizedBox(width: 8),
                      CustomTextLabel(
                        text:
                            ((planData.discountedPrice == null ||
                                        planData.discountedPrice == "0" ||
                                        planData.discountedPrice == "0.0" ||
                                        planData.discountedPrice == "0.00")
                                    ? (planData.price ?? "0")
                                    : planData.discountedPrice)
                                .toString()
                                .currency,
                        style: AppTypography.titleMedium.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                      getSizedBox(width: 8),
                      if ((planData.discountedPrice ?? "0")
                              .toString()
                              .toDouble >
                          0)
                        CustomTextLabel(
                          text: (planData.price ?? "0").toString().currency,
                          style: AppTypography.bodyMedium.copyWith(
                            color: context.colors.foregroundPrimary.withValues(
                              alpha: .76,
                            ),
                            decorationColor: context.colors.foregroundPrimary
                                .withValues(alpha: .76),
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqButton(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: DesignConfig.boxDecoration(Theme.of(context).cardColor, 0),
      child: GestureDetector(
        onTap: () {
          Navigator.pushNamed(context, subscriptionFaqScreen);
        },
        child: Container(
          padding: EdgeInsets.all(16),
          decoration: DesignConfig.boxDecoration(
            Theme.of(context).scaffoldBackgroundColor,
            12,
            isboarder: true,
            bordercolor: context.colors.borderDefault,
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsetsDirectional.all(16),
                decoration: DesignConfig.boxDecoration(
                  context.colors.brandBackgroundDefault.withValues(alpha: .10),
                  8,
                ),
                child: defaultImg(
                  image: AppAssets.subscriptionFaqsIcon,
                  height: 26,
                  width: 26,
                ),
              ),
              getSizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: .start,
                  crossAxisAlignment: .start,
                  children: [
                    CustomTextLabel(
                      jsonKey: faqTitleLabel,
                      style: AppTypography.titleMedium.copyWith(
                        color: context.colors.foregroundPrimary,
                      ),
                    ),
                    getSizedBox(height: 4),
                    CustomTextLabel(
                      jsonKey: faqSubtitleLabel,
                      style: AppTypography.bodySmall.copyWith(
                        color: context.colors.foregroundPrimary.withValues(
                          alpha: .76,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              getSizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: context.colors.foregroundTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Consumer<SubscriptionPlansProvider>(
      builder: (context, subscriptionPlansProvider, _) {
        if (subscriptionPlansProvider.subscriptionPlansState !=
                SubscriptionPlansState.loaded ||
            subscriptionPlansProvider.subscriptionPlansData?.plans == null ||
            subscriptionPlansProvider.subscriptionPlansData!.plans!.isEmpty) {
          return SizedBox.shrink();
        }

        final plans = subscriptionPlansProvider.subscriptionPlansData!.plans!;

        // Ensure selectedPlanIndex is valid
        if (selectedPlanIndex >= plans.length) {
          selectedPlanIndex = 0;
        }

        final selectedPlan = plans[selectedPlanIndex];

        return Container(
          padding: EdgeInsetsDirectional.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .05),
                blurRadius: 10,
                offset: Offset(0, -5),
              ),
            ],
          ),
          child: gradientBtnWidget(
            context,
            12,
            callback: () {
              if (Platform.isIOS) {
                _inAppPurchaseManager!.buy(
                  selectedPlan.iosProductId!,
                  selectedPlan.id!,
                );
              } else {
                _showPaymentBottomSheet(
                  selectedPlan.translations?.name ?? "",
                  ((selectedPlan.discountedPrice == "0" ||
                              selectedPlan.discountedPrice == "0.00")
                          ? selectedPlan.price
                          : selectedPlan.discountedPrice)
                      .toString(),
                  (selectedPlan.price ?? "0").toString(),
                  selectedPlan.id ?? "",
                  selectedPlan.translations?.name ?? "",
                  int.tryParse(selectedPlan.days ?? '0') ?? 0,
                  selectedPlan.discountedPrice.toString(),
                );
              }
            },
            title:
                "${getTranslatedValue(context, subscribeToLabel)} ${selectedPlan.translations?.name ?? ""}",
          ),
        );
      },
    );
  }

  void _showPaymentBottomSheet(
    String selectedPlan,
    String planPrice,
    String originalPrice,
    String planId,
    String planName,
    int planDays,
    String discountPrice,
  ) {
    final paymentProvider = context.read<PaymentMethodsProvider>();
    final subscriptionPaymentProvider = context
        .read<SubscriptionPaymentProvider>();

    // Initialize wallet and total amount
    final walletBalance = Constant.session.getData(
      SessionManager.keyWalletBalance,
    );
    final initialWalletBalance = double.tryParse(walletBalance) ?? 0.0;
    final originalAmount =
        double.tryParse(planPrice.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;

    // Reset provider variables for this payment session
    subscriptionPaymentProvider.updateWalletUsage(
      useWalletValue: false,
      walletBalance: initialWalletBalance,
      subscriptionAmount: originalAmount,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      shape: DesignConfig.setRoundedBorderSpecific(20, istop: true),
      backgroundColor: Theme.of(context).cardColor,
      builder: (BuildContext sheetContext) {
        return MultiProvider(
          providers: [
            ChangeNotifierProvider<PaymentMethodsProvider>.value(
              value: paymentProvider,
            ),
            ChangeNotifierProvider<SubscriptionPaymentProvider>.value(
              value: subscriptionPaymentProvider,
            ),
          ],
          child: Wrap(
            children: [
              StatefulBuilder(
                builder: (BuildContext context, StateSetter setModalState) {
                  return Container(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.75,
                    ),
                    child: Column(
                      mainAxisSize: .min,
                      children: [
                        // Payment Methods List
                        Flexible(
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                // Wallet Option
                                if (initialWalletBalance > 0)
                                  Builder(
                                    builder: (context) {
                                      final isWalletSelected = context
                                          .watch<SubscriptionPaymentProvider>()
                                          .useWallet;
                                      return Container(
                                        padding: EdgeInsets.all(16),
                                        margin: EdgeInsetsDirectional.only(
                                          start: 20,
                                          end: 20,
                                          top: 20,
                                          bottom: isWalletSelected
                                              ? MediaQuery.of(
                                                      context,
                                                    ).size.height /
                                                    60
                                              : 0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isWalletSelected
                                              ? Theme.of(context).cardColor
                                              : Theme.of(
                                                  context,
                                                ).scaffoldBackgroundColor,
                                          borderRadius: Constant.borderRadius7,
                                          border: Border.all(
                                            width: isWalletSelected ? 1 : 0.3,
                                            color: isWalletSelected
                                                ? context
                                                      .colors
                                                      .brandBackgroundDefault
                                                : context.colors.borderDefault,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: .start,
                                          children: [
                                            // Top Row (Icon + Title + Amount + Check)
                                            Row(
                                              crossAxisAlignment: .center,
                                              children: [
                                                defaultImg(
                                                  image: AppAssets.walletIcon,
                                                  iconColor: context
                                                      .colors
                                                      .brandBackgroundDefault,
                                                ),
                                                getSizedBox(width: 10),
                                                // Wallet Info
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: .start,
                                                    mainAxisAlignment: .end,
                                                    children: [
                                                      CustomTextLabel(
                                                        jsonKey:
                                                            walletBalanceLabel,
                                                        style: AppTypography
                                                            .titleMedium
                                                            .copyWith(
                                                              color: context
                                                                  .colors
                                                                  .foregroundPrimary,
                                                            ),
                                                      ),
                                                      Row(
                                                        children: [
                                                          CustomTextLabel(
                                                            text:
                                                                isWalletSelected
                                                                ? (initialWalletBalance)
                                                                      .toStringAsFixed(
                                                                        2,
                                                                      )
                                                                      .currency
                                                                : initialWalletBalance
                                                                      .toStringAsFixed(
                                                                        2,
                                                                      )
                                                                      .currency,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: AppTypography
                                                                .titleSmall
                                                                .copyWith(
                                                                  color: context
                                                                      .colors
                                                                      .brandBackgroundDefault,
                                                                ),
                                                          ),
                                                          SizedBox(width: 5),
                                                          CustomTextLabel(
                                                            jsonKey:
                                                                walletAvailableLabel,
                                                            style: AppTypography
                                                                .bodyMedium
                                                                .copyWith(
                                                                  color: context
                                                                      .colors
                                                                      .foregroundPrimary
                                                                      .withValues(
                                                                        alpha:
                                                                            .76,
                                                                      ),
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                // Using Amount + Checkbox
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.end,
                                                  children: [
                                                    // TOP SPACE (same as wallet title height)
                                                    const SizedBox(
                                                      height: 18,
                                                    ), // adjust if needed
                                                    // BOTTOM ROW (your actual content)
                                                    Row(
                                                      mainAxisSize: .min,
                                                      crossAxisAlignment: .end,
                                                      children: [
                                                        if (isWalletSelected) ...[
                                                          Icon(
                                                            Icons.check,
                                                            color: context
                                                                .colors
                                                                .brandBackgroundDefault,
                                                            size: 18,
                                                          ),
                                                          getSizedBox(width: 4),
                                                          CustomTextLabel(
                                                            text:
                                                                "${getTranslatedValue(context, walletUsingLabel)} ${originalAmount.toStringAsFixed(2).currency}",
                                                            style: AppTypography
                                                                .titleSmall
                                                                .copyWith(
                                                                  color: context
                                                                      .colors
                                                                      .brandBackgroundDefault,
                                                                ),
                                                          ),
                                                        ],
                                                        CustomCheckbox(
                                                          visualDensity:
                                                              VisualDensity(
                                                                horizontal: -4,
                                                                vertical: -4,
                                                              ),
                                                          value:
                                                              isWalletSelected,
                                                          materialTapTargetSize:
                                                              MaterialTapTargetSize
                                                                  .shrinkWrap,
                                                          activeColor: context
                                                              .colors
                                                              .brandBackgroundDefault,
                                                          onChanged: (value) {
                                                            if (value == true) {
                                                              if (initialWalletBalance <
                                                                  originalAmount) {
                                                                showMessage(
                                                                  context,
                                                                  getTranslatedValue(
                                                                    context,
                                                                    insufficientWalletBalanceLabel,
                                                                  ),
                                                                  MessageType
                                                                      .warning,
                                                                );
                                                                return;
                                                              }
                                                              context
                                                                  .read<
                                                                    SubscriptionPaymentProvider
                                                                  >()
                                                                  .updateWalletUsage(
                                                                    useWalletValue:
                                                                        true,
                                                                    walletBalance:
                                                                        initialWalletBalance,
                                                                    subscriptionAmount:
                                                                        originalAmount,
                                                                  );
                                                              context
                                                                  .read<
                                                                    PaymentMethodsProvider
                                                                  >()
                                                                  .setSelectedPaymentMethod(
                                                                    "Wallet",
                                                                  );
                                                            } else {
                                                              context
                                                                  .read<
                                                                    SubscriptionPaymentProvider
                                                                  >()
                                                                  .updateWalletUsage(
                                                                    useWalletValue:
                                                                        false,
                                                                    walletBalance:
                                                                        initialWalletBalance,
                                                                    subscriptionAmount:
                                                                        originalAmount,
                                                                  );
                                                              context
                                                                  .read<
                                                                    PaymentMethodsProvider
                                                                  >()
                                                                  .setSelectedPaymentMethod(
                                                                    "",
                                                                  );
                                                            }
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            // Remaining Balance (only when wallet is selected)
                                            if (isWalletSelected) ...[
                                              getSizedBox(height: 12),
                                              Divider(
                                                color: context
                                                    .colors
                                                    .foregroundTertiary
                                                    .withValues(alpha: .25),
                                                height: 1,
                                              ),
                                              getSizedBox(height: 10),
                                              CustomTextLabel(
                                                text:
                                                    "${getTranslatedValue(context, remainingWalletBalanceLabel)}: ${(initialWalletBalance - originalAmount).toStringAsFixed(2).currency}",
                                                style: AppTypography.bodyMedium
                                                    .copyWith(
                                                      color: context
                                                          .colors
                                                          .foregroundPrimary
                                                          .withValues(
                                                            alpha: .76,
                                                          ),
                                                    ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                // Payment methods - only show when wallet is NOT selected
                                !context
                                        .watch<SubscriptionPaymentProvider>()
                                        .useWallet
                                    ? PaymentMethodsWidget(
                                        methods:
                                            PaymentMethodsWidget.optionsFrom(
                                              data: context
                                                  .watch<
                                                    PaymentMethodsProvider
                                                  >()
                                                  .paymentMethodsData,
                                              // A subscription is paid for up
                                              // front; there is no delivery to
                                              // pay a courier for.
                                              isCodAllowed: false,
                                            ),
                                        selectedMethod: context
                                            .watch<PaymentMethodsProvider>()
                                            .selectedPaymentMethod,
                                        onSelected: (String method) => context
                                            .read<PaymentMethodsProvider>()
                                            .setSelectedPaymentMethod(method),
                                        enabled: !context
                                            .watch<
                                              SubscriptionPaymentProvider
                                            >()
                                            .isPaymentUnderProcessing,
                                        title: choosePaymentLabel,
                                      )
                                    : const SizedBox.shrink(),
                              ],
                            ),
                          ),
                        ),

                        // Bottom Bar
                        Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .05),
                                blurRadius: 10,
                                offset: Offset(0, -5),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: .start,
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: .start,
                                  crossAxisAlignment: .start,
                                  children: [
                                    CustomTextLabel(
                                      text:
                                          "$selectedPlan ${getTranslatedValue(context, planLabel)}",
                                      style: AppTypography.titleSmall.copyWith(
                                        color: context.colors.foregroundPrimary
                                            .withValues(alpha: .76),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        CustomTextLabel(
                                          text: (planPrice).toDouble
                                              .toStringAsFixed(2)
                                              .currency,
                                          style: AppTypography.titleMedium
                                              .copyWith(
                                                color: context
                                                    .colors
                                                    .foregroundPrimary,
                                              ),
                                        ),
                                        if ((discountPrice)
                                                .toString()
                                                .toDouble >
                                            0) ...[
                                          getSizedBox(width: 8),
                                          CustomTextLabel(
                                            text: (originalPrice).toDouble
                                                .toStringAsFixed(2)
                                                .currency,
                                            style: AppTypography.bodyMedium
                                                .copyWith(
                                                  color: context
                                                      .colors
                                                      .foregroundPrimary
                                                      .withValues(alpha: .76),
                                                  decoration: TextDecoration
                                                      .lineThrough,
                                                  decorationColor: context
                                                      .colors
                                                      .foregroundPrimary
                                                      .withValues(alpha: .76),
                                                  decorationThickness: 2,
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Builder(
                                  builder: (builderContext) {
                                    final subscriptionProvider = builderContext
                                        .watch<SubscriptionPaymentProvider>();
                                    // Always pass original plan amount to API
                                    final originalPlanAmount =
                                        double.tryParse(
                                          planPrice.replaceAll(
                                            RegExp(r'[^0-9.]'),
                                            '',
                                          ),
                                        ) ??
                                        0.0;

                                    // Log subscription purchase attempt
                                    AnalyticsHelper.logSubscriptionPurchase(
                                      planId: planId,
                                      planName: planName,
                                      price: originalPlanAmount,
                                      days: planDays,
                                    );

                                    return SubscriptionPaymentButtonWidget(
                                      context: builderContext,
                                      planId: planId,
                                      planAmount: originalPlanAmount.toString(),
                                      useWallet: subscriptionProvider.useWallet,
                                      walletUsedAmount:
                                          subscriptionProvider.walletUsedAmount,
                                      availableWalletAmount:
                                          subscriptionProvider
                                              .availableWalletAmount,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Active Subscription SliverAppBar
  Widget _buildActiveSliverAppBar() {
    return SliverAppBar(
      expandedHeight: MediaQuery.of(context).size.height * 0.32,
      pinned: false,
      floating: false,
      backgroundColor: context.colors.primitives.neutral900,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            color: context.colors.primitives.neutral900,
          ),
          child: Stack(
            fit: StackFit.loose,
            children: [
              // Background decoration image on right side
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                child: defaultImg(
                  image: AppAssets.subscriptionMaxIcon,
                  boxFit: BoxFit.fill,
                ),
              ),
              // Main content
              SafeArea(
                child: Container(
                  alignment: Alignment.center,
                  padding: EdgeInsetsDirectional.only(
                    bottom: MediaQuery.of(context).size.height * 0.02,
                  ),
                  child: Column(
                    mainAxisAlignment: .center,
                    children: [
                      getSizedBox(height: 56), // Space for AppBar
                      defaultImg(
                        image: AppAssets.subscriptionActiveIcon,
                        height: MediaQuery.of(context).size.width * 0.2,
                        width: MediaQuery.of(context).size.width * 0.2,
                      ),
                      getSizedBox(height: 16),
                      CustomTextLabel(
                        jsonKey: planActiveTitleLabel,
                        style: AppTypography.titleLarge.copyWith(
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      getSizedBox(height: 8),
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: MediaQuery.of(context).size.width * 0.05,
                          end: MediaQuery.of(context).size.width * 0.05,
                        ),
                        child: CustomTextLabel(
                          text:
                              getTranslatedValue(
                                context,
                                planActiveDescriptionLabel,
                              ).replaceAll(
                                "{subscriptionName}",
                                Constant.session.getSubscriptionName(),
                              ),
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: .80),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Active Subscription Content
  Widget _buildActiveSubscriptionContent(BuildContext context) {
    return Consumer<ActiveSubscriptionProvider>(
      builder: (context, activeSubscriptionProvider, _) {
        if (activeSubscriptionProvider.activeSubscriptionState ==
            ActiveSubscriptionState.loading) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (activeSubscriptionProvider.activeSubscriptionState ==
            ActiveSubscriptionState.error) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CustomTextLabel(
                text: activeSubscriptionProvider.message,
                style: TextStyle(color: context.colors.statusErrorDefault),
              ),
            ),
          );
        }

        if (activeSubscriptionProvider.activeSubscriptionState ==
                ActiveSubscriptionState.empty ||
            activeSubscriptionProvider.activeSubscriptionData == null) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CustomTextLabel(
                text: "No active subscription found",
                style: TextStyle(color: context.colors.foregroundTertiary),
              ),
            ),
          );
        }

        final subscriptionData =
            activeSubscriptionProvider.activeSubscriptionData!;

        return Column(
          children: [
            // Savings Card
            _buildSavingsCard(subscriptionData),
            // Current Plan Details
            _buildCurrentPlanSection(context, subscriptionData),
            // FAQ Button
            _buildFaqButton(context),
          ],
        );
      },
    );
  }

  Widget _buildSavingsCard(subscriptionDetail subscription) {
    return /* ((subscription.totalMoneySaved!="0"|| subscription.totalMoneySaved!="0.00") && subscription.deliveriesNumber!="0") */ ((double.tryParse(
                      subscription.totalMoneySaved ?? "0",
                    ) ??
                    0) >
                0 &&
            (int.tryParse(subscription.deliveriesNumber ?? "0") ?? 0) > 0)
        ? Container(
            margin: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
            padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.03),
            decoration: DesignConfig.boxDecoration(
              context.appPalette.saffron.withValues(alpha: .10),
              12,
              isboarder: true,
              bordercolor: context.appPalette.saffron,
            ),
            child: Row(
              children: [
                Container(
                  decoration: DesignConfig.boxDecoration(
                    context.appPalette.saffron,
                    5,
                  ),
                  padding: EdgeInsetsDirectional.all(
                    MediaQuery.of(context).size.width * 0.02,
                  ),
                  child: defaultImg(
                    image: AppAssets.subscriptionSaveAmountIcon,
                    height: MediaQuery.of(context).size.width * 0.055,
                    width: MediaQuery.of(context).size.width * 0.055,
                  ),
                ),
                getSizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      CustomTextLabel(
                        text:
                            "${getTranslatedValue(context, savingsSummaryLabel).replaceAll("{amount}", (subscription.totalMoneySaved ?? "0").toString().currency).replaceAll("{deliveries}", (subscription.deliveriesNumber ?? "0").toString())}",
                        style: AppTypography.titleMedium.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        : const SizedBox.shrink();
  }

  Widget _buildCurrentPlanSection(
    BuildContext context,
    subscriptionDetail subscription,
  ) {
    return Padding(
      padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          CustomTextLabel(
            jsonKey: currentPlanTitleLabel,
            style: AppTypography.titleMedium.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
          getSizedBox(height: 16),
          Container(
            padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
            decoration: DesignConfig.boxDecoration(
              Theme.of(context).cardColor,
              8,
              isboarder: true,
              bordercolor: Color(0xffD8E0E6),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: CustomTextLabel(
                        text: subscription.planName ?? "",
                        style: AppTypography.titleMedium.copyWith(
                          color: context.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: DesignConfig.boxDecoration(
                        context.colors.brandBackgroundDefault,
                        80,
                      ),
                      child: CustomTextLabel(
                        jsonKey: activeLabel,
                        style: AppTypography.labelLarge.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  margin: EdgeInsetsDirectional.only(top: 16),
                  padding: EdgeInsetsDirectional.only(
                    top: 8,
                    start: 8,
                    bottom: 8,
                    end: 8,
                  ),
                  decoration: DesignConfig.boxDecoration(
                    Theme.of(context).cardColor,
                    8,
                    isboarder: true,
                    bordercolor: context.colors.foregroundTertiary.withValues(
                      alpha: 0.25,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Expires On Card
                      Expanded(
                        child: Column(
                          crossAxisAlignment: .start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_month,
                                  size: 16,
                                  color: context.colors.foregroundPrimary
                                      .withValues(alpha: .65),
                                ),
                                SizedBox(width: 8),
                                Flexible(
                                  child: CustomTextLabel(
                                    jsonKey: expiresOnLabel,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: context.colors.foregroundPrimary
                                          .withValues(alpha: .65),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [
                                SizedBox(width: 16),
                                SizedBox(width: 8),
                                CustomTextLabel(
                                  text: (subscription.endDate ?? "")
                                      .toString() /* .formatDateForSubscription() */,
                                  style: AppTypography.labelLarge.copyWith(
                                    color: context.colors.foregroundPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      Container(
                        height: context.height / 20,
                        width: 1,
                        color: context.colors.foregroundTertiary.withValues(
                          alpha: 0.2,
                        ),
                      ),
                      SizedBox(width: 12),
                      // Days Remaining Card
                      Expanded(
                        child: Column(
                          crossAxisAlignment: .start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time_outlined,
                                  size: 16,
                                  color: context.colors.foregroundPrimary
                                      .withValues(alpha: .65),
                                ),
                                SizedBox(width: 8),
                                Flexible(
                                  child: CustomTextLabel(
                                    jsonKey: daysRemainingLabel,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: context.colors.foregroundPrimary
                                          .withValues(alpha: .65),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [
                                SizedBox(width: 16),
                                SizedBox(width: 8),
                                CustomTextLabel(
                                  text: subscription.daysRemaining != "0"
                                      ? subscription.daysRemaining
                                      : getTranslatedValue(
                                          context,
                                          expiresTodayLabel,
                                        ),
                                  style: AppTypography.labelLarge.copyWith(
                                    color: context.colors.foregroundPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: EdgeInsetsDirectional.only(
                    top: MediaQuery.of(context).size.height * 0.02,
                  ),
                  decoration: DesignConfig.boxDecoration(
                    Theme.of(context).scaffoldBackgroundColor,
                    12,
                  ),
                  padding: EdgeInsetsDirectional.all(
                    MediaQuery.of(context).size.width * 0.03,
                  ),
                  child: Row(
                    children: [
                      defaultImg(
                        image: AppAssets.subscriptionPlanIcon,
                        height: MediaQuery.of(context).size.width * 0.04,
                        width: MediaQuery.of(context).size.width * 0.04,
                        iconColor: context.colors.foregroundPrimary,
                      ),
                      getSizedBox(width: 6),
                      CustomTextLabel(
                        text:
                            "${getTranslatedValue(context, freeDeliveryConditionLabel)} ${(subscription.freeDeliveryAbove ?? "0").toString().currency}",
                        style: AppTypography.bodyMedium.copyWith(
                          color: context.colors.foregroundPrimary.withValues(
                            alpha: .76,
                          ),
                        ),
                      ),
                    ],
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

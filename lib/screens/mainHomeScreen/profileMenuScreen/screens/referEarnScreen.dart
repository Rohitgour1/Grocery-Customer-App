import 'dart:math' as math;
import 'package:project/helper/utils/generalImports.dart';

class ReferAndEarn extends StatefulWidget {
  const ReferAndEarn({Key? key}) : super(key: key);

  @override
  State<ReferAndEarn> createState() => _ReferAndEarnState();
}

class _ReferAndEarnState extends State<ReferAndEarn> {
  bool isCreatingLink = false;
  List workflowlist = [];

  @override
  void initState() {
    addList();
    super.initState();
  }

  addList() {
    Future.delayed(Duration.zero, () {
      workflowlist = [
        {
          "icon": AppAssets.referStep1Icon,
          "info": getTranslatedValue(context, inviteFriendsToSignupLabel),
        },
        {
          "icon": AppAssets.referStep2Icon,
          "info": getTranslatedValue(context, friendsDownloadAppLabel),
        },
        {
          "icon": AppAssets.referStep3Icon,
          "info": getTranslatedValue(context, friendsPlaceFirstOrderLabel),
        },
        {
          "icon": AppAssets.referStep4Icon,
          "info": getTranslatedValue(
            context,
            youWillGetRewardAfterDeliveredLabel,
          ),
        },
      ];
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(
        context: context,
        title: CustomTextLabel(
          jsonKey: referAndEarnLabel,
          softWrap: true,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
      ),
      body: Stack(
        children: [
          Container(
            alignment: Alignment.center,
            padding: EdgeInsets.all(30),
            height: context.height,
            width: context.width,
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .center,
              mainAxisAlignment: .center,
              children: [
                Center(child: topImage()),
                CustomTextLabel(
                  jsonKey: referAndEarnLabel,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSmall.copyWith(
                    color: context.colors.brandBackgroundDefault,
                  ),
                ),
                SizedBox(height: Constant.size10),
                CustomTextLabel(
                  jsonKey: referSharePrefixDescriptionLabel,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium!.merge(
                    TextStyle(color: context.colors.foregroundPrimary),
                  ),
                ),
                SizedBox(height: Constant.size25),
                CustomTextLabel(
                  jsonKey: yourReferralCodeLabel,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall!.merge(
                    TextStyle(color: context.colors.foregroundPrimary),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: Constant.session
                            .getData(SessionManager.keyReferralCode)
                            .toString(),
                      ),
                    );
                    showMessage(
                      context,
                      getTranslatedValue(context, referCodeCopiedLabel),
                      MessageType.success,
                    );
                  },
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      bottom: Constant.size20,
                      top: Constant.size10,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Dashes drawn around the box rather than painted
                        // inside it. `DashedRect` traced four straight lines,
                        // so its corners were square while the fill behind them
                        // was rounded to 5 — the outline visibly cut across its
                        // own corners. `DottedBorder` follows the radius.
                        DottedBorder(
                          options: RoundedRectDottedBorderOptions(
                            radius: const Radius.circular(5),
                            color: context.colors.brandBackgroundDefault,
                            // `DashedRect` stepped its pen by `gap` and flipped
                            // between drawing and skipping each step, so a gap
                            // of 10 meant 10 on, 10 off.
                            dashPattern: const <double>[10, 10],
                            padding: EdgeInsets.zero,
                          ),
                          child: Container(
                            width: context.width / 3,
                            height: context.height / 20,
                            decoration: DesignConfig.boxDecoration(
                              context.colors.brandBackgroundDefault.withValues(
                                alpha: 0.2,
                              ),
                              5,
                            ),
                          ),
                        ),
                        CustomTextLabel(
                          text: Constant.session
                              .getData(SessionManager.keyReferralCode)
                              .toString(),
                          softWrap: true,
                          style: TextStyle(
                            color: context.colors.brandBackgroundDefault,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: Constant.size10),
                btnWidget(),
              ],
            ),
          ),
          if (isCreatingLink == true)
            PositionedDirectional(
              top: 0,
              end: 0,
              start: 0,
              bottom: 0,
              child: Container(
                color: Colors.black.withValues(alpha: 0.2),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }

  Widget btnWidget() {
    return gradientBtnWidget(
      context,
      10,
      callback: () {
        if (!isCreatingLink) {
          setState(() => isCreatingLink = true);
          shareCode();
        }
      },
      otherWidgets: CustomTextLabel(
        jsonKey: shareLabel,
        softWrap: true,
        style: AppTypography.bodyLarge.copyWith(
          color: context.colors.foregroundPrimary,
        ),
      ),
    );
  }

  void shareCode() async {
    final String appLink = Platform.isAndroid
        ? Constant.playStoreUrl
        : Constant.appStoreUrl;
    final String message = getTranslatedValue(
      context,
      referAndEarnShareMessageLabel,
    )
        .replaceAll(
          "{referral_code}",
          Constant.session.getData(SessionManager.keyReferralCode),
        )
        .replaceAll("{app_link}", appLink);

    await SharePlus.instance.share(
      ShareParams(text: message, subject: "Refer and earn app"),
    );

    if (!mounted) return;
    setState(() => isCreatingLink = false);
  }

  Widget topImage() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: Constant.size8),
      child: defaultImg(image: AppAssets.referAndEarnIcon),
    );
  }

  Widget howWorksWidget() {
    return Card(
      elevation: 0,
      color: context.colors.brandBackgroundDefault.withValues(alpha: 0.2),
      surfaceTintColor: context.colors.brandBackgroundDefault.withValues(
        alpha: 0.2,
      ),
      shape: DesignConfig.setRoundedBorder(8),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 12.0,
            vertical: 4,
          ),
          title: CustomTextLabel(
            jsonKey: howItWorksLabel,
            softWrap: true,
            style: AppTypography.bodyLarge.copyWith(
              color: context.colors.foregroundPrimary,
            ),
          ),
          children: [
            ListView.separated(
              padding: EdgeInsets.symmetric(
                horizontal: Constant.size8,
                vertical: Constant.size10,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: workflowlist.length,
              separatorBuilder: (context, index) => Container(
                margin: EdgeInsetsDirectional.only(
                  top: 3,
                  bottom: 5,
                  start: index % 2 == 0 ? 5 : 17,
                ),
                alignment: Alignment.centerLeft,
                child: index % 2 == 0
                    ? defaultImg(image: AppAssets.rfArrowRightIcon)
                    : Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(math.pi),
                        child: defaultImg(image: AppAssets.rfArrowRightIcon),
                      ),
              ),
              itemBuilder: (context, index) => Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.black,
                    child: defaultImg(image: workflowlist[index]['icon']),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CustomTextLabel(
                      text: workflowlist[index]['info'],
                      softWrap: true,
                      style: Theme.of(context).textTheme.bodyLarge!.merge(
                        TextStyle(color: context.colors.foregroundPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

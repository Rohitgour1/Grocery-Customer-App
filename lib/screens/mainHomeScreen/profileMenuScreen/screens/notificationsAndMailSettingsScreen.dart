import 'package:project/helper/utils/generalImports.dart';

class NotificationsAndMailSettingsScreenScreen extends StatefulWidget {
  const NotificationsAndMailSettingsScreenScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsAndMailSettingsScreenScreen> createState() =>
      _NotificationsAndMailSettingsScreenScreenState();
}

class _NotificationsAndMailSettingsScreenScreenState
    extends State<NotificationsAndMailSettingsScreenScreen> {
  @override
  void initState() {
    Future.delayed(Duration.zero, () {
      context
          .read<NotificationsSettingsProvider>()
          .getAppNotificationSettingsApiProvider(params: {}, context: context);
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: getAppBar(
        context: context,
        title: CustomTextLabel(
          jsonKey: notificationsSettingsLabel,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: EdgeInsetsDirectional.only(
          top: Constant.size10,
          bottom: Constant.size10,
        ),
        children: [
          Consumer<NotificationsSettingsProvider>(
            builder: (context, notificationsSettingsProvider, _) {
              if (notificationsSettingsProvider.notificationsSettingsState ==
                  NotificationsSettingsState.loaded) {
                return Column(
                  children: List.generate(
                    notificationsSettingsProvider
                        .notificationSettingsDataList
                        .length,
                    (index) => index == 0
                        ? Container()
                        : _buildSettingItemContainer(index),
                  ),
                );
              } else if (notificationsSettingsProvider
                      .notificationsSettingsState ==
                  NotificationsSettingsState.loading) {
                return Column(
                  children: List.generate(
                    8,
                    (index) => _buildSettingItemShimmer(),
                  ),
                );
              } else {
                return const SizedBox.shrink();
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBottomBar() {
    return Consumer<NotificationsSettingsProvider>(
      builder: (context, notificationsSettingsProvider, _) {
        if (notificationsSettingsProvider.notificationsSettingsState !=
            NotificationsSettingsState.loaded) {
          return const SizedBox.shrink();
        }

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          padding: EdgeInsetsDirectional.only(
            start: Constant.size15,
            end: Constant.size15,
            top: Constant.size10,
            bottom: MediaQuery.of(context).padding.bottom > 0
                ? MediaQuery.of(context).padding.bottom
                : Constant.size10,
          ),
          child: gradientBtnWidget(
            context,
            Constant.size10,
            callback: () {
              context
                  .read<NotificationsSettingsProvider>()
                  .updateAppNotificationSettingsApiProvider(
                    context: context,
                  );
            },
            otherWidgets:
                notificationsSettingsProvider
                            .notificationsSettingsUpdateState ==
                        NotificationsSettingsUpdateState.loading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : CustomTextLabel(
                        jsonKey: updateLabel,
                        softWrap: true,
                        style: AppTypography.bodyLarge.copyWith(
                          color: Colors.white,
                        ),
                      ),
          ),
        );
      },
    );
  }

  _buildSettingItemContainer(int index) {
    return Consumer<NotificationsSettingsProvider>(
      builder: (context, notificationsSettingsProvider, _) {
        AppNotificationSettingsData notificationSettingsData =
            notificationsSettingsProvider.notificationSettingsDataList[index];
        List lblOrderStatusDisplayNames = [
          getTranslatedValue(context, orderStatusAwaitingPaymentLabel),
          getTranslatedValue(context, orderStatusReceivedLabel),
          getTranslatedValue(context, orderStatusProcessedLabel),
          getTranslatedValue(context, orderStatusShippedLabel),
          getTranslatedValue(context, orderStatusOutForDeliveryLabel),
          getTranslatedValue(context, orderStatusDeliveredLabel),
          getTranslatedValue(context, orderStatusCancelledLabel),
          getTranslatedValue(context, orderStatusReturnedLabel),
          getTranslatedValue(context, orderStatusPickupPendingLabel),
          getTranslatedValue(context, orderStatusPickupReadyLabel),
          getTranslatedValue(context, orderStatusPickupPickedLabel),
        ];
        return Card(
          color: Theme.of(context).cardColor,
          surfaceTintColor: Theme.of(context).cardColor,
          margin: EdgeInsetsDirectional.only(
            start: Constant.size10,
            end: Constant.size10,
            bottom: Constant.size10,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: Constant.size10,
              end: Constant.size10,
              top: Constant.size5,
              bottom: Constant.size5,
            ),
            child: Row(
              children: [
                Expanded(
                  child: CustomTextLabel(
                    text:
                        lblOrderStatusDisplayNames[(int.parse(
                              notificationSettingsData.orderStatusId ?? "1",
                            )) -
                            1],
                  ),
                ),
                Column(
                  children: [
                    CustomTextLabel(jsonKey: mailLabel),
                    Switch(
                      value:
                          notificationsSettingsProvider.mailSettings[index] ==
                          1,
                      onChanged: (value) {
                        notificationsSettingsProvider.changeMailSetting(
                          index: index,
                          status: value == true ? 1 : 0,
                        );
                      },
                      activeThumbColor: context.colors.brandBackgroundDefault,
                      inactiveTrackColor: context.colors.foregroundTertiary,
                    ),
                  ],
                ),
                Column(
                  children: [
                    CustomTextLabel(jsonKey: mobileLabel),
                    Switch(
                      value:
                          notificationsSettingsProvider.mobileSettings[index] ==
                          1,
                      onChanged: (value) {
                        notificationsSettingsProvider.changeMobileSetting(
                          index: index,
                          status: value == true ? 1 : 0,
                        );
                      },
                      activeThumbColor: context.colors.brandBackgroundDefault,
                      inactiveTrackColor: context.colors.foregroundTertiary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  _buildSettingItemShimmer() {
    return CustomShimmer(
      width: context.width,
      height: 80,
      borderRadius: 5,
      margin: EdgeInsetsDirectional.only(
        start: Constant.size10,
        end: Constant.size10,
        bottom: Constant.size10,
      ),
    );
  }
}

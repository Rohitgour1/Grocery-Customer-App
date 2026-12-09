import 'package:project/helper/utils/generalImports.dart';

class AppUpdateScreen extends StatelessWidget {
  final bool canIgnoreUpdate;

  const AppUpdateScreen({Key? key, required this.canIgnoreUpdate})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: Constant.size10,
          horizontal: Constant.size10,
        ),
        child: Center(
          child: Container(
            decoration: DesignConfig.boxDecoration(
              Theme.of(context).cardColor,
              10,
            ),
            child: Column(
              mainAxisSize: .max,
              crossAxisAlignment: .center,
              mainAxisAlignment: .center,
              children: [
                defaultImg(
                  image: AppAssets.appUpdateIcon,
                  width: context.width,
                ),
                getSizedBox(height: 30),
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: Constant.size15,
                    horizontal: Constant.size10,
                  ),
                  child: CustomTextLabel(
                    jsonKey: timeToUpdateLabel,
                    style: AppTypography.headlineMedium.copyWith(
                      color: context.colors.brandBackgroundDefault,
                    ),
                    softWrap: true,
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: Constant.size15,
                    horizontal: Constant.size10,
                  ),
                  child: CustomTextLabel(
                    jsonKey: appUpdateDescriptionLabel,
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: Constant.size15,
                    horizontal: Constant.size10,
                  ),
                  child: gradientBtnWidget(
                    context,
                    10,
                    title: getTranslatedValue(context, updateAppLabel),
                    callback: () {
                      if (Platform.isAndroid) {
                        launchUrl(
                          Uri.parse(Constant.playStoreUrl),
                          mode: LaunchMode.externalApplication,
                        );
                      } else if (Platform.isIOS) {
                        launchUrl(
                          Uri.parse(Constant.appStoreUrl),
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                  ),
                ),
                if (canIgnoreUpdate == false)
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: Constant.size15,
                        horizontal: Constant.size10,
                      ),
                      child: CustomTextLabel(
                        jsonKey: notNowLabel,
                        style: AppTypography.bodyLarge.copyWith(
                          color: context.colors.foregroundTertiary,
                        ),
                        softWrap: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

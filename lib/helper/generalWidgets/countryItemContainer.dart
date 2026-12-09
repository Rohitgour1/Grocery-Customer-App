import 'package:project/helper/utils/generalImports.dart';

class CountryItemContainer extends StatelessWidget {
  final CountryItem? country;
  final VoidCallback voidCallBack;

  const CountryItemContainer({
    Key? key,
    this.country,
    required this.voidCallBack,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Color cardBg = resolveIconCardBgColor(
      context,
      itemLightHex: country?.backgroundColorForLightTheme,
      itemDarkHex: country?.backgroundColorForDarkTheme,
      globalLightHex: Constant.countryBgColorLightTheme,
      globalDarkHex: Constant.countryBgColorDarkTheme,
      fallback: context.colors.brandBackgroundSubtle,
    );
    // Transparent API bg -> invisible fill, so outline the card to keep the
    // rounded shape (both themes). Real color / default tint keeps no border.
    final bool isTransparentBg = cardBg.a == 0;

    return Bouncing(
      onTap: voidCallBack,
      child: Container(
        decoration: DesignConfig.boxDecoration(
          cardBg,
          8,
          isboarder: isTransparentBg,
          bordercolor: context.colors.foregroundTertiary.withValues(
            alpha: 0.35,
          ),
          borderwidth: 1,
        ),
        child: Column(
          children: [
            Expanded(
              flex: 8,
              child: Padding(
                padding: EdgeInsetsDirectional.only(start: 5, end: 5, top: 5),
                child: SizedBox(
                  height: context.width,
                  width: context.height,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    clipBehavior: Clip.antiAliasWithSaveLayer,
                    child: setNetworkImg(
                      boxFit: BoxFit.cover,
                      image: country?.logo ?? "",
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Center(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: 4, end: 4),
                  child: CustomTextLabel(
                    text: country?.translations?.name ?? "",
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:project/helper/utils/generalImports.dart';

class BrandItemContainer extends StatelessWidget {
  final BrandItem? brand;
  final VoidCallback voidCallBack;

  const BrandItemContainer({Key? key, this.brand, required this.voidCallBack})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Color cardBg = resolveIconCardBgColor(
      context,
      itemLightHex: brand?.backgroundColorForLightTheme,
      itemDarkHex: brand?.backgroundColorForDarkTheme,
      globalLightHex: Constant.brandBgColorLightTheme,
      globalDarkHex: Constant.brandBgColorDarkTheme,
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
              flex: 5,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: 10,
                  end: 10,
                  top: 10,
                ),
                child: SizedBox(
                  height: context.width,
                  width: context.height,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    clipBehavior: Clip.antiAliasWithSaveLayer,
                    child: setNetworkImg(
                      boxFit: BoxFit.cover,
                      image: brand?.imageUrl ?? "",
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
                    text: brand?.translations?.name ?? "",
                    textAlign: TextAlign.center,
                    maxLines: 2,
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

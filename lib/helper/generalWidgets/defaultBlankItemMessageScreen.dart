import 'package:project/helper/utils/generalImports.dart';

class DefaultBlankItemMessageScreen extends StatelessWidget {
  final String image, title, description;
  final Function? callback;
  final String? buttonTitle;
  final double? height;
  final bool isTranslationKey;

  /// When true (default) the widget IS the scroll view: it fills the available
  /// viewport and always accepts an overscroll gesture, so a parent
  /// [RefreshIndicator] can pull-to-refresh even on an empty screen.
  ///
  /// Set false when this is placed inside another scroll view (ListView /
  /// SingleChildScrollView). Two same-axis scrollables would fight over the
  /// drag gesture and break pull-to-refresh, so in that case we render a plain
  /// centered box and let the parent own scrolling + refresh.
  final bool scrollable;

  const DefaultBlankItemMessageScreen({
    super.key,
    required this.image,
    required this.title,
    required this.description,
    this.callback,
    this.buttonTitle,
    this.height,
    this.isTranslationKey = true,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    final Widget content = Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .center,
        mainAxisAlignment: .center,
        children: _children(context),
      ),
    );

    // Nested inside another scroll view: just a sized, centered box. The parent
    // scroll view provides scrolling and pull-to-refresh.
    if (!scrollable) {
      return Container(
        alignment: Alignment.center,
        height: height ?? context.height * 0.65,
        width: context.width,
        child: content,
      );
    }

    // Standalone (e.g. the direct child of a RefreshIndicator): be the scroll
    // view ourselves. ConstrainedBox.minHeight makes the content fill the
    // viewport (so it centers) and AlwaysScrollableScrollPhysics keeps the
    // overscroll gesture available even though the content fits -> refresh works.
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: height ?? constraints.maxHeight,
            ),
            child: Center(
              child: SizedBox(width: context.width, child: content),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _children(BuildContext context) {
    return [
      Container(
        width: 200,
        height: 200,
        margin: const EdgeInsets.only(bottom: 50),
        decoration: ShapeDecoration(
          color: context.appPalette.defaultPageInnerCircle,
          shape: CircleBorder(
            side: BorderSide(
              width: 20,
              color: context.appPalette.defaultPageOuterCircle,
            ),
          ),
        ),
        child: Center(
          child: defaultImg(
            image: image,
            width: context.width * 0.25,
            height: context.width * 0.25,
          ),
        ),
      ),
      isTranslationKey
          ? CustomTextLabel(
              jsonKey: title,
              softWrap: true,
              textAlign: TextAlign.center,
              style: AppTypography.headlineSmall.copyWith(
                color: context.colors.brandBackgroundDefault,
              ),
            )
          : Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.headlineSmall.copyWith(
                color: context.colors.brandBackgroundDefault,
              ),
            ),
      SizedBox(height: Constant.size10),
      isTranslationKey
          ? CustomTextLabel(
              jsonKey: description,
              softWrap: true,
              textAlign: TextAlign.center,
              style: AppTypography.bodyLarge.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            )
          : Text(
              description,
              textAlign: TextAlign.center,
              style: AppTypography.bodyLarge.copyWith(
                color: context.colors.foregroundPrimary,
              ),
            ),
      if (callback != null && buttonTitle != null) const SizedBox(height: 20),
      if (callback != null && buttonTitle != null)
        GestureDetector(
          onTap: () {
            callback!();
          },
          child: Container(
            decoration: DesignConfig.boxDecoration(
              context.colors.brandBackgroundDefault,
              10,
            ),
            padding: const EdgeInsets.all(10),
            child: isTranslationKey
                ? CustomTextLabel(
                    jsonKey: buttonTitle,
                    softWrap: true,
                    style: TextStyle(color: Colors.white),
                  )
                : Text(buttonTitle!, style: TextStyle(color: Colors.white)),
          ),
        ),
    ];
  }
}

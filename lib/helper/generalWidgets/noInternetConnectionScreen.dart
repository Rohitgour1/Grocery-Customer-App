import 'package:project/helper/utils/generalImports.dart';

class NoInternetConnectionScreen extends StatelessWidget {
  final String message;
  final double? height;
  final Function? callback;

  /// See [DefaultBlankItemMessageScreen.scrollable]. Keep true (default) when
  /// this is the direct child of a RefreshIndicator; set false when nested in
  /// another scroll view.
  final bool scrollable;

  const NoInternetConnectionScreen({
    super.key,
    required this.message,
    this.height,
    required this.callback,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultBlankItemMessageScreen(
      scrollable: scrollable,
      height: scrollable ? height : (height ?? context.height),
      image: message == Constant.noInternetConnection
          ? AppAssets.noInternetIcon
          : AppAssets.somethingWentWrongIcon,
      title: message == Constant.noInternetConnection
          ? noInternetTitleLabel
          : somethingWentWrongTitleLabel,
      description: message == Constant.noInternetConnection
          ? noInternetDescriptionLabel
          : somethingWentWrongDescriptionLabel,
      buttonTitle: tryAgainLabel,
      callback: callback,
    );
  }
}

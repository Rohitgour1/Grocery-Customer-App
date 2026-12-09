import 'package:project/features/deep_link/deep_link_target.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Turns a [DeepLinkTarget] into the app's own navigation.
///
/// The only place in the app that decides which screen a link opens. Named
/// routes and their argument lists stay exactly as every other caller passes
/// them, so a link opens the same screen, built the same way, as a tap would.
class DeepLinkNavigator {
  const DeepLinkNavigator();

  Future<void> open(DeepLinkTarget target) async {
    final BuildContext? context = navigatorKey.currentContext;
    if (context == null) return;

    // A link to somewhere personal, followed by someone who is not signed in.
    // The login screen is pushed instead of the destination, rather than the
    // link being dropped in silence, so the user at least lands somewhere that
    // explains itself.
    if (target.requiresLogin && !Constant.session.isUserLoggedIn()) {
      Navigator.pushNamed(context, loginAccountScreen, arguments: "deep_link");
      return;
    }

    switch (target) {
      case ProductLink(:final String idOrSlug):
        Navigator.pushNamed(
          context,
          productDetailScreen,
          // The screen tells an id from a slug itself, and the API takes
          // either. Title is the app name until the response names the
          // product - the same placeholder a notification tap uses.
          arguments: <dynamic>[
            idOrSlug,
            getTranslatedValue(context, appNameLabel),
            null,
            "deep_link",
          ],
        );

      case CategoryLink(:final String idOrSlug):
        Navigator.pushNamed(
          context,
          productListScreen,
          arguments: <dynamic>[
            "category",
            idOrSlug,
            getTranslatedValue(context, categoriesLabel),
          ],
        );

      case SellerLink(:final String idOrSlug):
        Navigator.pushNamed(
          context,
          productListScreen,
          arguments: <dynamic>[
            "seller",
            idOrSlug,
            getTranslatedValue(context, sellersLabel),
          ],
        );

      case BrandLink(:final String id):
        Navigator.pushNamed(
          context,
          productListScreen,
          arguments: <dynamic>[
            "brand",
            id,
            getTranslatedValue(context, filterTypeBrandLabel),
          ],
        );

      case OrderLink(:final String orderId):
        pushOrRevealNamed(
          orderDetailScreen,
          arguments: <dynamic>[orderId, "deep_link"],
        );

      case OrdersLink():
        Navigator.pushNamed(context, orderHistoryScreen);

      case CartLink():
        Navigator.pushNamed(context, cartScreen);

      case WalletLink():
        Navigator.pushNamed(context, walletRechargeScreen);

      case ReferLink():
        // The code itself is not consumed here: referral codes are entered
        // during registration, and this user is already registered by the time
        // the screen is reachable. Opening the screen is what the link is for.
        Navigator.pushNamed(context, referAndEarn);
    }
  }
}

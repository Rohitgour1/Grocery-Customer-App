import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:project/features/checkout/cubits/checkout_cubit.dart';
import 'package:project/features/checkout/cubits/place_order_cubit.dart';
import 'package:project/features/checkout/repositories/checkout_repository.dart';
// Prefixed only to keep `CheckoutScreen` and `PaymentMethodsCubit` clear of the
// old provider-driven screen that `generalImports` still exports. Both prefixes
// go away with that screen in step 4.
import 'package:project/features/checkout/screens/checkout_screen.dart'
    as checkout_feature;
import 'package:project/features/payment/cubits/payment_methods_cubit.dart'
    as payment_feature;
import 'package:project/features/payment/repositories/payment_methods_repository.dart';
import 'package:project/features/payment/services/payment_service.dart';
import 'package:project/helper/utils/generalImports.dart';
import 'package:project/models/blog.dart';
import 'package:project/provider/addProductRequestProvider.dart';
import 'package:project/provider/blogCategoryProvider.dart';
import 'package:project/provider/blogProvider.dart';
import 'package:project/provider/placeDetailsProvider.dart';
import 'package:project/provider/placeSuggestionsProvider.dart';
import 'package:project/provider/productRequestProvider.dart';
import 'package:project/screens/dpoPaymentScreen.dart';
import 'package:project/screens/mainHomeScreen/blogScreen/blogListScreen.dart';
import 'package:project/screens/mainHomeScreen/blogScreen/blogDetailScreen.dart';

import 'package:project/screens/mainHomeScreen/profileMenuScreen/screens/referEarnScreen.dart';
import 'package:project/screens/mainHomeScreen/profileMenuScreen/screens/accountControlScreen.dart';
import 'package:project/screens/productRequestScreen/productRequestListScreen.dart';
import 'package:project/screens/mainHomeScreen/profileMenuScreen/screens/subscriptionScreen.dart';
import 'package:project/screens/mainHomeScreen/profileMenuScreen/screens/subscriptionFaqScreen.dart';
import 'package:project/screens/mainHomeScreen/profileMenuScreen/screens/subscriptionSuccessScreen.dart';

const String introSliderScreen = 'introSliderScreen';
const String splashScreen = 'splashScreen';
const String loginAccountScreen = 'loginAccountScreen';
const String forgotPasswordScreen = 'forgotPasswordScreen';
const String webViewScreen = 'webViewScreen';
const String otpScreen = 'otpScreen';
const String editProfileScreen = 'editProfileScreen';
const String confirmLocationScreen = 'confirmLocationScreen';
const String mainHomeScreen = 'mainHomeScreen';
const String brandListScreen = 'brandListScreen';
const String sellerListScreen = 'sellerListScreen';
const String categoryListScreen = 'categoryListScreen';
const String countryListScreen = 'countryListScreen';
const String cartScreen = 'cartScreen';
const String wishListScreen = 'wishListScreen';
const String checkoutScreen = 'checkoutScreen';
const String promoCodeScreen = 'promoCodeScreen';
const String productListScreen = 'productListScreen';
const String productSearchScreen = 'productSearchScreen';
const String productListFilterScreen = 'productListFilterScreen';
const String productDetailScreen = 'productDetailScreen';
const String ratingAndReviewScreen = 'ratingAndReviewScreen';
const String fullScreenProductImageScreen = 'fullScreenProductImageScreen';
const String addressListScreen = 'addressListScreen';
const String addressDetailScreen = 'addressDetailScreen';
const String orderDetailScreen = 'orderDetailScreen';
const String orderTrackerScreen = 'orderTrackerScreen';
const String orderHistoryScreen = 'orderHistoryScreen';
const String notificationListScreen = 'notificationListScreen';
const String transactionListScreen = 'transactionListScreen';
const String walletHistoryListScreen = 'walletHistoryListScreen';
const String faqListScreen = 'faqListScreen';
const String orderPlaceScreen = 'orderPlaceScreen';
const String notificationsAndMailSettingsScreenScreen =
    'notificationsAndMailSettingsScreenScreen';
const String accountControlScreen = 'accountControlScreen';
const String underMaintenanceScreen = 'underMaintenanceScreen';
const String appUpdateScreen = 'appUpdateScreen';
const String paypalPaymentScreen = 'paypalPaymentScreen';
const String midtransPaymentScreen = 'midtransPaymentScreen';
const String phonePePaymentScreen = 'phonePePaymentScreen';
const String cashfreePaymentScreen = 'cashfreePaymentScreen';
const String paytabsPaymentScreen = 'paytabsPaymentScreen';
const String walletRechargeScreen = 'walletRechargeScreen';
const String ratingImageViewScreen = 'ratingImageViewScreen';
const String barCodeScanner = 'barCodeScanner';
const String referAndEarn = 'referAndEarn';
const String blogListScreen = 'blogListScreen';
const String blogDetailScreen = 'blogDetailScreen';
const String productRequestsScreen = 'productRequestsScreen';
const String subscriptionScreen = 'subscriptionScreen';
const String subscriptionFaqScreen = 'subscriptionFaqScreen';
const String subscriptionSuccessScreen = 'subscriptionSuccessScreen';
const String activeSubscriptionScreen = 'activeSubscriptionScreen';
const String dpoPaymentScreen = 'dpoPaymentScreen';

String currentRoute = splashScreen;

/// The live navigator stack, kept so a push can ask "is this page already
/// open?" before it stacks a second copy.
///
/// [currentRoute] cannot answer that. It is assigned in
/// [RouteGenerator.generateRoute], which only runs on a *push* — a pop leaves
/// it naming a screen that is no longer on screen, so a check written against
/// it is right only until the user presses back once.
///
/// Registered in `main.dart` alongside the analytics observer.
class AppNavigationObserver extends NavigatorObserver {
  /// One instance for the app. `MaterialApp` sits inside a build that reruns on
  /// every theme and language change, and a fresh observer per rebuild would
  /// detach and reattach for nothing.
  static final AppNavigationObserver observer = AppNavigationObserver();

  /// Bottom-first, so `.last` is what the user is looking at.
  static final List<Route<dynamic>> stack = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    stack.add(route);
    _syncCurrentRoute();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    stack.remove(route);
    _syncCurrentRoute();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    stack.remove(route);
    _syncCurrentRoute();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final int index = oldRoute == null ? -1 : stack.indexOf(oldRoute);
    if (index == -1) {
      if (newRoute != null) stack.add(newRoute);
    } else if (newRoute == null) {
      stack.removeAt(index);
    } else {
      stack[index] = newRoute;
    }
    _syncCurrentRoute();
  }

  /// Keeps [currentRoute] honest. [RouteGenerator.generateRoute] assigns it
  /// too, but only on the way up — this is what repairs it on a pop, and it
  /// makes the value correct for routes the generator never built.
  static void _syncCurrentRoute() {
    if (stack.isNotEmpty) currentRoute = stack.last.settings.name ?? "";
  }
}

/// What makes two instances of the same screen *the same page*.
///
/// Route name alone is too coarse: order 707 and order 500 are both
/// `orderDetailScreen`, and collapsing them would send a shopper who tapped
/// one notification to the order from another. So identity is the name plus
/// whichever argument the screen is actually keyed on — pulled from the same
/// positions [RouteGenerator.generateRoute] reads them from below.
///
/// Argument-less screens are keyed on their name alone. Returns null for
/// anything not listed, which means "always push", the old behaviour.
String? _routeIdentity(String name, Object? arguments) {
  final List<dynamic>? args = arguments is List<dynamic> ? arguments : null;

  String? at(int index) =>
      (args != null && args.length > index) ? args[index]?.toString() : null;

  return switch (name) {
    // Keyed on the entity being shown.
    orderDetailScreen || productDetailScreen => "$name:${at(0)}",
    // `from` + `id`: "category"/"12" and "brand"/"12" are different lists.
    productListScreen => "$name:${at(0)}/${at(1)}",
    // args[0] is a ScrollController, args[2] is the id.
    categoryListScreen => "$name:${at(2)}",
    // Singletons — one instance each, arguments carry no identity.
    cartScreen ||
    notificationListScreen ||
    productRequestsScreen ||
    orderHistoryScreen ||
    wishListScreen => name,
    _ => null,
  };
}

/// Opens [routeName]; if that exact page is already somewhere in the stack, it
/// is brought back to the top and remounted rather than pushed a second time.
///
/// Three behaviours, which is what a notification tap needs:
///
/// * **A page that is not open** — pushed. Whatever the user was on stays
///   underneath, so back returns there. A notification about order 500 while
///   order 707 is open opens 500 on top of it.
/// * **A page already open, deeper in the stack** — everything above it is
///   popped and it is remounted, so no second copy is created.
/// * **A page already open on top** — remounted in place. The stack does not
///   grow and the screen refetches, which is the point: a shipped-then-assigned
///   pair of notifications for the order being viewed has to show the new
///   status, and doing nothing would leave it stale.
///
/// Remounting is a `pushReplacement`, so the screen reruns `initState` and
/// whatever it fetches there. Screens hold their own data; there is no shared
/// "reload this route" hook to call instead.
///
/// Only the screens [_routeIdentity] names are deduplicated; everything else
/// pushes as before.
void pushOrRevealNamed(String routeName, {Object? arguments}) {
  final NavigatorState? navigator = navigatorKey.currentState;
  if (navigator == null) return;

  final String? identity = _routeIdentity(routeName, arguments);
  debugPrint(
    "[NAV_DEDUPE] pushOrRevealNamed requested: routeName=$routeName, identity=$identity, stackDepth=${AppNavigationObserver.stack.length}",
  );

  if (identity != null) {
    for (int i = AppNavigationObserver.stack.length - 1; i >= 0; i--) {
      final Route<dynamic> route = AppNavigationObserver.stack[i];
      final RouteSettings settings = route.settings;
      final String? stackRouteIdentity = settings.name != null
          ? _routeIdentity(settings.name!, settings.arguments)
          : null;
      debugPrint(
        "[NAV_DEDUPE]   Stack[$i]: name=${settings.name}, identity=$stackRouteIdentity",
      );

      if (settings.name == null) continue;
      if (stackRouteIdentity != identity) {
        continue;
      }

      if (i == 0) {
        debugPrint(
          "[NAV_DEDUPE]   -> Found at index 0 (app shell), popping down to it",
        );
        navigator.popUntil((Route<dynamic> r) => identical(r, route));
        return;
      }

      if (i != AppNavigationObserver.stack.length - 1) {
        debugPrint(
          "[NAV_DEDUPE]   -> Found at index $i (deeper in stack), popping intermediate screens first",
        );
        navigator.popUntil((Route<dynamic> r) => identical(r, route));
      } else {
        debugPrint(
          "[NAV_DEDUPE]   -> Found at top of stack (index $i), replacing in place with pushReplacementNamed",
        );
      }
      navigator.pushReplacementNamed(routeName, arguments: arguments);
      return;
    }
  }

  debugPrint(
    "[NAV_DEDUPE]   -> No matching identity found in stack, calling pushNamed",
  );
  navigator.pushNamed(routeName, arguments: arguments);
}

class RouteGenerator {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    currentRoute = settings.name ?? "";

    // A URL is no longer a route name. Deep links used to arrive here as the
    // app's initial route (`flutter_deeplinking_enabled`), which is why this
    // once matched on "/product/" - and why a link skipped the splash and
    // opened a product with no delivery location. Reception now belongs to
    // DeepLinkListener, and DeepLinkDispatcher holds the link until the app is
    // ready; see lib/features/deep_link/.
    switch (settings.name) {
      case introSliderScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => const IntroSliderScreen(),
        );

      case splashScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => const SplashScreen(),
        );

      case loginAccountScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<PasswordShowHideProvider>(
            create: (context) => PasswordShowHideProvider(),
            child: LoginAccountScreen(from: settings.arguments as String?),
          ),
        );

      case forgotPasswordScreen:
        List<dynamic> forgotPasswordArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ForgotPasswordScreen(
            showMobileNumberWidget: forgotPasswordArguments[0],
            from: forgotPasswordArguments[1],
          ),
        );

      case otpScreen:
        List<dynamic> firebaseArguments = settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => OtpVerificationScreen(
            firebaseAuth: firebaseArguments[0] as FirebaseAuth,
            otpVerificationId: firebaseArguments[1] as String,
            phoneNumber: firebaseArguments[2] as String,
            selectedCountryCode: firebaseArguments[3] as CountryCode,
            from: firebaseArguments[4] as String?,
          ),
        );

      case webViewScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => WebViewScreen(dataFor: settings.arguments as String),
        );

      case editProfileScreen:
        List<dynamic> editProfileArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => EditProfile(
            from: editProfileArguments[0] as String,
            loginParams: editProfileArguments[1] is Map
                ? Map<String, String>.from(editProfileArguments[1])
                : null,
          ),
        );

      case confirmLocationScreen:
        List<dynamic> confirmLocationArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (context) => PlaceSuggestionsProvider(),
              ),
              ChangeNotifierProvider(
                create: (context) => PlaceDetailsProvider(),
              ),
            ],
            child: ConfirmLocation(
              address: confirmLocationArguments[0],
              from: confirmLocationArguments[1] as String,
            ),
          ),
        );

      case mainHomeScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => HomeMainScreen(/*key: Constant.navigatorKay*/),
        );

      case categoryListScreen:
        List<dynamic> categoryArguments = settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider<CategoryListProvider>(
                create: (context) => CategoryListProvider(),
              ),
              ChangeNotifierProvider<ProductListProvider>(
                create: (context) => ProductListProvider(),
              ),
            ],
            child: CategoryListScreen(
              scrollController: categoryArguments[0] as ScrollController,
              categoryName: categoryArguments[1] as String,
              categoryId: categoryArguments[2] as String,
              // Optional tail: deep links and notifications have no artwork.
              categoryImage: categoryArguments.length > 3
                  ? categoryArguments[3] as String?
                  : null,
            ),
          ),
        );

      case countryListScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<CountryProvider>(
            create: (context) => CountryProvider(),
            child: CountryListScreen(),
          ),
        );

      case brandListScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<BrandListProvider>(
            create: (context) => BrandListProvider(),
            child: BrandListScreen(),
          ),
        );

      case sellerListScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<SellerListProvider>(
            create: (context) => SellerListProvider(),
            child: SellerListScreen(),
          ),
        );

      case cartScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (context) => PromoCodeProvider()),
            ],
            child: const CartListScreen(),
          ),
        );

      // Reached from the profile menu since the bottom bar gave its slot to
      // the cart. No scrollController: pushed, so the screen owns its own.
      case wishListScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => const WishListScreen(),
        );

      // Scoped to the route, not the app: an abandoned checkout should leave
      // nothing behind, and a fresh one must not inherit the last one's
      // address, slot or half-finished payment.
      case checkoutScreen:
        List<dynamic> checkoutArguments = settings.arguments as List<dynamic>;
        const CheckoutRepository checkoutRepository = CheckoutRepository();
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<CheckoutCubit>(
                create: (_) => CheckoutCubit(checkoutRepository),
              ),
              BlocProvider<PlaceOrderCubit>(
                create: (_) => PlaceOrderCubit(
                  repository: checkoutRepository,
                  // Built here rather than shared: the SDK-backed handlers own
                  // listeners and a pending completer, so one instance must not
                  // outlive the screen that started its payment.
                  paymentService: PaymentService(),
                ),
              ),
              BlocProvider<payment_feature.PaymentMethodsCubit>(
                create: (_) => payment_feature.PaymentMethodsCubit(
                  const PaymentMethodsRepository(),
                ),
              ),
            ],
            child: checkout_feature.CheckoutScreen(
              selfPickupMode: checkoutArguments[0] as String,
              total: checkoutArguments[1] as String,
              doorstepDeliveryMode: checkoutArguments[2] as String,
            ),
          ),
        );

      case promoCodeScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<PromoCodeProvider>(
            create: (_) => PromoCodeProvider(),
            child: PromoCodeListScreen(amount: settings.arguments as double),
          ),
        );

      case productListScreen:
        List<dynamic> productListArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<ProductListProvider>(
            create: (context) => ProductListProvider(),
            child: ProductListScreen(
              from: productListArguments[0] as String,
              id: productListArguments[1] as String,
              title: setFirstLetterUppercase(productListArguments[2]),
            ),
          ),
        );

      case productSearchScreen:
        // Two cubits, one repository. Both are screen-scoped: search state is
        // this visit's, and the caches that must outlive it (the category/brand
        // index, the recent queries) live in their repositories rather than
        // here.
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) {
            const ProductSearchRepository repository =
                ProductSearchRepository();
            return MultiBlocProvider(
              providers: [
                BlocProvider<ProductSearchCubit>(
                  create: (_) => ProductSearchCubit(repository),
                ),
                BlocProvider<SearchSuggestionCubit>(
                  create: (_) =>
                      SearchSuggestionCubit(searchRepository: repository),
                ),
              ],
              // `arguments: true` means "arrive with the mic open"; every
              // other caller pushes this route with no arguments at all.
              child: ProductSearchScreen(
                autoStartVoice: settings.arguments == true,
              ),
            );
          },
        );

      case productListFilterScreen:
        List<dynamic> productListFilterArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<ProductFilterProvider>(
            create: (context) => ProductFilterProvider(),
            child: ProductListFilterScreen(
              totalMaxPrice: productListFilterArguments[0] as double,
              totalMinPrice: productListFilterArguments[1] as double,
              sizes: productListFilterArguments[2] as List<Sizes>,
              selectedCategoryId: productListFilterArguments[3] as List<String>,
            ),
          ),
        );

      case productDetailScreen:
        List<dynamic> productDetailArguments =
            settings.arguments as List<dynamic>;
        final ProductListItem? initialProductItem =
            productDetailArguments.length >= 3 &&
                productDetailArguments[2] is ProductListItem
            ? productDetailArguments[2] as ProductListItem
            : null;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider<ProductDetailProvider>(
                create: (context) {
                  final provider = ProductDetailProvider();
                  if (initialProductItem != null) {
                    provider.setInitialProductData(
                      initialProductItem,
                      notify: false,
                    );
                  }
                  return provider;
                },
              ),
              ChangeNotifierProvider<RatingListProvider>(
                create: (context) => RatingListProvider(),
              ),
            ],
            child: ProductDetailScreen(
              id: productDetailArguments[0] as String,
              title: productDetailArguments[1] as String,
              productListItem: initialProductItem,
              from: productDetailArguments.length >= 4
                  ? productDetailArguments[3]
                  : null,
              heroTag: productDetailArguments.length >= 5
                  ? productDetailArguments[4]
                  : null,
            ),
          ),
        );

      case ratingAndReviewScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<RatingListProvider>(
            create: (context) => RatingListProvider(),
            child: RatingAndReviewScreen(
              productId: settings.arguments as String,
            ),
          ),
        );

      case fullScreenProductImageScreen:
        List<dynamic> productFullScreenImagesScreen =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ProductFullScreenImagesScreen(
            initialPage: productFullScreenImagesScreen[0] as int,
            images: productFullScreenImagesScreen[1] as List<String>,
          ),
        );

      case addressListScreen:
        // Either a bare "from" tag, or [from, selectedAddressId] when the
        // caller holds an address the list must hand back on a back-press.
        final List<dynamic> addressListArguments =
            settings.arguments is List<dynamic>
            ? settings.arguments as List<dynamic>
            : <dynamic>[settings.arguments];
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<AddressProvider>(
            create: (context) => AddressProvider(),
            child: AddressListScreen(
              from: addressListArguments.first as String,
              selectedAddressId: addressListArguments.length > 1
                  ? addressListArguments[1] as String?
                  : null,
            ),
          ),
        );

      case addressDetailScreen:
        List<dynamic> addressDetailArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<AddressProvider>(
            create: (context) => AddressProvider(),
            child: AddressDetailScreen(
              address: addressDetailArguments[0],
              addressProviderContext: addressDetailArguments[1] as BuildContext,
            ),
          ),
        );

      case orderHistoryScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<ActiveOrdersProvider>(
            create: (context) => ActiveOrdersProvider(),
            child: const OrdersHistoryScreen(),
          ),
        );

      case orderDetailScreen:
        List<dynamic> orderDetailScreenArguments =
            settings.arguments as List<dynamic>;
        final Order? initialOrder = orderDetailScreenArguments.length >= 3
            ? orderDetailScreenArguments[2] as Order?
            : null;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (context) => OrderInvoiceProvider(),
              ),
              ChangeNotifierProvider(
                create: (context) {
                  final provider = CurrentOrderProvider();
                  if (initialOrder != null) {
                    provider.setInitialOrder(notify: false);
                  }
                  return provider;
                },
              ),
            ],
            child: OrderDetailScreen(
              orderId: orderDetailScreenArguments[0] as String,
              from: orderDetailScreenArguments[1] as String,
              initialOrder: initialOrder,
            ),
          ),
        );

      case orderTrackerScreen:
        List<dynamic> orderTrackerScreenArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (context) => LiveOrderTrackingProvider(),
              ),
            ],
            child: OrderTrackerScreen(
              addressLatitude: orderTrackerScreenArguments[0] as double,
              addressLongitude: orderTrackerScreenArguments[1] as double,
              address: orderTrackerScreenArguments[2] as String,
              orderId: orderTrackerScreenArguments[3] as String,
              deliveryBoyName: orderTrackerScreenArguments[4] as String,
              deliveryBoyNumber: orderTrackerScreenArguments[5] as String,
            ),
          ),
        );

      case notificationListScreen:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => ChangeNotifierProvider<NotificationProvider>(
            create: (context) => NotificationProvider(),
            child: const NotificationListScreen(),
          ),
        );

      case transactionListScreen:
        return CupertinoPageRoute(
          builder: (_) => ChangeNotifierProvider<TransactionProvider>(
            create: (context) => TransactionProvider(),
            child: const TransactionListScreen(),
          ),
        );

      case walletHistoryListScreen:
        return CupertinoPageRoute(
          builder: (_) => ChangeNotifierProvider<WalletHistoryProvider>(
            create: (context) => WalletHistoryProvider(),
            child: const WalletHistoryListScreen(),
          ),
        );

      case faqListScreen:
        return CupertinoPageRoute(
          builder: (_) => ChangeNotifierProvider<FaqProvider>(
            create: (context) => FaqProvider(),
            child: const FaqListScreen(),
          ),
        );

      case notificationsAndMailSettingsScreenScreen:
        return CupertinoPageRoute(
          builder: (_) => ChangeNotifierProvider<NotificationsSettingsProvider>(
            create: (context) => NotificationsSettingsProvider(),
            child: const NotificationsAndMailSettingsScreenScreen(),
          ),
        );

      case accountControlScreen:
        return CupertinoPageRoute(builder: (_) => const AccountControlScreen());

      case orderPlaceScreen:
        return CupertinoPageRoute(builder: (_) => const OrderPlacedScreen());

      case underMaintenanceScreen:
        return CupertinoPageRoute(
          builder: (_) => const UnderMaintenanceScreen(),
        );

      case appUpdateScreen:
        return CupertinoPageRoute(
          builder: (_) =>
              AppUpdateScreen(canIgnoreUpdate: settings.arguments as bool),
        );

      case paypalPaymentScreen:
        return CupertinoPageRoute(
          builder: (_) =>
              PayPalPaymentScreen(paymentUrl: settings.arguments as String),
        );

      case midtransPaymentScreen:
        return CupertinoPageRoute(
          builder: (_) =>
              MidtransPaymentScreen(paymentUrl: settings.arguments as String),
        );

      case phonePePaymentScreen:
        return CupertinoPageRoute(
          builder: (_) =>
              PhonePePaymentScreen(paymentUrl: settings.arguments as String),
        );

      case cashfreePaymentScreen:
        return CupertinoPageRoute(
          builder: (_) =>
              CashfreePaymentScreen(paymentUrl: settings.arguments as String),
        );

      case dpoPaymentScreen:
        return CupertinoPageRoute(
          builder: (_) =>
              DpoPaymentScreen(paymentUrl: settings.arguments as String),
        );

      case paytabsPaymentScreen:
        return CupertinoPageRoute(
          builder: (_) =>
              PaytabsPaymentScreen(paymentUrl: settings.arguments as String),
        );

      case walletRechargeScreen:
        return CupertinoPageRoute(
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider<WalletRechargeProvider>(
                create: (context) => WalletRechargeProvider(),
              ),
              ChangeNotifierProvider<PaymentMethodsProvider>(
                create: (context) => PaymentMethodsProvider(),
              ),
            ],
            // Checkout's Use Wallet card passes the shortfall to prefill; the
            // profile menu passes nothing.
            child: WalletRechargeScreen(
              initialAmount: settings.arguments as String?,
            ),
          ),
        );

      case ratingImageViewScreen:
        return CupertinoPageRoute(
          builder: (_) => ChangeNotifierProvider<RatingListProvider>(
            create: (context) => RatingListProvider(),
            child: RatingImageViewScreen(
              productId: settings.arguments as String,
            ),
          ),
        );

      case barCodeScanner:
        return CupertinoPageRoute(builder: (_) => BarCodeScanner());

      case referAndEarn:
        return CupertinoPageRoute(builder: (_) => ReferAndEarn());

      case blogListScreen:
        return CupertinoPageRoute(
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider<BlogListProvider>(
                create: (context) => BlogListProvider(),
              ),
              ChangeNotifierProvider<BlogCategoryProvider>(
                create: (context) => BlogCategoryProvider(),
              ),
            ],
            child: BlogListScreen(),
          ),
        );

      case blogDetailScreen:
        List<dynamic> blogDetailScreenArguments =
            settings.arguments as List<dynamic>;
        return CupertinoPageRoute(
          builder: (_) =>
              BlogDetailScreen(blog: blogDetailScreenArguments[0] as Blog),
        );

      case productRequestsScreen:
        return CupertinoPageRoute(
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider<ProductRequestListProvider>(
                create: (context) => ProductRequestListProvider(),
              ),
              ChangeNotifierProvider<AddProductRequestProvider>(
                create: (context) => AddProductRequestProvider(),
              ),
            ],
            child: ProductRequestListScreen(),
          ),
        );

      case subscriptionScreen:
        return CupertinoPageRoute(
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider<PaymentMethodsProvider>(
                create: (context) => PaymentMethodsProvider(),
              ),
              ChangeNotifierProvider<SubscriptionPlansProvider>(
                create: (context) => SubscriptionPlansProvider(),
              ),
            ],
            child: SubscriptionScreen(),
          ),
        );

      case subscriptionFaqScreen:
        return CupertinoPageRoute(
          builder: (_) => ChangeNotifierProvider<SubscriptionFaqsProvider>(
            create: (context) => SubscriptionFaqsProvider(),
            child: SubscriptionFaqScreen(),
          ),
        );

      case subscriptionSuccessScreen:
        return CupertinoPageRoute(builder: (_) => SubscriptionSuccessScreen());

      default:
        // If there is no such named route in the switch statement, e.g. /third
        return _errorRoute();
    }
  }

  static Route<dynamic> _errorRoute() {
    return CupertinoPageRoute(
      builder: (_) {
        return Scaffold(
          appBar: AppBar(title: const Text('Error')),
          body: const Center(child: Text('ERROR')),
        );
      },
    );
  }
}

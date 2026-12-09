import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

/// Exercises [pushOrRevealNamed] and [AppNavigationObserver] against a real
/// [Navigator].
///
/// The routes are stand-ins rather than the app's own — [RouteGenerator] builds
/// screens that reach for sessions, providers and the network, and none of that
/// is what is under test. What matters is that the route *names* and *argument
/// shapes* here match the ones the real generator reads, since that is what
/// route identity is derived from.
Widget _app() {
  return MaterialApp(
    navigatorKey: navigatorKey,
    navigatorObservers: <NavigatorObserver>[AppNavigationObserver.observer],
    onGenerateRoute: (RouteSettings settings) => MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => Scaffold(
        body: Text("${settings.name}|${settings.arguments}"),
      ),
    ),
    home: const Scaffold(body: Text("home")),
  );
}

/// Route names, bottom-first — the stack as the user would back out of it.
List<String?> get _names => AppNavigationObserver.stack
    .map((Route<dynamic> r) => r.settings.name)
    .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppNavigationObserver.stack.clear();
    navigatorKey = GlobalKey<NavigatorState>();
  });

  testWidgets("observer tracks pushes and pops", (WidgetTester tester) async {
    await tester.pumpWidget(_app());

    // `home` is itself a route, so the stack is never empty.
    expect(AppNavigationObserver.stack.length, 1);

    pushOrRevealNamed(cartScreen);
    await tester.pumpAndSettle();
    expect(_names.last, cartScreen);

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(_names.contains(cartScreen), isFalse);
  });

  testWidgets("currentRoute follows pops, not only pushes", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(cartScreen);
    await tester.pumpAndSettle();
    pushOrRevealNamed(notificationListScreen);
    await tester.pumpAndSettle();
    expect(currentRoute, notificationListScreen);

    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    // Before the observer existed this still read notificationListScreen.
    expect(currentRoute, cartScreen);
  });

  testWidgets("same order twice does not stack a duplicate", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();
    pushOrRevealNamed(cartScreen);
    await tester.pumpAndSettle();
    expect(_names.length, 3);

    // The second notification for order 707 arrives.
    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();

    // Revealed, not pushed: the cart above it is gone and 707 is on top once.
    expect(_names, <String?>["/", orderDetailScreen]);
    expect(find.text("orderDetailScreen|[707, notification]"), findsOneWidget);
  });

  testWidgets("a different order is a different page and still pushes", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();
    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["500", "notification"],
    );
    await tester.pumpAndSettle();

    expect(_names.length, 3);
    expect(find.text("orderDetailScreen|[500, notification]"), findsOneWidget);
  });

  testWidgets("the page already on top is remounted, not stacked", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();
    final Route<dynamic> first = AppNavigationObserver.stack.last;

    // A second notification for the order being viewed — the status changed,
    // so the screen has to refetch rather than sit stale.
    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();

    expect(_names, <String?>["/", orderDetailScreen]);
    // Same page, new route object: initState ran again, so the screen refetched.
    expect(identical(AppNavigationObserver.stack.last, first), isFalse);
  });

  testWidgets("argument-less screens are keyed on name alone", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(notificationListScreen);
    await tester.pumpAndSettle();
    pushOrRevealNamed(cartScreen);
    await tester.pumpAndSettle();
    pushOrRevealNamed(notificationListScreen);
    await tester.pumpAndSettle();

    expect(_names, <String?>["/", notificationListScreen]);
  });

  testWidgets("category list is keyed on its id, not its ScrollController", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    // A fresh controller every call — identity must not come from args[0].
    pushOrRevealNamed(
      categoryListScreen,
      arguments: <dynamic>[ScrollController(), "Fruits", "12"],
    );
    await tester.pumpAndSettle();
    pushOrRevealNamed(cartScreen);
    await tester.pumpAndSettle();
    pushOrRevealNamed(
      categoryListScreen,
      arguments: <dynamic>[ScrollController(), "Fruits", "12"],
    );
    await tester.pumpAndSettle();

    expect(_names, <String?>["/", categoryListScreen]);
  });

  testWidgets("product list distinguishes category 12 from brand 12", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(
      productListScreen,
      arguments: <dynamic>["category", "12", "Fruits"],
    );
    await tester.pumpAndSettle();
    pushOrRevealNamed(
      productListScreen,
      arguments: <dynamic>["brand", "12", "Acme"],
    );
    await tester.pumpAndSettle();

    expect(_names.length, 3);
  });

  testWidgets("an unlisted route always pushes", (WidgetTester tester) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(walletRechargeScreen);
    await tester.pumpAndSettle();
    pushOrRevealNamed(walletRechargeScreen);
    await tester.pumpAndSettle();

    expect(_names.length, 3);
  });

  testWidgets("reveal only pops down to the target, keeping what is below", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(orderHistoryScreen);
    await tester.pumpAndSettle();
    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();
    pushOrRevealNamed(cartScreen);
    await tester.pumpAndSettle();

    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();

    // Order history survives underneath — back still returns to the list.
    expect(_names, <String?>["/", orderHistoryScreen, orderDetailScreen]);
  });

  testWidgets("notification for order 707 matches open screen for order 707 even if notification row id differs", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());

    pushOrRevealNamed(orderHistoryScreen);
    await tester.pumpAndSettle();

    // User opens Order 707 from Order History
    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "ordersHistoryScreen"],
    );
    await tester.pumpAndSettle();

    // Notification arrives for order 707 and user taps it
    pushOrRevealNamed(
      orderDetailScreen,
      arguments: <dynamic>["707", "notification"],
    );
    await tester.pumpAndSettle();

    // Replaced in place on top: stack length remains 3 (/, orderHistoryScreen, orderDetailScreen)
    expect(_names, <String?>["/", orderHistoryScreen, orderDetailScreen]);
  });
}

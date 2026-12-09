import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

/// The repeat sheet (Figma 2360:7961) stands in front of the customise sheet
/// once the product is already in the cart. These cover the routing and what it
/// renders; the Repeat write itself goes through `sendApiRequest`, which has no
/// seam to stub.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Variants variantOf(String id, String measurement, String price) => Variants(
    id: id,
    status: "1",
    measurement: measurement,
    price: price,
    discountedPrice: "0",
    stock: "10",
  );

  ProductListItem pizza() => ProductListItem(id: "1", name: "Pizza")
    ..variants = <Variants>[variantOf("11", "Small", "25")]
    ..sellerId = "7"
    ..isUnlimitedStock = "1"
    ..totalAllowedQuantity = "10";

  Map<String, dynamic> row({List<String> addons = const <String>[]}) => {
    'cart_id': '900',
    'product_id': '1',
    'seller_id': '7',
    'product_variant_id': '11',
    'qty': '1',
    'is_deliverable': 1,
    'is_unlimited_stock': 1,
    'measurement': 'Small',
    'discounted_price': '0',
    'price': '25',
    'stock': '10',
    'total_allowed_quantity': '10',
    'name': 'Pizza',
    'unit_code': '',
    'status': '1',
    'image_url': '',
    'require_prescription': 0,
    'addon_price': 0,
    'selected_addons': [
      for (final String a in addons)
        {'id': a, 'name': a, 'price': 10},
    ],
  };

  Future<void> session(String moduleId) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Constant.session = SessionManager(
      prefs: await SharedPreferences.getInstance(),
    );
    Constant.session.setModuleId(moduleId, isRefresh: false);
  }

  CartProvider cartWith(List<Map<String, dynamic>> rows) {
    final CartProvider p = CartProvider();
    p.cartData = Cart.fromJson({
      'status': '1',
      'message': 'ok',
      'total': '0',
      'data': {'sub_total': '0', 'cart': rows},
    });
    p.hasCartData = true;
    return p;
  }

  Widget host({required Widget child, required CartProvider cart}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>(
          create: (_) => LanguageProvider(),
        ),
        ChangeNotifierProvider<CartListProvider>(
          create: (_) => CartListProvider(),
        ),
        ChangeNotifierProvider<CartProvider>.value(value: cart),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: buildKigenTheme(Brightness.light),
        home: Scaffold(body: child),
      ),
    );
  }

  Future<void> open(WidgetTester tester, CartProvider cart) async {
    await tester.pumpWidget(
      host(
        cart: cart,
        child: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showChooseVariantBottomSheet(context, pizza()),
            child: const Text("open"),
          ),
        ),
      ),
    );
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
  }

  testWidgets('a carted food product offers the repeat sheet', (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);
    await open(tester, cartWith([row(addons: ['Butter Cubes'])]));

    expect(find.text("repeat_previous_customization"), findsOneWidget);
    expect(find.text("repeat"), findsOneWidget);
    expect(find.text("ill_choose"), findsOneWidget);
    // The customise sheet's own bar must not be the one on screen.
    expect(find.text("customize_in_your_way"), findsNothing);
  });

  testWidgets('the previous picks are listed', (WidgetTester tester) async {
    await session(Constant.foodModuleId);
    await open(
      tester,
      cartWith([
        row(addons: ['Butter Cubes', 'Extra Cheez']),
      ]),
    );

    expect(find.text("Butter Cubes"), findsOneWidget);
    expect(find.text("Extra Cheez"), findsOneWidget);
    expect(find.text("Small"), findsOneWidget);
  });

  testWidgets('an empty cart goes straight to the customise sheet', (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);
    await open(tester, cartWith(<Map<String, dynamic>>[]));

    expect(find.text("customize_in_your_way"), findsOneWidget);
    expect(find.text("repeat_previous_customization"), findsNothing);
  });

  testWidgets('repeat is food-only — grocery still gets the variant list', (
    WidgetTester tester,
  ) async {
    await session("1");
    await open(tester, cartWith([row()]));

    expect(find.text("choose_variant"), findsOneWidget);
    expect(find.text("repeat_previous_customization"), findsNothing);
  });

  testWidgets("I'll Choose opens the customise sheet, not another repeat", (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);
    await open(tester, cartWith([row(addons: ['Butter Cubes'])]));

    await tester.tap(find.byKey(const Key("repeat_ill_choose")));
    await tester.pumpAndSettle();

    expect(find.text("customize_in_your_way"), findsOneWidget);
    expect(find.text("repeat_previous_customization"), findsNothing);
  });

  testWidgets('the most recent line is the one offered', (
    WidgetTester tester,
  ) async {
    await session(Constant.foodModuleId);
    final Map<String, dynamic> older = row(addons: ['Butter Cubes']);
    final Map<String, dynamic> newer = row(addons: ['Paneer Layer'])
      ..['cart_id'] = '901';

    await open(tester, cartWith([older, newer]));

    expect(find.text("Paneer Layer"), findsOneWidget);
    expect(find.text("Butter Cubes"), findsNothing);
  });

  testWidgets('the newest line wins even when it is not last in the list', (
    WidgetTester tester,
  ) async {
    // The live cart response is not ordered by insertion — it came back
    // 1290, 1283, 1285 — so position cannot stand in for recency.
    await session(Constant.foodModuleId);
    final Map<String, dynamic> older = row(addons: ['Butter Cubes']);
    final Map<String, dynamic> newer = row(addons: ['Paneer Layer'])
      ..['cart_id'] = '901';

    await open(tester, cartWith([newer, older]));

    expect(find.text("Paneer Layer"), findsOneWidget);
    expect(find.text("Butter Cubes"), findsNothing);
  });
}
